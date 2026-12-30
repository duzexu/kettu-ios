import ActivityKit
import KettuKit
import SwiftUI
import os

/// What the user follows on the Lock Screen and in the Dynamic Island, beside the one card that shows
/// by itself: each gets a Live Activity of its own, `Follows.most` at once. The app keeps them
/// current while it runs. A host sends nothing for them, so one the app could not reach for long
/// says so.
final class Following {
  static let shared = Following()

  @available(iOS 16.1, *)
  typealias Card = Activity<FollowAttributes>

  @KettuTracked private(set) var follows = Follows()

  /// How long a card stands before it says it has heard nothing.
  private static let staleAfter: TimeInterval = 30 * 60
  /// How long a finished card stays before it puts itself away.
  private static let doneFor: TimeInterval = 10 * 60

  private var started = false
  private var waiting: [SessionsSnapshot.Row] = []
  private var shown: [Follow.Subject: FollowState] = [:]
  private var updatedAt: [Follow.Subject: Date] = [:]
  private var watched: Set<String> = []
  private var pending: Task<Void, Never>?

  private var app: AppModel? { NotificationsModel.shared.app }

  /// iOS and Kettu's own switch both allow Live Activities.
  var isAvailable: Bool {
    guard #available(iOS 16.1, *) else { return false }
    return NotificationsModel.shared.liveActivity && ActivityAuthorizationInfo().areActivitiesEnabled
  }

  /// What has a card of its own, a finished one that is still up too.
  var carded: [Follow.Subject] {
    guard #available(iOS 16.1, *) else { return [] }
    return Card.activities.filter { $0.activityState != .dismissed }.map(\.attributes.subject)
  }

  @available(iOS 16.1, *)
  func toggle(_ subject: Follow.Subject) {
    if follows.contains(subject) {
      stop(subject)
    } else {
      let before = follows.list.map(\.subject)
      follows.add(subject)
      for gone in before where !follows.contains(gone) { end(gone) }
      keep()
      refresh(waiting)
    }
    NotificationsModel.shared.syncLiveActivitiesNow(force: true)
  }

  @available(iOS 16.1, *)
  func stop(_ subject: Follow.Subject) {
    follows.remove(subject)
    keep()
    end(subject)
  }

  /// Brings each card up to date with what its Bot, project or session is doing.
  func refresh(_ rows: [SessionsSnapshot.Row]) {
    #if DEBUG
      if SystemGallery.isOn { return }
    #endif
    guard #available(iOS 16.1, *) else { return }
    waiting = rows
    restore()
    guard let app else { return }
    guard isAvailable else {
      for follow in follows.list { stop(follow.subject) }
      return
    }
    for follow in follows.list {
      guard let now = state(of: follow.subject, in: app) else { continue }
      let subject = follow.subject
      let before = shown[subject]
      var state = now
      // Work that stopped by itself after the card showed it is done, not idle.
      if state.phase == .resting, before.map({ [.working, .needsYou, .background].contains($0.phase) }) == true {
        state.phase = .done
      }
      let isOld = Date.now.timeIntervalSince(updatedAt[subject] ?? .distantPast) > Self.staleAfter / 3
      guard state != before || isOld else { continue }
      shown[subject] = state
      updatedAt[subject] = .now
      let ends = state.phase == .done || (state.phase == .failed && before != nil)
      show(state, for: subject, in: app, ends: ends)
      if ends {
        follows.remove(subject)
        shown[subject] = nil
        keep()
      }
    }
  }

  /// Draws every card again, after a change to how they look.
  func redraw() {
    updatedAt = [:]
    refresh(waiting)
  }

  // MARK: Cards

  /// Once per launch: a card the user put away while Kettu was closed is no longer followed, and a
  /// card nobody follows goes.
  @available(iOS 16.1, *)
  private func restore() {
    guard !started else { return }
    started = true
    let kept = AppGroup.container.flatMap { AppGroupFile.follows(in: $0).read() } ?? Follows()
    let cards = Card.activities.filter { card in
      if #available(iOS 16.2, *) { return card.activityState == .active || card.activityState == .stale }
      return card.activityState == .active
    }
    follows = Follows(kept.list.filter { follow in cards.contains { $0.attributes.subject == follow.subject } })
    for card in cards {
      if follows.contains(card.attributes.subject) {
        if #available(iOS 16.2, *) {
          shown[card.attributes.subject] = card.content.state
        } else {
          shown[card.attributes.subject] = card.contentState
        }
        watch(card)
      } else {
        let id = card.id
        Task { await Self.end(id: id) }
      }
    }
    if follows != kept { keep() }
  }

  @available(iOS 16.1, *)
  private func show(_ state: FollowState, for subject: Follow.Subject, in app: AppModel, ends: Bool) {
    let content = CardContent(
      state: state, staleDate: ends ? nil : .now.addingTimeInterval(Self.staleAfter),
      relevanceScore: state.phase == .needsYou ? 60 : 40)
    if let card = Card.activities.first(where: { $0.attributes.subject == subject && $0.activityState != .dismissed }) {
      let id = card.id
      Task {
        if ends {
          await Self.end(id: id, content: content, at: .now.addingTimeInterval(Self.doneFor))
        } else {
          await Self.update(id: id, content: content)
        }
      }
    } else if !ends, let what = attributes(of: subject, in: app) {
      do {
        if #available(iOS 16.2, *) {
          watch(try Card.request(attributes: what, content: content.activityContent))
        } else {
          watch(try Card.request(attributes: what, contentState: content.state))
        }
      } catch {
        Logger.notifications.error("Could not follow: \(error.localizedDescription)")
        follows.remove(subject)
        shown[subject] = nil
        keep()
        app.toast = Toast(
          message: String(localized: "Could not follow it. Try again with Kettu open."), action: String(localized: "OK")
        ) {}
      }
    }
  }

  /// Stops following what the user swipes away.
  @available(iOS 16.1, *)
  private func watch(_ card: Card) {
    guard watched.insert(card.id).inserted else { return }
    let subject = card.attributes.subject
    Task { [weak self] in
      for await state in card.activityStateUpdates {
        guard state == .dismissed || state == .ended else { continue }
        if state == .dismissed, let self, self.follows.contains(subject) {
          self.follows.remove(subject)
          self.shown[subject] = nil
          self.keep()
        }
        return
      }
    }
  }

  @available(iOS 16.1, *)
  private func end(_ subject: Follow.Subject) {
    shown[subject] = nil
    updatedAt[subject] = nil
    for card in Card.activities where card.attributes.subject == subject {
      let id = card.id
      Task { await Self.end(id: id) }
    }
  }

  /// ActivityKit 16.1 accepts only the state. Capture the same metadata at the call site
  /// for the 16.2+ overloads, including when the update runs in a task.
  private nonisolated struct CardContent: Sendable {
    let state: FollowState
    let staleDate: Date?
    let relevanceScore: Double

    @available(iOS 16.2, *)
    var activityContent: ActivityContent<FollowState> {
      ActivityContent(state: state, staleDate: staleDate, relevanceScore: relevanceScore)
    }
  }

  @available(iOS 16.1, *)
  private nonisolated static func update(id: String, content: CardContent) async {
    let card = Card.activities.first { $0.id == id }
    if #available(iOS 16.2, *) {
      await card?.update(content.activityContent)
    } else {
      await card?.update(using: content.state)
    }
  }

  @available(iOS 16.1, *)
  private nonisolated static func end(id: String, content: CardContent? = nil, at date: Date? = nil) async {
    let card = Card.activities.first { $0.id == id }
    let policy = date.map { ActivityUIDismissalPolicy.after($0) } ?? .immediate
    if #available(iOS 16.2, *) {
      await card?.end(content?.activityContent, dismissalPolicy: policy)
    } else {
      await card?.end(using: content?.state, dismissalPolicy: policy)
    }
  }

  private func keep() {
    guard let container = AppGroup.container else { return }
    do {
      try AppGroupFile.follows(in: container).write(follows)
    } catch {
      Logger.notifications.error("Could not keep what is followed: \(error.localizedDescription)")
    }
  }

  // MARK: What it shows

  @available(iOS 16.1, *)
  private func attributes(of subject: Follow.Subject, in app: AppModel) -> FollowAttributes? {
    guard let host = app.host(subject.hostId) else { return nil }
    let tells = NotificationsModel.shared.showDetails
    var what = FollowAttributes(
      subject: subject, name: "", hostName: host.displayName, platform: host.info.system)
    switch subject {
    case .bot(_, let id):
      what.name = tells ? host.bot(id)?.name ?? "" : String(localized: "Bot")
    case .project(_, let path):
      what.name = tells ? host.projectName(path) : String(localized: "Project")
      what.isRepo = host.isRepository(path)
    case .session(_, let id):
      guard let summary = host.summaries[id] else { return nil }
      what.name = tells ? summary.shownTitle : String(localized: "Session")
      what.agentId = summary.agentId
      if tells, !summary.scratch {
        what.projectName = host.projectName(summary.projectPath)
        what.isRepo = host.isRepository(summary.projectPath)
      }
    case .task(_, let id):
      guard let task = host.tasks[id] else { return nil }
      what.name = tells ? task.title : String(localized: "Workflow task")
      if tells {
        what.projectName = host.projectName(task.projectPath)
        what.isRepo = host.isRepository(task.projectPath)
      }
    }
    return what
  }

  /// What the sessions of something followed left running once none of them works.
  private func background(of subject: Follow.Subject, in app: AppModel) -> SessionWork {
    if case .session(let hostId, let id) = subject { return app.host(hostId)?.summaries[id]?.work ?? .ended }
    return .together(
      app.hosts.filter { !$0.wasRemoved && $0.loaded }.flatMap { host in
        host.summaries.values.filter { $0.archivedAt == nil && $0.prepared == nil && subject.covers($0, on: host.id) }
          .map(\.work).filter(\.isBackground)
      })
  }

  private func state(of subject: Follow.Subject, in app: AppModel) -> FollowState? {
    guard let host = app.host(subject.hostId), host.loaded else { return nil }
    let state: FollowState? =
      switch subject {
      case .bot(_, let id): host.bot(id).map { FollowState(app.card($0, on: host, waiting: waiting)) }
      case .project(_, let path):
        app.projectCards(on: host, waiting: waiting).first { $0.path == path }.map(FollowState.init)
      case .session(_, let id):
        host.summaries[id].map { summary in
          if let row = waiting.first(where: { !$0.isTask && $0.hostId == host.id && $0.itemId == id }) {
            return FollowState(row)
          }
          if summary.waits { return FollowState(phase: .needsYou, count: 1) }
          if summary.work == .running { return FollowState(SessionsSnapshot.Row(running: summary, on: host)) }
          return SessionsSnapshot.Row(ended: summary, on: host).map(FollowState.init) ?? FollowState(phase: .resting)
        }
      case .task(_, let id):
        host.homeTree.first { node in if case .task(let task) = node.kind { task.id == id } else { false } }
          .flatMap { node in
            node.core.followTaskState(
              hostId: host.id,
              waiting: waiting,
              localTime: host.clock.local,
              waitingLine: { String(localized: "\($0) is waiting for you") })
          }
      }
    guard var state else { return FollowState(phase: .resting) }
    if state.phase == .resting, case .background(let tasks) = background(of: subject, in: app) {
      state = FollowState(phase: .background, count: tasks ?? 0)
    }
    if !NotificationsModel.shared.showDetails {
      state.line = nil
      state.lines = []
      state.pullRequest = nil
    }
    return state
  }
}

extension FollowState {
  fileprivate init(_ bot: BotCard) {
    let phase: Phase =
      switch bot.state {
      case .needsYou: .needsYou
      case .stopped: .failed
      case .working: .working
      case .offline: .quiet
      case .done, .free, .paused: .resting
      }
    let since = phase == .working ? bot.since.map { Date(timeIntervalSince1970: $0 / 1000) } : nil
    self.init(
      phase: phase, line: phase == .resting ? bot.said : bot.line, count: phase == .needsYou ? 1 : bot.working,
      since: since, lines: bot.jobs.map(Line.init))
    // One job is the line already.
    if phase == .working, lines.count < 2 { lines = [] }
  }

  fileprivate init(_ project: ProjectCard) {
    let running = project.rows.filter { $0.waits || $0.endedAt == nil }
    let last = project.rows.first { $0.endedAt != nil }
    let phase: Phase = project.needs > 0 ? .needsYou : project.working > 0 ? .working : .resting
    self.init(
      phase: phase, line: phase == .resting ? last?.title : nil,
      count: phase == .needsYou ? project.needs : project.working,
      lines: running.map(Line.init), files: project.files, added: project.added, removed: project.removed,
      pullRequest: project.pullRequest)
  }

  fileprivate init(_ row: SessionsSnapshot.Row) {
    let phase: Phase = row.waits ? .needsYou : row.failed == true ? .failed : row.endedAt != nil ? .resting : .working
    self.init(
      phase: phase, line: row.waits ? row.ask ?? row.line : row.line, count: 1,
      since: phase == .working ? Date(timeIntervalSince1970: row.since / 1000) : nil, done: row.planDone,
      total: row.planTotal, steps: row.steps, files: row.files, added: row.added, removed: row.removed,
      pullRequest: row.pullRequest)
  }
}

extension FollowState.Line {
  fileprivate init(_ row: SessionsSnapshot.Row) {
    self.init(
      id: row.id, title: row.title, detail: row.projectName, agentId: row.agentId, steps: row.steps, done: row.planDone,
      total: row.planTotal, waits: row.waits)
  }
}

/// "Follow" in the long-press menu of a Bot, a project, a session or a workflow task. Not there
/// when Live Activities are off.
struct FollowMenuItem: View {
  let subject: Follow.Subject

  var body: some View {
    observingReads { followAction }
  }

  @ViewBuilder private var followAction: some View {
    let following = Following.shared
    if #available(iOS 16.1, *), following.isAvailable {
      let isOn = following.follows.contains(subject)
      Button {
        following.toggle(subject)
      } label: {
        Label {
          Text(isOn ? "Stop following" : "Follow")
        } icon: {
          Image(icon: isOn ? .eyeOff : .eye)
        }
      }
    }
  }
}

import KettuKit
import SwiftUI

extension ButtonStyleConfiguration {
  /// Only suppress transient row feedback on iOS 15. A persistent selection,
  /// focus or open state continues to be drawn by the individual row.
  var kettuRowPressed: Bool {
    if #available(iOS 16.0, *) { return isPressed }
    return false
  }
}

// The kit's lists (`.sec`, `.row`, `.mk`): dense and flat on the white page, gray section titles
// with a count, and two-line rows led by a round mark, with no cards and no dividers.

extension View {
  /// A plain list's ground: the kit's neutral white page (`--bg-app`) layered with any active
  /// theme `window` image background.
  func listGround() -> some View {
    background {
      ZStack {
        SurfaceGround(desk: false)
        ThemeBackgroundLayer(region: .window)
      }
      .ignoresSafeArea()
    }
  }

  /// A white card with the kit's hairline ring (`.card`, radius 18).
  func hairlineCard(radius: CGFloat = 18) -> some View {
    raised(.card, in: RoundedRectangle(cornerRadius: radius, style: .continuous))
  }

  /// A `List` drawn as a dense plain list on `listGround()`; its rows set their own insets.
  func plainList() -> some View {
    listStyle(.plain)
      .kettuPlainListBackground()
      .environment(\.defaultMinListRowHeight, 1)
      .listGround()
  }

  /// Plain lists already stack their sections on the earlier systems.
  @ViewBuilder func kettuContiguousSections() -> some View {
    if #available(iOS 17.0, *) { listSectionSpacing(0) } else { self }
  }

  @ViewBuilder func kettuListMargin(_ edge: VerticalEdge, _ points: CGFloat?) -> some View {
    if #available(iOS 17.0, *) {
      contentMargins(edge == .top ? .top : .bottom, points, for: .scrollContent)
    } else {
      // Keep the scroll view mounted when the measured bar first acquires a height.
      safeAreaInset(edge: edge, spacing: min(0, points ?? 0)) {
        Color.clear.frame(height: max(0, points ?? 0)).allowsHitTesting(false)
      }
    }
  }

  /// Before iOS 16 the list positions its own row separators.
  @ViewBuilder func kettuSeparatorLeading(offset: CGFloat = 0) -> some View {
    if #available(iOS 16.0, *) {
      alignmentGuide(.listRowSeparatorLeading) { $0[.leading] + offset }
    } else {
      self
    }
  }

  /// A row of a plain list: edge to edge, no separator, nothing behind it.
  func plainRow() -> some View {
    listRowSeparator(.hidden)
      .listRowInsets(EdgeInsets())
      .listRowBackground(Color.clear)
  }
}

/// A section's gray title with its count, such as "Running  2".
struct SectionTitle<Trail: View>: View {
  let text: Text
  let count: Int?
  @ViewBuilder var trail: Trail

  var body: some View {
    HStack(spacing: 8) {
      Group {
        if let count {
          Text("\(text)  \(Text(count, format: .number).kettuTextColor(Palette.faint).fontWeight(.regular))")
        } else {
          text
        }
      }
      .accessibilityAddTraits(.isHeader)
      // The kit's line height, 1.38.
      .padding(.vertical, 1.25)
      Spacer(minLength: 0)
      trail
    }
    .font(Typography.section)
    .foregroundStyle(Palette.ink3)
    .padding(.horizontal, 20)
    .padding(.top, 22)
    .padding(.bottom, 6)
  }
}

extension SectionTitle where Trail == EmptyView {
  init(_ text: LocalizedStringKey, count: Int? = nil) {
    self.init(text: Text(text), count: count) { EmptyView() }
  }
}

/// A two-line row: a round mark, the title with the time at its end, then a gray note and what
/// goes with it on one line, when there is either, and anything under them such as `Answers`.
struct Row<Lead: View, Trail: View, Extra: View>: View {
  let title: Text
  var note: Text?
  var time: Text?
  /// In place of `time`, a time drawn again on its own as it moves, not the whole row with it.
  var clock: RowClock?
  var unread = false
  /// A small pin before the time.
  var pinned = false
  var detail: Text?
  /// A running turn's plan, as its ring and 3/5 before the time.
  var plan: PlanStep?
  /// Right after the title, such as a session's sub-agents.
  var badge: AnyView?
  /// Just before the time, such as the check of a sub-session that is done.
  var timeMark: AnyView?
  /// How many lines the second line may take.
  var lines = 1
  @ViewBuilder var lead: Lead
  /// At the row's end, centered on its two lines.
  @ViewBuilder var trail: Trail
  @ViewBuilder var extra: Extra

  var body: some View {
    HStack(alignment: .center, spacing: 12) {
      HStack(alignment: .top, spacing: 12) {
        lead.padding(.top, 2)
        VStack(alignment: .leading, spacing: 2) {
          HStack(alignment: .firstTextBaseline, spacing: 8) {
            title.font(Typography.body).fontWeight(unread ? .semibold : .medium).foregroundStyle(Palette.ink)
              .lineLimit(1)
            if let badge { badge.fixedSize() }
            Spacer(minLength: 0)
            if pinned {
              Image(icon: .pin).font(Typography.icon(12)).foregroundStyle(Palette.faint)
                .accessibilityLabel("Pinned")
            }
            if unread {
              Circle().fill(Palette.control).frame(width: 7, height: 7)
                .alignmentGuide(.firstTextBaseline) { $0[.bottom] + 4 }
                .accessibilityLabel("Unread")
            }
            if let plan, plan.total > 0 {
              HStack(spacing: 4) {
                PlanProgressRing(done: plan.done, total: plan.total, currentStep: plan.number)
                Text(verbatim: "\(plan.number)/\(plan.total)").monospacedDigit()
              }
              .font(Typography.facts)
              .foregroundStyle(Palette.ink3)
              .fixedSize()
              .accessibilityElement(children: .ignore)
              .accessibilityLabel(Text("Step \(plan.number) of \(plan.total)"))
            }
            if let timeMark { timeMark.font(.system(size: 13)).fixedSize() }
            if let clock {
              TimelineView(.periodic(from: .now, by: clock.every)) { context in timeText(clock.time(context.date)) }
            } else if let time {
              timeText(time)
            }
          }
          // The kit sets its lines 1.38 high, taller than the text's own: half the difference above
          // and below each line keeps the row's pitch.
          .padding(.vertical, 1.5)
          if let second {
            second.font(Typography.facts).lineLimit(lines).frame(maxWidth: .infinity, alignment: .leading)
              .padding(.top, 1)
              .padding(.vertical, 1.2)
          }
          if Extra.self != EmptyView.self { extra.padding(.vertical, 1.2) }
        }
      }
      trail
    }
    .padding(.horizontal, 20)
    .padding(.vertical, 9)
    .contentShape(Rectangle())
  }

  private func timeText(_ time: Text) -> some View {
    time.font(Typography.facts).foregroundStyle(Palette.ink3).monospacedDigit().fixedSize()
  }

  private var second: Text? {
    switch (note, detail) {
    case (let note?, let detail?): Text("\(note.kettuTextColor(Palette.ink3))  \(detail)")
    case (let note?, nil): note.kettuTextColor(Palette.ink3)
    case (nil, let detail?): detail
    case (nil, nil): nil
    }
  }
}

/// A row's time that moves, such as how long a turn has run, drawn again every `every` seconds.
struct RowClock {
  let every: TimeInterval
  let time: (Date) -> Text
}

extension Row where Trail == EmptyView {
  init(
    title: Text, note: Text? = nil, time: Text? = nil, clock: RowClock? = nil, unread: Bool = false,
    pinned: Bool = false, detail: Text? = nil, plan: PlanStep? = nil, badge: AnyView? = nil,
    @ViewBuilder lead: () -> Lead, @ViewBuilder extra: () -> Extra
  ) {
    self.init(
      title: title, note: note, time: time, clock: clock, unread: unread, pinned: pinned, detail: detail, plan: plan,
      badge: badge, lead: lead, trail: { EmptyView() }, extra: extra)
  }
}

extension Row where Trail == EmptyView, Extra == EmptyView {
  init(
    title: Text, note: Text? = nil, time: Text? = nil, unread: Bool = false, pinned: Bool = false, detail: Text? = nil,
    @ViewBuilder lead: () -> Lead
  ) {
    self.init(
      title: title, note: note, time: time, unread: unread, pinned: pinned, detail: detail, lead: lead,
      trail: { EmptyView() }
    ) {
      EmptyView()
    }
  }
}

extension Row where Extra == EmptyView {
  init(
    title: Text, note: Text? = nil, time: Text? = nil, unread: Bool = false, pinned: Bool = false, detail: Text? = nil,
    @ViewBuilder lead: () -> Lead, @ViewBuilder trail: () -> Trail
  ) {
    self.init(
      title: title, note: note, time: time, unread: unread, pinned: pinned, detail: detail, lead: lead, trail: trail
    ) {
      EmptyView()
    }
  }
}

/// A row's mark on its white disc (`.mk`), 30 points with the card's hairline ring.
struct Bubble<Content: View>: View {
  var size: CGFloat = 30
  @ViewBuilder var content: Content

  var body: some View {
    content
      .frame(width: size, height: size)
      .raised(.card, in: Circle())
  }
}

/// The small buttons under a row that waits for the user: the answer, and a quiet second one.
struct Answers: View {
  struct Choice {
    let title: Text
    let icon: ImageResource
    let action: () -> Void
  }

  let primary: Choice
  var secondary: Choice?

  var body: some View {
    HStack(spacing: 8) {
      Button(action: primary.action) {
        Label {
          primary.title
        } icon: {
          Image(icon: primary.icon)
        }
      }
      .buttonStyle(.primary(.small))
      if let secondary {
        Button(action: secondary.action) {
          Label {
            secondary.title
          } icon: {
            Image(icon: secondary.icon)
          }
        }
        .buttonStyle(.secondary(.small))
      }
    }
    .padding(.top, 5)
  }
}

/// The page's color behind a title and the line under it, with no edge: the page runs up to the
/// screen's top, and only the words keep clear of what scrolls under them.
struct TitleGround: ViewModifier {
  var color = Palette.app

  func body(content: Content) -> some View {
    // Before iOS 26 a bar has a ground of its own.
    if #available(iOS 26.0, *) {
      content.background {
        Capsule().fill(color.opacity(0.86))
          .padding(.horizontal, -8)
          .padding(.vertical, -3)
          .blur(radius: 9)
          .allowsHitTesting(false)
          .accessibilityHidden(true)
      }
    } else {
      content
    }
  }
}

/// The ground under a top bar once the page scrolls under it, where the system has no soft edge of its
/// own: it covers the bar, whose buttons have no ground there, and fades out with no line under it.
struct TopBarGround: View {
  let shown: Bool
  var frosted = false
  @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

  var body: some View {
    Group {
      if frosted && !reduceTransparency {
        // Extend only the material into the bar. The list keeps its own safe
        // area, including the space reserved for floating thread controls.
        Color.clear.frame(height: 18)
          .background {
            LegacyBarBlur()
              .overlay {
                LinearGradient(
                  colors: [Palette.app.opacity(0.96), Palette.app.opacity(0.8), Palette.app.opacity(0.38)],
                  startPoint: .top, endPoint: .bottom
                )
              }
              .mask {
                VStack(spacing: 0) {
                  Color.black
                  LinearGradient(
                    colors: [.black, .black.opacity(0.95), .black.opacity(0.42), .clear],
                    startPoint: .top, endPoint: .bottom
                  )
                  .frame(height: 22)
                }
              }
              .ignoresSafeArea(.container, edges: .top)
          }
      } else {
        LinearGradient(
          stops: [
            .init(color: Palette.app, location: 0.6),
            .init(color: Palette.app.opacity(0.92), location: 0.8),
            .init(color: Palette.app.opacity(0), location: 1),
          ],
          startPoint: .top, endPoint: .bottom
        )
        .ignoresSafeArea(edges: .top)
        .frame(height: 14)
      }
    }
    .opacity(shown ? 1 : 0)
    .animation(.easeOut(duration: 0.15), value: shown)
    .allowsHitTesting(false)
  }
}

/// iOS 15 has no progressive scroll edge. Hold one system material at a
/// light blur strength, independent of scroll position and frame updates.
private struct LegacyBarBlur: UIViewRepresentable {
  final class Backdrop: UIVisualEffectView {
    private var strength: UIViewPropertyAnimator?
    var sceneActive = false {
      didSet {
        // UIKit completes paused visual effects when the scene backgrounds.
        if sceneActive && !oldValue { resetBlur() }
      }
    }

    override func didMoveToWindow() {
      super.didMoveToWindow()
      resetBlur()
    }

    private func resetBlur() {
      strength?.stopAnimation(true)
      strength = nil
      effect = nil
      guard window != nil else { return }
      // SwiftUI can attach the view in a transaction that disables UIKit
      // animations. Set the static fraction after that transaction ends.
      DispatchQueue.main.async { [weak self] in
        guard let self, self.window != nil, self.strength == nil else { return }
        self.installBlur()
      }
    }

    private func installBlur() {
      let blur = UIViewPropertyAnimator(duration: 1, curve: .linear) { [weak self] in
        self?.effect = UIBlurEffect(style: .systemUltraThinMaterial)
      }
      blur.pauseAnimation()
      blur.fractionComplete = 0.07
      strength = blur
    }
  }

  func makeUIView(context: Context) -> Backdrop { Backdrop(effect: nil) }

  func updateUIView(_ view: Backdrop, context: Context) {
    view.sceneActive = context.environment.scenePhase == .active
  }
}

/// A row that leads to a route. In the list beside the page it is a button that opens the route there:
/// a link would first push a page over the list, which has only You to show.
struct RouteRow<Content: View>: View {
  let route: AppRoute
  /// Without its chevron, where a button stands at the row's end.
  var chevron = true
  @ViewBuilder var content: Content
  @Environment(\.inSplitList) private var inSplitList
  @EnvironmentObject private var app: AppModel

  var body: some View {
    if inSplitList {
      Button {
        app.openInPlace(route)
      } label: {
        Group {
          if chevron { ChevronRow { content } } else { content.contentShape(Rectangle()) }
        }
        .foregroundStyle(Palette.ink)
      }
    } else if chevron {
      KettuRouteLink(value: route) { content }
    } else {
      RowLink(value: route) { content }
    }
  }
}

/// A list row that opens a page and draws its own end: a chevron, a switch, a button or nothing. The
/// system adds a chevron of its own to every link in a list; iOS 26 leaves it out when asked, iOS 18
/// draws it all the same, next to the row's own. There the link stands unseen behind the row, where
/// the list still opens it when the row is tapped.
struct RowLink<Label: View, Page: View>: View {
  private enum Target {
    case route(AppRoute)
    case page(() -> Page)
  }

  private let target: Target
  private let label: Label

  init(@ViewBuilder destination: @escaping () -> Page, @ViewBuilder label: () -> Label) {
    target = .page(destination)
    self.label = label()
  }

  var body: some View {
    if #available(iOS 26.0, *) {
      link { label }.navigationLinkIndicatorVisibility(.hidden)
    } else if #unavailable(iOS 16.0), case .route = target {
      link { label.frame(maxWidth: .infinity, alignment: .leading).contentShape(Rectangle()) }
        .buttonStyle(RowPressStyle())
    } else {
      label
        .frame(maxWidth: .infinity, alignment: .leading)
        .contentShape(Rectangle())
        .background { link { EmptyView() }.opacity(0) }
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isButton)
    }
  }

  @ViewBuilder
  private func link<Content: View>(@ViewBuilder _ content: () -> Content) -> some View {
    switch target {
    case .route(let route): KettuRouteLink(value: route, indicator: false, label: content)
    case .page(let page): NavigationLink(destination: page, label: content)
    }
  }
}

extension RowLink where Page == Never {
  init(value route: AppRoute, @ViewBuilder label: () -> Label) {
    target = .route(route)
    self.label = label()
  }
}

struct SurfaceGround: View {
  let desk: Bool
  @Environment(\.kettuPalette) private var surfaceColors

  var body: some View { desk ? surfaceColors.desk : surfaceColors.app }
}

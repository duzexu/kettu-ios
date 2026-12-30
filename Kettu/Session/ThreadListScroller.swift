import KettuKit
import SwiftUI
import UIKit

/// SwiftUI List uses a table on iOS 15 and a collection view from iOS 16.
/// Both must go through the same live row checks before scrolling.
private protocol ThreadListBacking: UIScrollView {
  var hasUncommittedUpdates: Bool { get }
  var hasListDataSource: Bool { get }
  func threadCell(at point: CGPoint) -> UIView?
  var numberOfSections: Int { get }
  func numberOfItems(inSection section: Int) -> Int
  func scrollToItem(at indexPath: IndexPath, at position: UICollectionView.ScrollPosition, animated: Bool)
}

extension UICollectionView: ThreadListBacking {
  fileprivate func threadCell(at point: CGPoint) -> UIView? {
    indexPathForItem(at: point).flatMap { cellForItem(at: $0) }
  }

  fileprivate var hasListDataSource: Bool { dataSource != nil }
}

extension UITableView: ThreadListBacking {
  fileprivate func threadCell(at point: CGPoint) -> UIView? {
    indexPathForRow(at: point).flatMap { cellForRow(at: $0) }
  }

  fileprivate var hasListDataSource: Bool { dataSource != nil }

  fileprivate func numberOfItems(inSection section: Int) -> Int { numberOfRows(inSection: section) }

  fileprivate func scrollToItem(at indexPath: IndexPath, at position: UICollectionView.ScrollPosition, animated: Bool) {
    let alignment: UITableView.ScrollPosition =
      position.contains(.top) ? .top : position.contains(.bottom) ? .bottom : .middle
    scrollToRow(at: indexPath, at: alignment, animated: animated)
  }
}

private func threadList(in view: UIView) -> (any ThreadListBacking)? {
  if #available(iOS 16.0, *) { return view as? UICollectionView }
  return view as? UITableView
}

/// Drives `SessionScreen`'s conversation `List` scroll position directly through the backing
/// list outside SwiftUI's `UpdateCycle`, guarding every scroll against detached
/// windows, zero bounds, uncommitted batch updates, and stale out-of-bounds index paths.
///
/// Replacing `ScrollViewReader` + `ScrollViewProxy.scrollTo(_:anchor:)` on `List` avoids
/// `SwiftUI.UpdateCoalescingCollectionView.updateContent()` passing unvalidated index paths to
/// `UICollectionView.scrollToItem(at:at:animated:)`, which raises `NSInternalInconsistencyException`
/// (`SIGABRT`) on iOS 26 when the list shrinks or changes during reconnects.
final class ThreadListScroller {
  private struct Request {
    let generation: UInt64
    let isBottom: Bool
    let settle: Bool
    let landing: Bool
    let position: UICollectionView.ScrollPosition
    let animated: Bool
    let stopIfUserDragging: Bool
    let onlyIf: () -> Bool
    let onSettled: (() -> Void)?
    let resolveTarget: () -> ThreadListScrollPlan.Target?
  }

  private static let maxRetries = 8
  /// A thread that just opened may be drawn before its list is there.
  private static let maxLandingRetries = 40
  private static let retryInterval = KettuDuration.milliseconds(16)
  /// 首段跳底动画等待分片（6 × 60ms = 360ms），既覆盖系统动画时长，也能在用户触屏时快速让位。
  private static let animationWaitSteps = 6
  private static let animationWaitSlice = KettuDuration.milliseconds(60)
  /// 落地贴底收敛参数：处理下方自调整高度 cell 撑高 contentSize 与流式输出新增行。
  private static let maxSettlePasses = 12
  private static let settleInterval = KettuDuration.milliseconds(40)
  /// Frame-paced settle cadence during initial session landing so narrow-width self-sizing
  /// converges quickly before the landing veil lifts.
  private static let maxLandingSettlePasses = 18
  private static let landingSettleInterval = KettuDuration.milliseconds(16)
  private static let settleTolerance: Double = 2
  private static let requiredSettledChecks = 2
  /// Distance from the prior bottom within which synchronous `contentSize` growth keeps the
  /// viewport pinned to the bottom in the same Core Animation frame.
  private static let synchronousPinTolerance: Double = 48

  /// Follows the finger that moves the thread, such as for the header over a Bot's chat.
  let drag = ThreadDrag()
  private let tap = ThreadTap()
  private weak var listView: (any ThreadListBacking)? {
    didSet {
      drag.follow(listView)
      tap.follow(listView)
      observeContentSize(of: listView)
    }
  }
  /// Called as a row of the thread starts to open or close under the finger, and once it is done.
  var opening: ((_ now: Bool) -> Void)?
  /// Returns true when synchronous bottom-pinning should follow `contentSize` expansions.
  var shouldPinBottom: (() -> Bool)?
  /// True while a settling bottom scroll request (landing or jump-to-bottom) is in progress.
  private(set) var isSettlingBottom = false
  /// True during the initial non-animated bottom landing when opening a session.
  private(set) var isLanding = false
  private var open: OpenedRow?
  private var contentSizeObservation: NSKeyValueObservation?
  private var isAdjustingBottomOffset = false
  private var pendingBottomSync = false
  private weak var containerProbeView: UIView?
  private var requestGeneration: UInt64 = 0
  private var pendingRequest: Request?
  private var pendingTask: Task<Void, Never>?
  /// Where the last animated scroll to the end goes, for as long as it can take.
  private var sent: (to: CGFloat, until: CFTimeInterval)?

  isolated deinit {
    contentSizeObservation?.invalidate()
    contentSizeObservation = nil
    drag.follow(nil)
    tap.follow(nil)
    open?.link.invalidate()
    pendingTask?.cancel()
    pendingTask = nil
  }

  /// Attach the ancestor list found by a sentinel row.
  /// Defer scrolling until UIKit has finished updating the hierarchy.
  fileprivate func attach(_ listView: any ThreadListBacking) {
    let changed = self.listView !== listView
    self.listView = listView
    if changed, let request = pendingRequest {
      schedule(generation: request.generation)
    }
  }

  /// 记录挂在 `List` 背景上的常驻容器探测视图，作为哨兵行未入屏或 `List` 重建时的兜底定位锚点。
  func attachContainerProbe(_ view: UIView) {
    containerProbeView = view
    guard listView == nil || listView?.window == nil else { return }
    if resolveLiveList() != nil, let request = pendingRequest {
      schedule(generation: request.generation)
    }
  }

  /// Less than `screens` screens of the thread are left above what is on screen, as the list itself
  /// stands: SwiftUI's own reading of it stops for a moment after rows are put above. False while the
  /// list is not in a window, as behind another page.
  func isNearTop(_ screens: CGFloat) -> Bool {
    guard let list = resolveLiveList() else { return false }
    return list.contentOffset.y + list.adjustedContentInset.top < list.bounds.height * screens
  }

  /// True when the backing list is scrolled past its top edge (content lies above the
  /// top bar), read directly from UIKit so stale SwiftUI geometry cannot trigger premature prepends.
  var hasContentAboveTop: Bool {
    guard let list = resolveLiveList() else { return false }
    return list.contentOffset.y + list.adjustedContentInset.top > 4
  }

  /// True when the backing list currently rests within `settleTolerance` of its bottom.
  var isAtBottom: Bool {
    guard let list = resolveLiveList() else { return false }
    let remaining = ThreadListScrollPlan.remainingToBottom(
      currentOffsetY: Double(list.contentOffset.y),
      contentHeight: Double(list.contentSize.height),
      boundsHeight: Double(list.bounds.height),
      topInset: Double(list.adjustedContentInset.top),
      bottomInset: Double(list.adjustedContentInset.bottom)
    )
    return remaining <= Self.settleTolerance
  }

  /// Observes `contentSize` on the live list so self-sizing cells, late-arriving
  /// formulas/icons, and top insertions while following advance `contentOffset.y` synchronously in
  /// the same Core Animation frame instead of drifting upward and snapping back a frame later.
  private func observeContentSize(of list: UIScrollView?) {
    contentSizeObservation?.invalidate()
    contentSizeObservation = nil
    guard let list else { return }
    contentSizeObservation = list.observe(\.contentSize, options: [.old, .new]) { [weak self] list, change in
      MainActor.assumeIsolated {
        self?.handleContentSizeChange(in: list, oldSize: change.oldValue, newSize: change.newValue)
      }
    }
  }

  private func handleContentSizeChange(in list: UIScrollView, oldSize: CGSize?, newSize: CGSize?) {
    guard list.window != nil,
      list.bounds.width.isFinite, list.bounds.height.isFinite,
      list.bounds.width > 0, list.bounds.height > 0,
      let newSize, newSize.height.isFinite, newSize.height > 0
    else { return }
    guard !isOpening,
      !(list.isTracking || list.isDragging || list.isDecelerating),
      shouldPinBottom?() == true
    else { return }

    // Earlier lists already require the observed scroll phase to be idle in shouldPinBottom.
    if #available(iOS 17.4, *), list.isScrollAnimating { return }

    let oldHeight = (oldSize?.height.isFinite == true && (oldSize?.height ?? 0) > 0) ? oldSize!.height : 0
    let deltaH = newSize.height - oldHeight
    guard abs(deltaH) > 0.5 else { return }

    if isLanding || isSettlingBottom {
      applyBottomOffsetSynchronously(in: list)
      return
    }

    guard oldHeight > 0, deltaH > 0.5 else { return }
    let oldRemaining = ThreadListScrollPlan.remainingToBottom(
      currentOffsetY: Double(list.contentOffset.y),
      contentHeight: Double(oldHeight),
      boundsHeight: Double(list.bounds.height),
      topInset: Double(list.adjustedContentInset.top),
      bottomInset: Double(list.adjustedContentInset.bottom)
    )
    if oldRemaining <= Self.synchronousPinTolerance {
      applyBottomOffsetSynchronously(in: list)
    }
  }

  private func applyBottomOffsetSynchronously(in list: UIScrollView) {
    guard !isAdjustingBottomOffset else {
      pendingBottomSync = true
      return
    }
    isAdjustingBottomOffset = true
    defer {
      isAdjustingBottomOffset = false
      pendingBottomSync = false
    }
    var remainingPasses = 4
    repeat {
      pendingBottomSync = false
      let targetY = CGFloat(
        ThreadListScrollPlan.bottomContentOffsetY(
          contentHeight: Double(list.contentSize.height),
          boundsHeight: Double(list.bounds.height),
          topInset: Double(list.adjustedContentInset.top),
          bottomInset: Double(list.adjustedContentInset.bottom)
        )
      )
      guard targetY.isFinite else { break }
      if abs(targetY - list.contentOffset.y) > 0.5 {
        list.contentOffset = CGPoint(x: list.contentOffset.x, y: targetY)
      }
      remainingPasses -= 1
    } while pendingBottomSync && remainingPasses > 0
  }

  /// UIKit is taking the list somewhere this scroller did not send it, as after a tap on the status
  /// bar. Not so a list that SwiftUI lays out anew, which can stand at its top for a moment, or the
  /// way to an end that came closer, as when the phone turns.
  func isTakenElsewhere(phase: KettuScrollPhase) -> Bool {
    guard let listView else { return false }
    if #available(iOS 17.4, *) {
      guard listView.isScrollAnimating else { return false }
    } else {
      guard phase == .animating else { return false }
    }
    guard let sent, CACurrentMediaTime() < sent.until else { return true }
    return listView.contentOffset.y < sent.to - 2
  }

  /// A row that opens or closes under the finger.
  private struct OpenedRow {
    weak var cell: UIView?
    /// Its height before, and where in the list the finger was.
    let height: CGFloat
    let touched: CGFloat
    let until: CFTimeInterval
    let link: CADisplayLink
    let size: NSKeyValueObservation?
  }

  /// A row opens or closes under the finger. The list lets go of its end meanwhile: this is no new
  /// output, and going to the end would take the row away.
  var isOpening: Bool { open != nil }

  /// Called before the row changes, which is `gliding` to its new height or there at once.
  func holdForOpening(gliding: Bool) {
    cancel()
    open?.link.invalidate()
    open = nil
    guard let list = resolveLiveList() else { return }
    opening?(true)
    let link = CADisplayLink(
      target: DisplayTick { [weak self] in self?.keepOpenedInView() }, selector: #selector(DisplayTick.tick))
    let touched = tap.last(within: 1, in: list)
    let cell = touched.flatMap { list.threadCell(at: $0) }
    open = OpenedRow(
      cell: cell, height: cell?.frame.height ?? 0, touched: touched?.y ?? 0,
      until: CACurrentMediaTime() + OpenInPlace.rest, link: link,
      size: gliding ? Self.keepAtEnd(list) : nil)
    link.add(to: .main, forMode: .common)
  }

  /// A row that glides shut at the end takes the end up with it for a frame, before the list comes
  /// down. One that is shut at once does not: the list comes down by itself, and would do so twice.
  private static func keepAtEnd(_ list: UIScrollView) -> NSKeyValueObservation {
    list.observe(\.contentSize) { list, _ in
      MainActor.assumeIsolated {
        let end = list.contentSize.height + list.adjustedContentInset.bottom - list.bounds.height
        let top = -list.adjustedContentInset.top
        if list.contentOffset.y > max(end, top) { list.contentOffset.y = max(end, top) }
      }
    }
  }

  /// The row stays where it is, and the list only goes up by as much as what opened would reach under
  /// the composer, never so far that the line tapped leaves at the top.
  private func keepOpenedInView() {
    guard let opened = open else { return }
    guard let list = listView, CACurrentMediaTime() < opened.until, !list.isTracking else {
      opened.link.invalidate()
      open = nil
      opening?(false)
      return
    }
    guard let cell = opened.cell, cell.window != nil else { return }
    let grown = cell.frame.height - opened.height
    guard grown > 0 else { return }
    // From the finger to the end of its line, and the room a card's end wants over the composer.
    let line: CGFloat = 30
    let room: CGFloat = 18
    let top = list.bounds.minY + list.adjustedContentInset.top
    let bottom = list.bounds.maxY - list.adjustedContentInset.bottom
    let up = min(opened.touched + line + grown + room - bottom, opened.touched - line - top)
    if up > 0 { list.contentOffset.y += up }
  }

  /// Cancels any pending scroll request, such as when the user begins dragging, the screen leaves
  /// the window, or the displayed session changes.
  func cancel() {
    requestGeneration &+= 1
    pendingRequest = nil
    isSettlingBottom = false
    isLanding = false
    pendingBottomSync = false
    pendingTask?.cancel()
    pendingTask = nil
  }

  /// 调度一次带边界校验的滚底请求；`settle` 为 `true` 时会在动画落定后持续收敛到真实最底端。
  func scrollToBottom(
    animated: Bool,
    stopIfUserDragging: Bool = true,
    settle: Bool = false,
    landing: Bool = false,
    onlyIf: @escaping () -> Bool = { true },
    onSettled: (() -> Void)? = nil,
    resolveTarget: @escaping () -> ThreadListScrollPlan.Target?
  ) {
    enqueue(
      isBottom: true,
      settle: settle,
      landing: landing,
      position: .bottom,
      animated: animated,
      stopIfUserDragging: stopIfUserDragging,
      onlyIf: onlyIf,
      onSettled: onSettled,
      resolveTarget: resolveTarget
    )
  }

  /// Schedules a bounds-checked scroll to a specific row in section 0 of the conversation `List`.
  func scrollToRow(
    position: UICollectionView.ScrollPosition = .top,
    animated: Bool,
    stopIfUserDragging: Bool = false,
    onlyIf: @escaping () -> Bool = { true },
    resolveTarget: @escaping () -> ThreadListScrollPlan.Target?
  ) {
    enqueue(
      isBottom: false,
      settle: false,
      landing: false,
      position: position,
      animated: animated,
      stopIfUserDragging: stopIfUserDragging,
      onlyIf: onlyIf,
      onSettled: nil,
      resolveTarget: resolveTarget
    )
  }

  private func enqueue(
    isBottom: Bool,
    settle: Bool,
    landing: Bool,
    position: UICollectionView.ScrollPosition,
    animated: Bool,
    stopIfUserDragging: Bool,
    onlyIf: @escaping () -> Bool,
    onSettled: (() -> Void)?,
    resolveTarget: @escaping () -> ThreadListScrollPlan.Target?
  ) {
    // 若用户主动触发的跳底收敛正在进行中，普通流式跟随请求不应打断并覆盖它。
    if let active = pendingRequest,
      ThreadListScrollPlan.shouldPreserveActiveRequest(
        activeIsSettlingBottom: active.isBottom && active.settle,
        incomingIsBottom: isBottom,
        incomingSettles: settle
      )
    {
      return
    }
    requestGeneration &+= 1
    let request = Request(
      generation: requestGeneration,
      isBottom: isBottom,
      settle: settle,
      landing: landing,
      position: position,
      animated: animated,
      stopIfUserDragging: stopIfUserDragging,
      onlyIf: onlyIf,
      onSettled: onSettled,
      resolveTarget: resolveTarget
    )
    pendingRequest = request
    isSettlingBottom = isBottom && settle
    isLanding = isBottom && landing
    schedule(generation: request.generation)
  }

  private func schedule(generation: UInt64) {
    pendingTask?.cancel()
    pendingTask = Task { @MainActor [weak self] in
      await self?.execute(generation: generation)
    }
  }

  private func execute(generation: UInt64) async {
    // Read the list and scroll only after the current SwiftUI update.
    await Task.yield()

    let retries = pendingRequest?.settle == true ? Self.maxLandingRetries : Self.maxRetries
    for attempt in 0...retries {
      guard !Task.isCancelled,
        generation == requestGeneration,
        let request = pendingRequest,
        request.generation == generation
      else {
        return
      }
      guard request.onlyIf() else {
        clearIfCurrent(generation)
        return
      }
      guard let target = request.resolveTarget() else {
        clearIfCurrent(generation)
        return
      }

      let remainingRetries = retries - attempt
      guard let listView = resolveLiveList() else {
        if remainingRetries > 0 {
          try? await Task.kettuSleep(for: Self.retryInterval)
          continue
        }
        clearIfCurrent(generation)
        return
      }

      if request.stopIfUserDragging, listView.isTracking || listView.isDragging {
        clearIfCurrent(generation)
        return
      }

      let bounds = listView.bounds
      let hasNonZeroBounds =
        bounds.width.isFinite && bounds.height.isFinite && bounds.width > 0 && bounds.height > 0
      let hasWindow = listView.window != nil
      let hasUncommittedUpdates = listView.hasUncommittedUpdates

      let sectionItemCounts: [Int]
      if hasWindow, hasNonZeroBounds, !hasUncommittedUpdates, listView.hasListDataSource {
        let sectionCount = listView.numberOfSections
        var counts: [Int] = []
        counts.reserveCapacity(max(0, sectionCount))
        if sectionCount > 0 {
          for section in 0..<sectionCount {
            counts.append(listView.numberOfItems(inSection: section))
          }
        }
        sectionItemCounts = counts
      } else {
        sectionItemCounts = []
      }

      switch ThreadListScrollPlan.resolve(
        target: target,
        hasWindow: hasWindow,
        hasNonZeroBounds: hasNonZeroBounds,
        hasUncommittedUpdates: hasUncommittedUpdates,
        sectionItemCounts: sectionItemCounts,
        remainingRetries: remainingRetries
      ) {
      case .ready(let section, let item):
        switch target {
        case .bottom:
          // 等待首帧布局产出有效的 contentSize，避免过早算出 0 高度导致未滚动。
          let contentHeight = listView.contentSize.height
          if (!contentHeight.isFinite || contentHeight <= 0), remainingRetries > 0 {
            try? await Task.kettuSleep(for: Self.retryInterval)
            continue
          }
          scrollListToBottom(listView, animated: request.animated)
          if request.landing, !request.animated, !listView.hasUncommittedUpdates {
            // Force immediate narrow-width cell measurement at the bottom viewport while the
            // landing veil is still up, collapsing initial self-sizing passes into one frame.
            listView.layoutIfNeeded()
            scrollListToBottom(listView, animated: false)
          }
          var settled = true
          if request.settle {
            settled = await settleToBottom(
              generation: generation,
              request: request,
              initialAnimated: request.animated
            )
          }
          let notify = settled && pendingRequest?.generation == generation ? request.onSettled : nil
          clearIfCurrent(generation)
          notify?()
          return

        case .item:
          clearIfCurrent(generation)
          // Final defensive guard directly before UIKit's bounds assertion.
          guard listView.window != nil,
            !listView.hasUncommittedUpdates,
            listView.hasListDataSource,
            section >= 0,
            section < listView.numberOfSections,
            item >= 0,
            item < listView.numberOfItems(inSection: section)
          else {
            return
          }
          listView.scrollToItem(
            at: IndexPath(item: item, section: section),
            at: request.position,
            animated: request.animated
          )
          return
        }

      case .retry:
        try? await Task.kettuSleep(for: Self.retryInterval)

      case .drop:
        clearIfCurrent(generation)
        return
      }
    }

    clearIfCurrent(generation)
  }

  /// 直接使用与 `ThreadOutlineScroll.toEnd` 完全一致的底部偏移公式驱动 `setContentOffset`，
  /// 规避 `scrollToItem` 在 0pt/估算高度尾行与底部 `safeAreaInset` 下的欠滚或无响应问题。
  private func scrollListToBottom(_ listView: UIScrollView, animated: Bool) {
    let targetY = CGFloat(
      ThreadListScrollPlan.bottomContentOffsetY(
        contentHeight: Double(listView.contentSize.height),
        boundsHeight: Double(listView.bounds.height),
        topInset: Double(listView.adjustedContentInset.top),
        bottomInset: Double(listView.adjustedContentInset.bottom)
      )
    )
    guard targetY.isFinite else { return }
    // 若列表正处于惯性减速，先刹停惯性再启动滚底，防止 UIKit 减速动画吞掉本次跳转。
    if listView.isDecelerating {
      listView.setContentOffset(listView.contentOffset, animated: false)
    }
    guard abs(targetY - listView.contentOffset.y) > 0.5 else { return }
    sent = animated ? (targetY, CACurrentMediaTime() + 0.6) : nil
    listView.setContentOffset(
      CGPoint(x: listView.contentOffset.x, y: targetY),
      animated: animated
    )
  }

  /// 主动跳底动画结束后做多拍贴底校验：下方自调整高度 cell 撑高 `contentSize` 或流式新增行时，
  /// 自动无跳变补齐剩余距离直到真正贴合最底端；一旦用户触屏拖拽立即停手让位。
  private func settleToBottom(
    generation: UInt64,
    request: Request,
    initialAnimated: Bool
  ) async -> Bool {
    let interval = request.landing && !initialAnimated ? Self.landingSettleInterval : Self.settleInterval
    let maxPasses = request.landing && !initialAnimated ? Self.maxLandingSettlePasses : Self.maxSettlePasses

    if initialAnimated {
      for _ in 0..<Self.animationWaitSteps {
        try? await Task.kettuSleep(for: Self.animationWaitSlice)
        guard !Task.isCancelled,
          generation == requestGeneration,
          request.onlyIf(),
          let listView = resolveLiveList(),
          !(listView.isTracking || listView.isDragging)
        else {
          return false
        }
      }
    } else {
      try? await Task.kettuSleep(for: interval)
    }

    var settledChecks = 0
    var lastContentHeight: Double?
    for _ in 0..<maxPasses {
      guard !Task.isCancelled,
        generation == requestGeneration,
        request.onlyIf(),
        let listView = resolveLiveList(),
        listView.window != nil,
        !(listView.isTracking || listView.isDragging)
      else {
        return false
      }

      if !listView.hasUncommittedUpdates {
        let currentHeight = Double(listView.contentSize.height)
        let remaining = ThreadListScrollPlan.remainingToBottom(
          currentOffsetY: Double(listView.contentOffset.y),
          contentHeight: currentHeight,
          boundsHeight: Double(listView.bounds.height),
          topInset: Double(listView.adjustedContentInset.top),
          bottomInset: Double(listView.adjustedContentInset.bottom)
        )
        let heightChanged = lastContentHeight.map { abs(currentHeight - $0) > 1.0 } ?? false
        lastContentHeight = currentHeight
        if remaining > Self.settleTolerance || (request.landing && heightChanged) {
          settledChecks = 0
          if remaining > Self.settleTolerance {
            scrollListToBottom(listView, animated: false)
          }
        } else {
          settledChecks += 1
          if settledChecks >= Self.requiredSettledChecks {
            return true
          }
        }
      }

      try? await Task.kettuSleep(for: interval)
    }
    return !Task.isCancelled && generation == requestGeneration && request.onlyIf()
  }

  /// Rebind through the container probe if the list was detached or replaced.
  private func resolveLiveList() -> (any ThreadListBacking)? {
    if let listView, listView.window != nil {
      return listView
    }
    guard let probe = containerProbeView, let window = probe.window else {
      return nil
    }
    let probeFrame = probe.convert(probe.bounds, to: window)
    let localRoot = searchRoot(for: probe, in: window)
    if let matched = findMatchingList(in: localRoot, window: window, probeFrame: probeFrame) {
      self.listView = matched
      return matched
    }
    // Never the whole window: during a push or a pop the page under this one has a list of the same
    // frame, and scrolling that one leaves this thread at its top.
    return nil
  }

  /// The page the probe is on. A SwiftUI page's own view does not lead to its controller, so the
  /// nearest one may be the navigation controller, which holds the page under this one too.
  private func searchRoot(for probe: UIView, in window: UIWindow) -> UIView {
    var current = probe.superview
    while let view = current {
      if var controller = view.next as? UIViewController {
        while let page = controller.children.first(where: { $0.viewIfLoaded.map(probe.isDescendant(of:)) == true }) {
          controller = page
        }
        return controller.viewIfLoaded ?? view
      }
      current = view.superview
    }
    return window
  }

  private func findMatchingList(
    in root: UIView,
    window: UIWindow,
    probeFrame: CGRect
  ) -> (any ThreadListBacking)? {
    var candidates: [any ThreadListBacking] = []
    var stack: [UIView] = [root]
    while let current = stack.popLast() {
      if current.isHidden || current.alpha <= 0.01 { continue }
      if let listView = threadList(in: current), listView.window === window {
        candidates.append(listView)
      }
      stack.append(contentsOf: current.subviews)
    }
    guard !candidates.isEmpty else { return nil }
    let frames = candidates.map { $0.convert($0.bounds, to: window) }
    guard
      let matchedIndex = ThreadListScrollPlan.bestMatchingCollectionIndex(
        probeFrame: probeFrame,
        candidates: frames
      )
    else {
      return nil
    }
    return candidates[matchedIndex]
  }

  private func clearIfCurrent(_ generation: UInt64) {
    if pendingRequest?.generation == generation {
      pendingRequest = nil
      isSettlingBottom = false
      isLanding = false
      pendingTask = nil
    }
  }
}

/// Says how far the finger that moves the thread is from where it went down, as the list's own pan
/// has it. That is the finger's way alone, whatever else moves the thread.
final class ThreadDrag: NSObject {
  var moved: ((_ y: CGFloat, _ began: Bool) -> Void)?
  private weak var pan: UIPanGestureRecognizer?

  fileprivate func follow(_ list: UIScrollView?) {
    let next = list?.panGestureRecognizer
    guard next !== pan else { return }
    pan?.removeTarget(self, action: #selector(panned))
    next?.addTarget(self, action: #selector(panned))
    pan = next
  }

  @objc private func panned(_ pan: UIPanGestureRecognizer) {
    guard pan.state == .began || pan.state == .changed else { return }
    moved?(pan.translation(in: pan.view?.window).y, pan.state == .began)
  }
}

/// Remembers where the thread was last touched, and takes no touch from what is there.
private final class ThreadTap: UIGestureRecognizer {
  private var at: CGPoint = .zero
  private var time: CFTimeInterval = 0

  init() {
    super.init(target: nil, action: nil)
    cancelsTouchesInView = false
    delaysTouchesEnded = false
  }

  func follow(_ list: UIScrollView?) {
    guard view !== list else { return }
    view?.removeGestureRecognizer(self)
    list?.addGestureRecognizer(self)
  }

  /// In the list's own coordinates; nil when that was longer ago, as for VoiceOver.
  func last(within seconds: CFTimeInterval, in list: UIScrollView) -> CGPoint? {
    CACurrentMediaTime() - time < seconds ? at : nil
  }

  override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent) { remember(touches) }

  override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent) {
    remember(touches)
    state = .failed
  }

  override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent) { state = .failed }

  override func canPrevent(_ other: UIGestureRecognizer) -> Bool { false }
  override func canBePrevented(by other: UIGestureRecognizer) -> Bool { false }

  private func remember(_ touches: Set<UITouch>) {
    guard let touch = touches.first else { return }
    at = touch.location(in: view)
    time = CACurrentMediaTime()
  }
}

/// What a display link calls, so the link does not keep its owner.
private final class DisplayTick {
  private let action: () -> Void
  init(_ action: @escaping () -> Void) { self.action = action }
  @objc func tick() { action() }
}

/// Non-interactive probe placed inside conversation `List` sentinel rows so `ThreadListScroller`
/// captures the exact ancestor list backing this `SessionScreen` (never a sibling
/// sidebar `List` in split view).
struct ThreadListProbe: UIViewRepresentable {
  let scroller: ThreadListScroller

  func makeUIView(context: Context) -> ProbeView {
    let view = ProbeView()
    view.isUserInteractionEnabled = false
    view.backgroundColor = .clear
    view.scroller = scroller
    return view
  }

  func updateUIView(_ view: ProbeView, context: Context) {
    view.scroller = scroller
    view.attachIfPossible()
  }

  final class ProbeView: UIView {
    weak var scroller: ThreadListScroller?

    override func didMoveToSuperview() {
      super.didMoveToSuperview()
      attachIfPossible()
    }

    override func didMoveToWindow() {
      super.didMoveToWindow()
      attachIfPossible()
    }

    func attachIfPossible() {
      guard let scroller else { return }
      var candidate = superview
      while let view = candidate {
        if let listView = threadList(in: view) {
          scroller.attach(listView)
          return
        }
        candidate = view.superview
      }
    }
  }
}

/// Locate the conversation list even when both sentinel rows are offscreen.
struct ThreadListContainerProbe: UIViewRepresentable {
  let scroller: ThreadListScroller

  func makeUIView(context: Context) -> ContainerProbeView {
    let view = ContainerProbeView()
    view.isUserInteractionEnabled = false
    view.backgroundColor = .clear
    view.scroller = scroller
    return view
  }

  func updateUIView(_ view: ContainerProbeView, context: Context) {
    view.scroller = scroller
    view.registerIfPossible()
  }

  final class ContainerProbeView: UIView {
    weak var scroller: ThreadListScroller?

    override func didMoveToWindow() {
      super.didMoveToWindow()
      registerIfPossible()
    }

    override func layoutSubviews() {
      super.layoutSubviews()
      registerIfPossible()
    }

    func registerIfPossible() {
      guard let scroller else { return }
      scroller.attachContainerProbe(self)
    }
  }
}

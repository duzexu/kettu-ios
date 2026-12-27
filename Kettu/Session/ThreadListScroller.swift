import KettuKit
import SwiftUI
import UIKit

/// SwiftUI List uses a table on iOS 15 and a collection view from iOS 16.
/// Both must go through the same live row checks before scrolling.
private protocol ThreadListBacking: UIScrollView {
  var hasUncommittedUpdates: Bool { get }
  var hasListDataSource: Bool { get }
  var numberOfSections: Int { get }
  func numberOfItems(inSection section: Int) -> Int
  func scrollToItem(at indexPath: IndexPath, at position: UICollectionView.ScrollPosition, animated: Bool)
}

extension UICollectionView: ThreadListBacking {
  fileprivate var hasListDataSource: Bool { dataSource != nil }
}

extension UITableView: ThreadListBacking {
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
    let position: UICollectionView.ScrollPosition
    let animated: Bool
    let stopIfUserDragging: Bool
    let onlyIf: () -> Bool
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
  private static let settleTolerance: Double = 2
  private static let requiredSettledChecks = 2

  private weak var listView: (any ThreadListBacking)?
  private weak var containerProbeView: UIView?
  private var requestGeneration: UInt64 = 0
  private var pendingRequest: Request?
  private var pendingTask: Task<Void, Never>?

  isolated deinit {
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

  /// Cancels any pending scroll request, such as when the user begins dragging, the screen leaves
  /// the window, or the displayed session changes.
  func cancel() {
    requestGeneration &+= 1
    pendingRequest = nil
    pendingTask?.cancel()
    pendingTask = nil
  }

  /// 调度一次带边界校验的滚底请求；`settle` 为 `true` 时会在动画落定后持续收敛到真实最底端。
  func scrollToBottom(
    animated: Bool,
    stopIfUserDragging: Bool = true,
    settle: Bool = false,
    onlyIf: @escaping () -> Bool = { true },
    resolveTarget: @escaping () -> ThreadListScrollPlan.Target?
  ) {
    enqueue(
      isBottom: true,
      settle: settle,
      position: .bottom,
      animated: animated,
      stopIfUserDragging: stopIfUserDragging,
      onlyIf: onlyIf,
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
      position: position,
      animated: animated,
      stopIfUserDragging: stopIfUserDragging,
      onlyIf: onlyIf,
      resolveTarget: resolveTarget
    )
  }

  private func enqueue(
    isBottom: Bool,
    settle: Bool,
    position: UICollectionView.ScrollPosition,
    animated: Bool,
    stopIfUserDragging: Bool,
    onlyIf: @escaping () -> Bool,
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
      position: position,
      animated: animated,
      stopIfUserDragging: stopIfUserDragging,
      onlyIf: onlyIf,
      resolveTarget: resolveTarget
    )
    pendingRequest = request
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
          if request.settle {
            await settleToBottom(
              generation: generation,
              request: request,
              initialAnimated: request.animated
            )
          }
          clearIfCurrent(generation)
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
  ) async {
    if initialAnimated {
      for _ in 0..<Self.animationWaitSteps {
        try? await Task.kettuSleep(for: Self.animationWaitSlice)
        guard !Task.isCancelled,
          generation == requestGeneration,
          request.onlyIf(),
          let listView = resolveLiveList(),
          !(listView.isTracking || listView.isDragging)
        else {
          return
        }
      }
    } else {
      try? await Task.kettuSleep(for: Self.settleInterval)
    }

    var settledChecks = 0
    for _ in 0..<Self.maxSettlePasses {
      guard !Task.isCancelled,
        generation == requestGeneration,
        request.onlyIf(),
        let listView = resolveLiveList(),
        listView.window != nil,
        !(listView.isTracking || listView.isDragging)
      else {
        return
      }

      if !listView.hasUncommittedUpdates {
        let remaining = ThreadListScrollPlan.remainingToBottom(
          currentOffsetY: Double(listView.contentOffset.y),
          contentHeight: Double(listView.contentSize.height),
          boundsHeight: Double(listView.bounds.height),
          topInset: Double(listView.adjustedContentInset.top),
          bottomInset: Double(listView.adjustedContentInset.bottom)
        )
        if remaining > Self.settleTolerance {
          settledChecks = 0
          scrollListToBottom(listView, animated: false)
        } else {
          settledChecks += 1
          if settledChecks >= Self.requiredSettledChecks {
            return
          }
        }
      }

      try? await Task.kettuSleep(for: Self.settleInterval)
    }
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
      pendingTask = nil
    }
  }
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

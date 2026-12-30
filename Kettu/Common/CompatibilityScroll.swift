import SwiftUI
import UIKit

struct KettuScrollGeometry {
  let contentOffset: CGPoint
  let contentSize: CGSize
  let containerSize: CGSize
  let contentInsets: EdgeInsets
  let visibleRect: CGRect

  @available(iOS 18.0, *)
  init(_ geometry: ScrollGeometry) {
    contentOffset = geometry.contentOffset
    contentSize = geometry.contentSize
    containerSize = geometry.containerSize
    contentInsets = geometry.contentInsets
    visibleRect = geometry.visibleRect
  }

  init(_ scroll: UIScrollView) {
    contentOffset = scroll.contentOffset
    contentSize = scroll.contentSize
    containerSize = scroll.bounds.size
    let inset = scroll.adjustedContentInset
    let rtl = scroll.effectiveUserInterfaceLayoutDirection == .rightToLeft
    contentInsets = EdgeInsets(
      top: inset.top, leading: rtl ? inset.right : inset.left,
      bottom: inset.bottom, trailing: rtl ? inset.left : inset.right)
    visibleRect = scroll.bounds
  }
}

enum KettuScrollPhase {
  case idle, tracking, interacting, decelerating, animating

  @available(iOS 18.0, *)
  init(_ phase: ScrollPhase) {
    switch phase {
    case .idle: self = .idle
    case .tracking: self = .tracking
    case .interacting: self = .interacting
    case .decelerating: self = .decelerating
    case .animating: self = .animating
    @unknown default: self = .idle
    }
  }
}

extension View {
  /// iOS 15 supplies the refresh action but only List installs a pull control.
  @ViewBuilder
  func kettuScrollRefreshable(_ action: @escaping @MainActor @Sendable () async -> Void) -> some View {
    if #available(iOS 16.0, *) {
      refreshable { await action() }
    } else {
      background(ScrollProbe(pullToRefresh: true)).refreshable { await action() }
    }
  }

  @ViewBuilder
  func kettuScrollKeyboardDismissal(immediately: Bool = false) -> some View {
    if #available(iOS 16.0, *) {
      scrollDismissesKeyboard(immediately ? .immediately : .interactively)
    } else {
      background(ScrollProbe(dismissal: immediately ? .onDrag : .interactive))
    }
  }

  @ViewBuilder func kettuPlainListBackground() -> some View {
    if #available(iOS 16.0, *) {
      scrollContentBackground(.hidden)
    } else {
      background(ScrollProbe(plainList: true))
    }
  }

  /// For an unstyled Form that keeps its system background.
  @ViewBuilder func kettuQuietListRows() -> some View {
    if #available(iOS 16.0, *) { self } else { background(ScrollProbe(quietRows: true)) }
  }

  @ViewBuilder func kettuEditorBackground(fieldInsets: Bool = false) -> some View {
    if #available(iOS 16.0, *) {
      scrollContentBackground(.hidden)
    } else {
      background(ScrollProbe(editor: true, fieldInsets: fieldInsets))
    }
  }

  @ViewBuilder func kettuHideListIndicators() -> some View {
    if #available(iOS 16.0, *) {
      scrollIndicators(.hidden)
    } else {
      background(ScrollProbe(hideIndicators: true))
    }
  }

  @ViewBuilder func kettuScrollEnabled(_ enabled: Bool) -> some View {
    if #available(iOS 16.0, *) {
      scrollDisabled(!enabled)
    } else {
      background(ScrollProbe(scrolling: enabled))
    }
  }

  @ViewBuilder
  func kettuScrollGeometry<Value: Equatable>(
    for type: Value.Type, of transform: @escaping (KettuScrollGeometry) -> Value,
    action: @escaping (Value, Value) -> Void
  ) -> some View {
    if #available(iOS 18.0, *) {
      onScrollGeometryChange(for: type, of: { transform(KettuScrollGeometry($0)) }, action: action)
    } else {
      background(
        ScrollProbe(sample: { probe, scroll in
          let next = transform(KettuScrollGeometry(scroll))
          let old = probe.lastValue as? Value
          guard old != next else { return }
          probe.lastValue = next
          action(old ?? next, next)
        }))
    }
  }

  @ViewBuilder
  func kettuScrollPhase(_ action: @escaping (KettuScrollPhase, KettuScrollPhase) -> Void) -> some View {
    if #available(iOS 18.0, *) {
      onScrollPhaseChange { old, new in action(KettuScrollPhase(old), KettuScrollPhase(new)) }
    } else {
      background(ScrollProbe(phase: action))
    }
  }

  @ViewBuilder
  func kettuScrollVisibility(threshold: Double, _ action: @escaping (Bool) -> Void) -> some View {
    if #available(iOS 18.0, *) {
      onScrollVisibilityChange(threshold: threshold, action)
    } else {
      background(
        ScrollProbe(visibility: action) { probe, scroll in
          let rect = probe.convert(probe.bounds, to: scroll)
          let intersection = rect.intersection(scroll.bounds)
          let area = rect.width * rect.height
          let shown = area > 0 && !intersection.isNull && intersection.width * intersection.height >= threshold * area
          guard shown != probe.shown else { return }
          probe.shown = shown
          action(shown)
        })
    }
  }
}

// A background attached to a List or ScrollView sits beside its UIKit view.
// A row's visibility probe, in contrast, must follow its enclosing list.
private struct ScrollProbe: UIViewRepresentable {
  var pullToRefresh = false
  var plainList = false
  var quietRows = false
  var editor = false
  var fieldInsets = false
  var hideIndicators = false
  var scrolling: Bool?
  var dismissal: UIScrollView.KeyboardDismissMode?
  var phase: ((KettuScrollPhase, KettuScrollPhase) -> Void)?
  var visibility: ((Bool) -> Void)?
  var sample: ((Probe, UIScrollView) -> Void)?

  func makeUIView(context: Context) -> Probe {
    let view = Probe()
    view.isUserInteractionEnabled = false
    return view
  }

  func updateUIView(_ view: Probe, context: Context) {
    view.configuration = self
    if pullToRefresh { view.refresh = context.environment.refresh }
    view.animated = context.transaction.animation != nil && !context.transaction.disablesAnimations
    view.schedule()
  }

  static func dismantleUIView(_ view: Probe, coordinator: ()) {
    view.disconnect()
    view.configuration = nil
  }

  final class Probe: UIView {
    var configuration: ScrollProbe?
    var refresh: RefreshAction?
    private var refreshControl: UIRefreshControl?
    private var previousBounce: Bool?
    private var refreshing: Task<Void, Never>?
    var lastValue: Any?
    var shown = false
    var animated = false
    var extraInset = UIEdgeInsets.zero
    private weak var scroll: UIScrollView?
    private var previousDismissal: UIScrollView.KeyboardDismissMode?
    private var previousScrolling: Bool?
    private var indicators: (vertical: Bool, horizontal: Bool)?
    private var editorInsets: (inset: UIEdgeInsets, padding: CGFloat)?
    private var editorStyle: (background: UIColor?, opaque: Bool)?
    private var tableStyle: (color: UIColor?, padding: CGFloat)?
    private var observations: [NSKeyValueObservation] = []
    private var pending = false
    private var phase = KettuScrollPhase.idle
    private var lastOffset: CGPoint?
    private var idleCheck: Task<Void, Never>?

    override func didMoveToWindow() {
      super.didMoveToWindow()
      if window == nil { disconnect() } else { schedule() }
    }

    override func layoutSubviews() {
      super.layoutSubviews()
      schedule()
    }

    private func findScroll() -> UIScrollView? {
      var branch: UIView = self
      let row = configuration?.visibility != nil
      let editor = configuration?.editor == true
      while let parent = branch.superview {
        if row, let container = parent as? UIScrollView { return container }
        if !row {
          let frame = convert(bounds, to: parent)
          var best: UIScrollView?
          var bestScore: CGFloat = 0
          func visit(_ view: UIView) {
            guard !view.isHidden, view.alpha > 0 else { return }
            let rect = view.convert(view.bounds, to: parent)
            let overlap = rect.intersection(frame)
            guard !overlap.isEmpty || !view.clipsToBounds else { return }
            if let candidate = view as? UIScrollView {
              guard (candidate is UITextView) == editor, !overlap.isEmpty else { return }
              let score = overlap.width * overlap.height / max(1, rect.width * rect.height + frame.width * frame.height)
              if score > bestScore { bestScore = score; best = candidate }
            } else {
              for child in view.subviews { visit(child) }
            }
          }
          for sibling in parent.subviews where sibling !== branch { visit(sibling) }
          if let best, bestScore > 0.12 { return best }
          if parent is UIScrollView { break }
        }
        branch = parent
      }
      return nil
    }

    func schedule() {
      guard !pending, window != nil else { return }
      pending = true
      DispatchQueue.main.async { [weak self] in
        guard let self else { return }
        pending = false
        guard window != nil, configuration != nil, !bounds.isEmpty else { return }
        if scroll == nil || scroll?.window !== window || scroll?.isHidden == true {
          disconnect()
          guard let view = findScroll() else { return }
          connect(view)
        }
        guard let scroll else { return }
        if configuration?.plainList == true || configuration?.quietRows == true,
          let table = scroll as? UITableView, !table.isEditing
        {
          // SwiftUI supplies new cells after scrolling or a reload. These
          // lists draw persistent choices themselves, outside UITableView.
          for cell in table.visibleCells where cell.configurationUpdateHandler == nil {
            cell.configurationUpdateHandler = { [weak table] cell, state in
              guard let table, !table.isEditing, !table.allowsMultipleSelection else { return }
              // iOS 15 draws both the press and the release during a push,
              // even for selectionStyle.none. Reset only the cell's drawing,
              // leaving the table's index paths and delegate untouched.
              if state.isHighlighted && cell.isHighlighted {
                cell.setHighlighted(false, animated: false)
              }
              if state.isSelected && cell.isSelected {
                cell.setSelected(false, animated: false)
              }
            }
          }
        }
        if let enabled = configuration?.scrolling {
          if previousScrolling == nil { previousScrolling = scroll.isScrollEnabled }
          if scroll.isScrollEnabled != enabled { scroll.isScrollEnabled = enabled }
        }
        if let mode = configuration?.dismissal {
          if previousDismissal == nil { previousDismissal = scroll.keyboardDismissMode }
          if scroll.keyboardDismissMode != mode { scroll.keyboardDismissMode = mode }
        }
        if configuration?.phase != nil { readPhase(scroll) }
        configuration?.sample?(self, scroll)
      }
    }

    private func connect(_ view: UIScrollView) {
      scroll = view
      if configuration?.pullToRefresh == true {
        guard view.refreshControl == nil else { return }
        let control = UIRefreshControl()
        control.addTarget(self, action: #selector(pulled), for: .valueChanged)
        refreshControl = control
        previousBounce = view.alwaysBounceVertical
        view.alwaysBounceVertical = true
        view.refreshControl = control
        return
      }
      if configuration?.dismissal != nil || configuration?.scrolling != nil { return }
      if configuration?.hideIndicators == true {
        indicators = (view.showsVerticalScrollIndicator, view.showsHorizontalScrollIndicator)
        view.showsVerticalScrollIndicator = false
        view.showsHorizontalScrollIndicator = false
        return
      }
      if configuration?.editor == true {
        editorStyle = (view.backgroundColor, view.isOpaque)
        view.backgroundColor = .clear
        view.isOpaque = false
        if configuration?.fieldInsets == true, let editor = view as? UITextView {
          editorInsets = (editor.textContainerInset, editor.textContainer.lineFragmentPadding)
          editor.textContainerInset = .zero
          editor.textContainer.lineFragmentPadding = 0
        }
        return
      }
      if configuration?.plainList == true, let table = view as? UITableView {
        tableStyle = (table.backgroundColor, table.sectionHeaderTopPadding)
        table.backgroundColor = .clear
        table.sectionHeaderTopPadding = 0
      }
      func observe<T>(_ key: KeyPath<UIScrollView, T>) -> NSKeyValueObservation {
        view.observe(key, options: [.new]) { [weak self] _, _ in
          MainActor.assumeIsolated { self?.schedule() }
        }
      }
      observations = [observe(\.bounds), observe(\.contentSize), observe(\.adjustedContentInset)]
      if configuration?.phase != nil {
        view.panGestureRecognizer.addTarget(self, action: #selector(panned))
      }
    }

    @objc private func pulled() {
      guard let control = refreshControl, refreshing == nil else { return }
      guard let refresh else {
        control.endRefreshing()
        return
      }
      refreshing = Task { [weak self, weak control] in
        guard !Task.isCancelled else { return }
        await refresh()
        guard let self, let control, refreshControl === control else { return }
        control.endRefreshing()
        refreshing = nil
      }
    }

    @objc private func panned() {
      guard let scroll else { return }
      if scroll.panGestureRecognizer.state == .began { transition(.interacting) }
      schedule()
    }

    private func transition(_ next: KettuScrollPhase) {
      guard phase != next else { return }
      let old = phase
      phase = next
      configuration?.phase?(old, next)
    }

    private func readPhase(_ view: UIScrollView) {
      let moved = lastOffset.map { $0 != view.contentOffset } ?? false
      lastOffset = view.contentOffset
      if view.isDragging {
        transition(.interacting)
      } else if view.isDecelerating {
        transition(.decelerating)
      } else if view.isTracking {
        transition(.tracking)
      } else if moved && (phase == .idle || phase == .animating) {
        transition(.animating)
      } else if !moved || phase != .animating {
        transition(.idle)
      }

      // The final deceleration or a cancelled touch need not change the bounds.
      guard phase != .idle, idleCheck == nil else { return }
      idleCheck = Task { [weak self] in
        do { try await Task.sleep(nanoseconds: 50_000_000) } catch { return }
        self?.idleCheck = nil
        self?.schedule()
      }
    }

    func disconnect() {
      idleCheck?.cancel()
      idleCheck = nil
      refreshing?.cancel()
      refreshing = nil
      if let control = refreshControl {
        control.removeTarget(self, action: #selector(pulled), for: .valueChanged)
        control.endRefreshing()
        if let scroll, scroll.refreshControl === control {
          scroll.refreshControl = nil
          if let previousBounce { scroll.alwaysBounceVertical = previousBounce }
        }
        refreshControl = nil
        previousBounce = nil
      }
      observations.removeAll()
      if let table = scroll as? UITableView, let tableStyle {
        table.backgroundColor = tableStyle.color
        table.sectionHeaderTopPadding = tableStyle.padding
      }
      tableStyle = nil
      if let previousScrolling { scroll?.isScrollEnabled = previousScrolling }
      previousScrolling = nil
      if let indicators {
        scroll?.showsVerticalScrollIndicator = indicators.vertical
        scroll?.showsHorizontalScrollIndicator = indicators.horizontal
      }
      indicators = nil
      if let editorStyle {
        scroll?.backgroundColor = editorStyle.background
        scroll?.isOpaque = editorStyle.opaque
      }
      editorStyle = nil
      if let editorInsets, let editor = scroll as? UITextView {
        editor.textContainerInset = editorInsets.inset
        editor.textContainer.lineFragmentPadding = editorInsets.padding
      }
      editorInsets = nil
      if let previousDismissal { scroll?.keyboardDismissMode = previousDismissal }
      previousDismissal = nil
      scroll?.panGestureRecognizer.removeTarget(self, action: #selector(panned))
      if let scroll, extraInset != .zero {
        scroll.contentInset.top -= extraInset.top
        scroll.contentInset.left -= extraInset.left
      }
      if shown, let action = configuration?.visibility { DispatchQueue.main.async { action(false) } }
      if phase != .idle, let action = configuration?.phase {
        let previous = phase
        DispatchQueue.main.async { action(previous, .idle) }
      }
      shown = false
      phase = .idle
      extraInset = .zero
      lastValue = nil
      lastOffset = nil
      scroll = nil
    }
  }
}

// Keep the native binding on iOS 18. Earlier systems receive only explicit
// scroll requests, never a copy of the scroll view's continuously moving offset.
struct KettuScrollPosition {
  private var storage: Any?
  fileprivate var request = 0
  fileprivate var point: CGPoint?
  fileprivate var x: CGFloat?
  fileprivate var y: CGFloat?

  init(edge: Edge = .top) {
    if #available(iOS 18.0, *) {
      native = ScrollPosition(edge: edge)
    } else if edge == .leading {
      x = 0
    }
  }

  @available(iOS 18.0, *)
  fileprivate var native: ScrollPosition {
    get { storage as? ScrollPosition ?? ScrollPosition(edge: .top) }
    set { storage = newValue }
  }

  mutating func scrollTo(point: CGPoint) {
    if #available(iOS 18.0, *) {
      native.scrollTo(point: point)
    } else {
      request += 1
      self.point = point
      x = nil
      y = nil
    }
  }

  mutating func scrollTo(x: CGFloat) {
    if #available(iOS 18.0, *) {
      native.scrollTo(x: x)
    } else {
      request += 1
      point = nil
      self.x = x
      y = nil
    }
  }

  mutating func scrollTo(y: CGFloat) {
    if #available(iOS 18.0, *) {
      native.scrollTo(y: y)
    } else {
      request += 1
      point = nil
      x = nil
      self.y = y
    }
  }

  mutating func scrollToTop() {
    if #available(iOS 18.0, *) {
      native.scrollTo(edge: .top)
    } else {
      request += 1
      point = nil
      x = nil
      y = nil
    }
  }
}

extension View {
  @ViewBuilder
  func kettuScrollPosition(_ position: Binding<KettuScrollPosition>) -> some View {
    if #available(iOS 18.0, *) {
      scrollPosition(position.native)
    } else {
      background(
        ScrollProbe(sample: { probe, scroll in
          let value = position.wrappedValue
          guard probe.lastValue as? Int != value.request, scroll.contentSize.height > 0 else { return }
          if value.x != nil, scroll.contentSize.width <= 0 || scroll.bounds.width <= 0 { return }
          probe.lastValue = value.request
          var target = value.point ?? scroll.contentOffset
          let inset = scroll.adjustedContentInset
          if let x = value.x {
            target.x = x - inset.left
          } else if value.point == nil {
            target.y = value.y ?? -inset.top
          }
          target.x = max(-inset.left, min(target.x, scroll.contentSize.width - scroll.bounds.width + inset.right))
          target.y = max(-inset.top, min(target.y, scroll.contentSize.height - scroll.bounds.height + inset.bottom))
          scroll.setContentOffset(target, animated: probe.animated)
        }))
    }
  }

  @ViewBuilder
  func kettuDefaultScrollAnchor(_ anchor: UnitPoint) -> some View {
    if #available(iOS 17.0, *) {
      defaultScrollAnchor(anchor)
    } else {
      legacyAnchors(initial: anchor, changes: anchor, alignment: anchor)
    }
  }

  @ViewBuilder
  func kettuScrollAnchors(initial: UnitPoint? = nil, changes: UnitPoint? = nil, alignment: UnitPoint) -> some View {
    if #available(iOS 18.0, *) {
      if let initial, changes == nil {
        defaultScrollAnchor(initial, for: .initialOffset)
          .defaultScrollAnchor(alignment, for: .alignment)
      } else if let initial {
        defaultScrollAnchor(alignment, for: .alignment)
          .defaultScrollAnchor(initial, for: .initialOffset)
          .defaultScrollAnchor(changes, for: .sizeChanges)
      } else {
        defaultScrollAnchor(alignment, for: .alignment)
      }
    } else {
      legacyAnchors(initial: initial, changes: changes, alignment: alignment)
    }
  }

  private func legacyAnchors(initial: UnitPoint?, changes: UnitPoint?, alignment: UnitPoint) -> some View {
    background(
      ScrollProbe(sample: { probe, scroll in
        let size = scroll.contentSize
        let frame = scroll.bounds.size
        guard size.height > 0, size.width > 0, frame.height > 0, frame.width > 0 else { return }
        var inset = scroll.adjustedContentInset
        inset.top -= probe.extraInset.top
        inset.left -= probe.extraInset.left
        let extent = CGSize(
          width: size.width - frame.width + inset.left + inset.right,
          height: size.height - frame.height + inset.top + inset.bottom)
        let prior = probe.lastValue as? CGSize
        let horizontal = alignment == .trailing
        let extra = UIEdgeInsets(
          top: alignment == .bottom ? max(0, -extent.height) : 0,
          left: horizontal ? max(0, -extent.width) : 0, bottom: 0, right: 0)
        guard prior != extent || probe.extraInset != extra else { return }
        probe.lastValue = extent
        let oldExtra = probe.extraInset
        probe.extraInset = extra
        var target = scroll.contentOffset
        if oldExtra != extra {
          var base = scroll.contentInset
          base.top += extra.top - oldExtra.top
          base.left += extra.left - oldExtra.left
          scroll.contentInset = base
        }
        guard !scroll.isTracking, !scroll.isDragging, !scroll.isDecelerating else { return }
        let anchor = prior == nil ? initial : changes
        if horizontal {
          if extent.width < 0 || anchor == .trailing { target.x = extent.width - inset.left }
        } else if extent.height < 0 || anchor == .top || (oldExtra.top > 0 && anchor == nil) {
          target.y = -inset.top - extra.top
        } else if anchor == .bottom {
          target.y = extent.height - inset.top
        } else {
          return
        }
        if target != scroll.contentOffset { scroll.setContentOffset(target, animated: false) }
      }))
  }
}

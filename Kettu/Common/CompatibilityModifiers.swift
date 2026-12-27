import SwiftUI

@MainActor
func kettuAnnounce(_ message: String) {
  if #available(iOS 17.0, *) {
    AccessibilityNotification.Announcement(message).post()
  } else {
    UIAccessibility.post(notification: .announcement, argument: message)
  }
}

extension InsettableShape {
  @ViewBuilder
  func kettuFill(_ color: Color, border: Color, lineWidth: CGFloat) -> some View {
    if #available(iOS 17.0, *) {
      fill(color).strokeBorder(border, lineWidth: lineWidth)
    } else {
      fill(color).overlay { strokeBorder(border, lineWidth: lineWidth) }
    }
  }
}

extension View {
  /// Apply the font outside this modifier so both lines use the same metrics on iOS 15.
  @ViewBuilder func kettuReservedLines(_ count: Int) -> some View {
    if #available(iOS 16.0, *) {
      lineLimit(count, reservesSpace: true)
    } else {
      ZStack(alignment: .topLeading) {
        Text(verbatim: String(repeating: "\n", count: count - 1) + " ")
          .lineLimit(nil)
          .hidden()
          .accessibilityHidden(true)
          .allowsHitTesting(false)
        lineLimit(count)
      }
    }
  }

  @ViewBuilder
  func kettuBottomPadding(_ points: CGFloat) -> some View {
    if #available(iOS 17.0, *) {
      safeAreaPadding(.bottom, points)
    } else {
      safeAreaInset(edge: .bottom, spacing: 0) {
        Color.clear.frame(height: points).allowsHitTesting(false)
      }
    }
  }

  /// The original onChange overload reports only the new value on iOS 15 and 16.
  @ViewBuilder
  func kettuOnChange<Value: Equatable>(
    of value: Value, initial: Bool = false, _ action: @escaping (Value, Value) -> Void
  ) -> some View {
    if #available(iOS 17.0, *) {
      onChange(of: value, initial: initial, action)
    } else {
      onChange(of: value) { [value] next in action(value, next) }
        .onAppear { if initial { action(value, value) } }
    }
  }

  @ViewBuilder
  func kettuOnChange<Value: Equatable>(
    of value: Value, initial: Bool = false, _ action: @escaping () -> Void
  ) -> some View {
    if #available(iOS 17.0, *) {
      onChange(of: value, initial: initial, action)
    } else {
      kettuOnChange(of: value, initial: initial) { _, _ in action() }
    }
  }

  @ViewBuilder
  func kettuNavigationBarHidden(_ hidden: Bool = true) -> some View {
    if #available(iOS 18.0, *) {
      toolbarVisibility(hidden ? .hidden : .visible, for: .navigationBar)
    } else if #available(iOS 16.0, *) {
      toolbar(hidden ? .hidden : .visible, for: .navigationBar)
    } else {
      navigationBarHidden(hidden)
    }
  }

  @ViewBuilder
  func kettuTransaction<Value: Equatable>(
    value: Value, _ transform: @escaping (inout Transaction) -> Void
  ) -> some View {
    if #available(iOS 17.0, *) {
      transaction(value: value, transform)
    } else {
      modifier(ValueTransaction(value: value, transform: transform))
    }
  }
}

private struct ValueTransaction<Value: Equatable>: ViewModifier {
  let value: Value
  let transform: (inout Transaction) -> Void
  @State private var previous: Value

  init(value: Value, transform: @escaping (inout Transaction) -> Void) {
    self.value = value
    self.transform = transform
    _previous = State(initialValue: value)
  }

  func body(content: Content) -> some View {
    let changed = previous != value
    content.transaction { transaction in
      if changed { transform(&transaction) }
    }
    .kettuOnChange(of: value) { _, next in previous = next }
  }
}

private struct FittingKeyboardDismissal: EnvironmentKey {
  static let defaultValue: UIScrollView.KeyboardDismissMode? = nil
}

extension EnvironmentValues {
  fileprivate var fittingKeyboardDismissal: UIScrollView.KeyboardDismissMode? {
    get { self[FittingKeyboardDismissal.self] }
    set { self[FittingKeyboardDismissal.self] = newValue }
  }
}

extension View {
  /// FittingScrollView uses its underlying UIScrollView on iOS 15.
  @ViewBuilder
  func kettuFittingKeyboardDismissal(immediately: Bool = false) -> some View {
    if #available(iOS 16.0, *) {
      scrollDismissesKeyboard(immediately ? .immediately : .interactively)
    } else {
      environment(\.fittingKeyboardDismissal, immediately ? .onDrag : .interactive)
    }
  }
}

/// The system's scroll bounce policy became configurable from SwiftUI in iOS 16.4.
struct FittingScrollView<Content: View>: View {
  var axis: Axis.Set = .vertical
  var showsIndicators = true
  var scrolling: Bool? = nil
  @ViewBuilder var content: () -> Content

  var body: some View {
    if #available(iOS 16.4, *) {
      ScrollView(axis, showsIndicators: showsIndicators) { content() }
        .scrollBounceBehavior(.basedOnSize, axes: axis)
    } else {
      ScrollView(axis, showsIndicators: showsIndicators) {
        content().background(FittingScrollProbe(scrolling: scrolling, horizontal: axis == .horizontal))
      }
    }
  }
}

/// Repeat the existing button action without taking over taps or scroll gestures.
struct KettuRepeatingButton<Label: View>: View {
  var repeats = true
  let action: () -> Void
  @ViewBuilder var label: () -> Label

  @Environment(\.isEnabled) private var enabled
  @GestureState private var holding = false
  @State private var repeated = false

  var body: some View {
    if #available(iOS 17.0, *) {
      Button(action: action, label: label)
        .buttonRepeatBehavior(repeats ? .enabled : .disabled)
    } else if repeats {
      Button {
        if !repeated { action() }
      } label: {
        label()
      }
      .simultaneousGesture(
        LongPressGesture(minimumDuration: 0.45)
          .sequenced(before: LongPressGesture(minimumDuration: .infinity))
          .updating($holding) { phase, held, _ in
            if case .second(true, _) = phase { held = true }
          }
      )
      .task(id: holding && enabled) {
        guard holding && enabled else {
          // The button also receives the touch-up ending the long press.
          await Task.yield()
          if !Task.isCancelled { repeated = false }
          return
        }
        while !Task.isCancelled {
          repeated = true
          action()
          do { try await Task.sleep(nanoseconds: 85_000_000) } catch { return }
        }
      }
    } else {
      Button(action: action, label: label)
    }
  }
}

/// A horizontal row with hidden indicators and optional room for card shadows.
struct KettuHorizontalScroll<Content: View>: View {
  var margin: CGFloat? = nil
  var unclipped = false
  @ViewBuilder var content: () -> Content

  var body: some View {
    if #available(iOS 17.0, *) {
      let row = ScrollView(.horizontal) { content() }
        .scrollIndicators(.hidden)
        .scrollClipDisabled(unclipped)
      if let margin {
        row.contentMargins(.horizontal, margin, for: .scrollContent)
      } else {
        row
      }
    } else {
      ScrollView(.horizontal, showsIndicators: false) {
        content()
          .padding(.horizontal, margin ?? 0)
          .background {
            if unclipped { FittingScrollProbe(unclip: true) }
          }
      }
    }
  }
}

private struct FittingScrollProbe: UIViewRepresentable {
  var scrolling: Bool? = nil
  var unclip = false
  var horizontal = false

  final class Probe: UIView {
    private weak var scroll: UIScrollView?
    var unclip = false
    private var previousClipping: Bool?
    var horizontal = false
    private var previousBounce = false
    private var previousScrolling: Bool?
    var scrolling: Bool? {
      didSet {
        if let scroll, let scrolling {
          if previousScrolling == nil { previousScrolling = scroll.isScrollEnabled }
          if scroll.isScrollEnabled != scrolling { scroll.isScrollEnabled = scrolling }
        } else if let previousScrolling {
          scroll?.isScrollEnabled = previousScrolling
          self.previousScrolling = nil
        }
      }
    }
    private var previousDismissal: UIScrollView.KeyboardDismissMode?
    var dismissal: UIScrollView.KeyboardDismissMode? {
      didSet {
        guard dismissal != oldValue, let scroll else { return }
        updateDismissal(scroll)
      }
    }

    private func updateDismissal(_ scroll: UIScrollView) {
      if let dismissal {
        if previousDismissal == nil { previousDismissal = scroll.keyboardDismissMode }
        scroll.keyboardDismissMode = dismissal
      } else if let previousDismissal {
        scroll.keyboardDismissMode = previousDismissal
        self.previousDismissal = nil
      }
    }

    override func didMoveToWindow() {
      super.didMoveToWindow()
      restore()
      guard window != nil else { return }
      var ancestor = superview
      while let view = ancestor {
        if let scrollView = view as? UIScrollView {
          scroll = scrollView
          if unclip {
            previousClipping = scrollView.clipsToBounds
            scrollView.clipsToBounds = false
            return
          }
          if horizontal {
            previousBounce = scrollView.alwaysBounceHorizontal
            scrollView.alwaysBounceHorizontal = false
          } else {
            previousBounce = scrollView.alwaysBounceVertical
            scrollView.alwaysBounceVertical = false
          }
          updateDismissal(scrollView)
          if let scrolling {
            previousScrolling = scrollView.isScrollEnabled
            scrollView.isScrollEnabled = scrolling
          }
          return
        }
        ancestor = view.superview
      }
    }

    func restore() {
      if let previousClipping {
        scroll?.clipsToBounds = previousClipping
        self.previousClipping = nil
        scroll = nil
        return
      }
      if horizontal {
        scroll?.alwaysBounceHorizontal = previousBounce
      } else {
        scroll?.alwaysBounceVertical = previousBounce
      }
      if let previousScrolling { scroll?.isScrollEnabled = previousScrolling }
      previousScrolling = nil
      if let previousDismissal { scroll?.keyboardDismissMode = previousDismissal }
      previousDismissal = nil
      scroll = nil
    }
  }

  func makeUIView(context: Context) -> Probe {
    let view = Probe()
    view.horizontal = horizontal
    view.unclip = unclip
    view.isUserInteractionEnabled = false
    return view
  }

  func updateUIView(_ view: Probe, context: Context) {
    guard !unclip else { return }
    view.scrolling = scrolling
    view.dismissal = context.environment.fittingKeyboardDismissal
  }

  static func dismantleUIView(_ view: Probe, coordinator: ()) {
    view.restore()
  }
}

extension View {
  @ViewBuilder
  func kettuGeometry<Value: Equatable & Sendable>(
    for type: Value.Type, of transform: @escaping @Sendable (GeometryProxy) -> Value,
    action: @escaping (Value) -> Void
  ) -> some View {
    if #available(iOS 16.0, *) {
      onGeometryChange(for: type, of: transform, action: action)
    } else {
      background {
        GeometryReader { proxy in
          Color.clear.kettuOnChange(of: transform(proxy), initial: true) { _, value in action(value) }
        }
        .allowsHitTesting(false)
      }
    }
  }
}

extension View {
  /// Keep compact presentations anchored to the original control before iOS 16.4.
  @ViewBuilder
  func kettuPopover<Panel: View>(
    isPresented: Binding<Bool>, arrowEdge: Edge? = nil, background color: Color? = nil,
    @ViewBuilder content: @escaping () -> Panel
  ) -> some View {
    if #available(iOS 16.4, *) {
      popover(isPresented: isPresented, arrowEdge: arrowEdge) {
        if let color {
          content().presentationBackground(color).presentationCompactAdaptation(.popover)
        } else {
          content().presentationCompactAdaptation(.popover)
        }
      }
    } else {
      background {
        if isPresented.wrappedValue {
          LegacyPopover(isPresented: isPresented, arrowEdge: arrowEdge, color: color, panel: content())
            .allowsHitTesting(false)
        }
      }
    }
  }
}

private struct LegacyPopover<Panel: View>: UIViewControllerRepresentable {
  @Binding var isPresented: Bool
  let arrowEdge: Edge?
  let color: Color?
  let panel: Panel

  struct Root: View {
    let panel: Panel
    let environment: EnvironmentValues

    var body: some View {
      panel.environment(\.self, environment)
    }
  }

  final class Host: UIHostingController<Root> {
    func fit(_ available: CGSize) {
      let size = sizeThatFits(in: available)
      if preferredContentSize != size { preferredContentSize = size }
    }

    override func viewDidLayoutSubviews() {
      super.viewDidLayoutSubviews()
      if let window = view.window { fit(window.bounds.size) }
    }
  }

  final class Anchor: UIViewController, UIPopoverPresentationControllerDelegate {
    var host: Host?
    var close: (() -> Void)?

    override func viewDidAppear(_ animated: Bool) {
      super.viewDidAppear(animated)
      guard let host, let window = view.window, host.presentingViewController == nil else { return }
      host.popoverPresentationController?.sourceRect = view.bounds
      host.fit(window.bounds.size)
      present(host, animated: true)
    }

    override func viewDidLayoutSubviews() {
      super.viewDidLayoutSubviews()
      host?.popoverPresentationController?.sourceRect = view.bounds
    }

    func adaptivePresentationStyle(for controller: UIPresentationController) -> UIModalPresentationStyle {
      .none
    }

    func presentationControllerDidDismiss(_ presentationController: UIPresentationController) {
      host = nil
      close?()
    }
  }

  func makeUIViewController(context: Context) -> Anchor {
    let anchor = Anchor()
    anchor.view.isUserInteractionEnabled = false
    let host = Host(rootView: Root(panel: panel, environment: context.environment))
    host.modalPresentationStyle = .popover
    let popover = host.popoverPresentationController
    popover?.sourceView = anchor.view
    popover?.delegate = anchor
    anchor.host = host
    return anchor
  }

  func updateUIViewController(_ anchor: Anchor, context: Context) {
    anchor.close = { isPresented = false }
    guard let host = anchor.host else { return }
    host.rootView = Root(panel: panel, environment: context.environment)
    host.popoverPresentationController?.backgroundColor = color.map { UIColor($0) }
    host.view.backgroundColor = .clear
    let rtl = context.environment.layoutDirection == .rightToLeft
    let direction: UIPopoverArrowDirection =
      switch arrowEdge {
      case .top: .up
      case .bottom: .down
      case .leading: rtl ? .right : .left
      case .trailing: rtl ? .left : .right
      case nil: .any
      }
    host.popoverPresentationController?.permittedArrowDirections = direction
  }

  static func dismantleUIViewController(_ anchor: Anchor, coordinator: ()) {
    anchor.close = nil
    anchor.host?.dismiss(animated: true)
    anchor.host = nil
  }
}

// Before Group(subviews:) the stack distributes these modifiers to its
// children. Measure inside the card so hidden and conditional rows leave no line.
struct LegacyCardRows<Content: View>: View {
  var alignment: HorizontalAlignment = .center
  var inset: CGFloat = 0
  var horizontal: CGFloat = 0
  var vertical: CGFloat = 0
  var minimum: CGFloat = 0
  var spacing: CGFloat = 0
  @ViewBuilder var content: Content
  @Namespace private var card

  var body: some View {
    VStack(alignment: alignment, spacing: spacing) {
      content
        .padding(.horizontal, horizontal)
        .padding(.vertical, vertical)
        .frame(minHeight: minimum)
        .overlay {
          GeometryReader { proxy in
            if proxy.frame(in: .named(card)).minY > 0.25 {
              Palette.line.frame(height: 0.5).padding(.leading, inset).offset(y: -spacing)
            }
          }
          .allowsHitTesting(false)
        }
    }
    .coordinateSpace(name: card)
  }
}

// The catalog supplies its own ImageResource when the deployment target is below 17.
// The optional icon label keeps SwiftUI's shorter native overloads preferred when available.
extension Label where Title == Text, Icon == Image {
  @MainActor init(_ titleKey: LocalizedStringKey, image: ImageResource, imageLabel: Text? = nil) {
    self.init {
      Text(titleKey)
    } icon: {
      Image(icon: image, label: imageLabel)
    }
  }

  @_disfavoredOverload
  @MainActor init<S: StringProtocol>(_ title: S, image: ImageResource, imageLabel: Text? = nil) {
    self.init {
      Text(title)
    } icon: {
      Image(icon: image, label: imageLabel)
    }
  }
}

extension Button where Label == SwiftUI.Label<Text, Image> {
  @MainActor init(
    _ title: LocalizedStringKey, image: ImageResource, imageLabel: Text? = nil, role: ButtonRole? = nil,
    action: @escaping @MainActor () -> Void
  ) {
    self.init(role: role, action: action) { SwiftUI.Label(title, image: image, imageLabel: imageLabel) }
  }
}

enum KettuFeedback {
  case selection, success, lightImpact

  @available(iOS 17.0, *)
  var native: SensoryFeedback {
    switch self {
    case .selection: .selection
    case .success: .success
    case .lightImpact: .impact(weight: .light)
    }
  }

  func play() {
    switch self {
    case .selection: UISelectionFeedbackGenerator().selectionChanged()
    case .success: UINotificationFeedbackGenerator().notificationOccurred(.success)
    case .lightImpact: UIImpactFeedbackGenerator(style: .light).impactOccurred()
    }
  }
}

extension View {
  @ViewBuilder
  func kettuSensoryFeedback<Value: Equatable>(
    _ feedback: KettuFeedback, trigger: Value, condition: ((Value, Value) -> Bool)? = nil
  ) -> some View {
    if #available(iOS 17.0, *) {
      if let condition {
        sensoryFeedback(feedback.native, trigger: trigger, condition: condition)
      } else {
        sensoryFeedback(feedback.native, trigger: trigger)
      }
    } else {
      kettuOnChange(of: trigger) { old, new in
        if condition?(old, new) ?? true { feedback.play() }
      }
    }
  }
}

extension View {
  @ViewBuilder func kettuLegacyCompletion(finished: Bool, completion: @escaping @MainActor () -> Void) -> some View {
    if #available(iOS 17.0, *) {
      self
    } else {
      modifier(LegacyAnimationCompletion(animatableData: finished ? 1 : 0, completion: completion))
    }
  }
}

// Observe the same transaction as the transition, including interruptions and changes in animation speed.
private struct LegacyAnimationCompletion: AnimatableModifier {
  var animatableData: Double {
    didSet {
      if animatableData == 1 {
        DispatchQueue.main.async(execute: completion)
      }
    }
  }
  let completion: @MainActor () -> Void

  func body(content: Content) -> some View { content }
}

extension URL {
  /// Only for display labels. Keep the original URL for every action.
  var kettuDisplayHost: String? {
    if #available(iOS 16.0, *) { return host() }
    return URLComponents(url: self, resolvingAgainstBaseURL: false)?.percentEncodedHost
  }
}

extension View {
  @ViewBuilder func kettuFixedMenuOrder() -> some View {
    if #available(iOS 16.0, *) { menuOrder(.fixed) } else { self }
  }

  @ViewBuilder func kettuNavigationPicker() -> some View {
    if #available(iOS 16.0, *) {
      pickerStyle(.navigationLink)
    } else {
      // In a Form inside NavigationView the default style pushes the choices.
      pickerStyle(.automatic)
    }
  }
}

private struct MediumWeight: ViewModifier {
  @Environment(\.font) private var inherited

  func body(content: Content) -> some View {
    if #available(iOS 16.0, *) {
      content.fontWeight(.medium)
    } else {
      content.font((inherited ?? .body).weight(.medium))
    }
  }
}

extension View {
  func kettuMediumWeight() -> some View { modifier(MediumWeight()) }

  @ViewBuilder func kettuFieldKerning(_ amount: CGFloat) -> some View {
    if #available(iOS 16.0, *) { kerning(amount) } else { self }
  }
}

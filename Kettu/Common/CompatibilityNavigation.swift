import SwiftUI

/// NavigationStack and navigationDestination require iOS 16. The iOS 15
/// container must use a single column even inside an iPad split layout.
struct KettuNavigationStack<Root: View>: View {
  @ViewBuilder let root: () -> Root

  var body: some View {
    if #available(iOS 16.0, *) {
      NavigationStack(root: root)
    } else {
      NavigationView { root().background(LegacyBackStyle()) }
        .navigationViewStyle(.stack)
    }
  }
}

extension View {
  @ViewBuilder
  func kettuNavigationDestination<Item: Hashable, Destination: View>(
    item: Binding<Item?>, @ViewBuilder destination: @escaping (Item) -> Destination
  ) -> some View {
    if #available(iOS 17.0, *) {
      navigationDestination(item: item, destination: destination)
    } else {
      let presented = item.wrappedValue
      let active = Binding(
        get: { item.wrappedValue != nil },
        set: { showing, transaction in
          // A delayed pop must not clear a replacement destination.
          guard !showing, let presented, item.wrappedValue == presented else { return }
          item.transaction(transaction).wrappedValue = nil
        })
      kettuNavigationDestination(isPresented: active) {
        if let value = item.wrappedValue { destination(value).id(value) }
      }
    }
  }

  @ViewBuilder
  func kettuNavigationDestination<Destination: View>(
    isPresented: Binding<Bool>, @ViewBuilder destination: @escaping () -> Destination
  ) -> some View {
    if #available(iOS 16.0, *) {
      navigationDestination(isPresented: isPresented, destination: destination)
    } else {
      background {
        NavigationLink(isActive: isPresented) {
          destination().background(LegacyBackStyle())
        } label: {
          EmptyView()
        }
        .hidden()
        .accessibilityHidden(true)
      }
    }
  }
}

/// Value-based links first ship on iOS 16. Write through the enclosing
/// stack's own binding, including the distinct setters of the iPad columns.
private struct LegacyPathKey<Route: Hashable>: EnvironmentKey, Hashable {
  static var defaultValue: Binding<[Route]>? { nil }
}

private extension EnvironmentValues {
  subscript<Route>(path key: LegacyPathKey<Route>) -> Binding<[Route]>? {
    get { self[LegacyPathKey<Route>.self] }
    set { self[LegacyPathKey<Route>.self] = newValue }
  }
}

struct KettuRouteLink<Route: Hashable, Label: View>: View {
  let value: Route
  var indicator = true
  @ViewBuilder var label: Label
  @Environment(\.[path: LegacyPathKey<Route>()]) private var path

  var body: some View {
    if #available(iOS 16.0, *) {
      NavigationLink(value: value) { label }
    } else {
      Button {
        path?.wrappedValue.append(value)
      } label: {
        if indicator {
          ChevronRow { label.foregroundStyle(.primary) }
        } else {
          label
        }
      }
      .disabled(path == nil)
    }
  }
}

/// Adapts one homogeneous path. The caller still supplies both the binding
/// and the destination builder, including the iPad sidebar's distinct setter.
struct KettuPathStack<Route: Hashable, Root: View, Destination: View>: View {
  @Binding var path: [Route]
  @ViewBuilder let root: () -> Root
  @ViewBuilder let destination: (Route) -> Destination

  var body: some View {
    if #available(iOS 16.0, *) {
      NavigationStack(path: $path) {
        root().navigationDestination(for: Route.self, destination: destination)
      }
    } else {
      NavigationView {
        root().background {
          PathLink(path: $path, depth: 0, destination: destination)
        }
      }
      .navigationViewStyle(.stack)
      .environment(\.[path: LegacyPathKey<Route>()], $path)
    }
  }
}

private struct PathLink<Route: Hashable, Destination: View>: View {
  @Binding var path: [Route]
  let depth: Int
  let destination: (Route) -> Destination

  var body: some View {
    let prefix = path.prefix(depth + 1)
    let active = Binding(
      get: { path.count > depth },
      set: { presented in
        // A link being replaced must not pop a newer route.
        guard !presented, prefix.count > depth, path.starts(with: prefix) else { return }
        path = Array(path.prefix(depth))
      })
    LegacyBackStyle()
      .frame(width: 0, height: 0)
    NavigationLink(isActive: active) {
      if prefix.count > depth, let route = prefix.last {
        destination(route)
          .background { PathLink(path: $path, depth: depth + 1, destination: destination) }
          .id(route)
      }
    } label: {
      EmptyView()
    }
    .hidden()
    .accessibilityHidden(true)
  }
}

/// Style only this stack's native indicator. UIKit still handles pop, the
/// history menu, VoiceOver and the interactive edge gesture.
private struct LegacyBackStyle: UIViewControllerRepresentable {
  final class Controller: UIViewController {
    override func didMove(toParent parent: UIViewController?) {
      super.didMove(toParent: parent)
      apply()
    }

    override func viewWillAppear(_ animated: Bool) {
      super.viewWillAppear(animated)
      apply()
    }

    override func traitCollectionDidChange(_ previous: UITraitCollection?) {
      super.traitCollectionDidChange(previous)
      if traitCollection.hasDifferentColorAppearance(comparedTo: previous)
        || traitCollection.verticalSizeClass != previous?.verticalSizeClass
      {
        apply()
      }
    }

    private func apply() {
      guard let nav = navigationController else { return }
      var page: UIViewController = self
      while let parent = page.parent, parent !== nav { page = parent }
      guard page.parent === nav else { return }
      page.navigationItem.backButtonDisplayMode = .minimal
      let bar = nav.navigationBar
      let image = Self.indicator(for: traitCollection)
      // A per-page appearance (for example a transparent shrinking header)
      // takes precedence over the bar's legacy backIndicatorImage property.
      let standard = bar.standardAppearance.copy()
      // Keep the bar's material without UIKit's hairline when content scrolls underneath.
      standard.shadowColor = .clear
      standard.setBackIndicatorImage(image, transitionMaskImage: image)
      bar.standardAppearance = standard
      let item = page.navigationItem
      for appearance in [
        bar.scrollEdgeAppearance, bar.compactAppearance, bar.compactScrollEdgeAppearance,
        item.standardAppearance, item.scrollEdgeAppearance, item.compactAppearance, item.compactScrollEdgeAppearance,
      ] {
        appearance?.shadowColor = .clear
        appearance?.setBackIndicatorImage(image, transitionMaskImage: image)
      }
    }

    private static func indicator(for traits: UITraitCollection) -> UIImage {
      let compact = traits.verticalSizeClass == .compact
      let side: CGFloat = compact ? 32 : 44
      let size = CGSize(width: side, height: side)
      let config = UIImage.SymbolConfiguration(pointSize: compact ? 15 : 20, weight: .semibold)
      let symbol = UIImage(systemName: "chevron.left", withConfiguration: config) ?? UIImage(resource: .back)
      let ink = UIColor(Palette.ink).resolvedColor(with: traits)
      let arrow = symbol.withTintColor(ink, renderingMode: .alwaysOriginal)
      // UIKit aligns a 22-point back glyph at the 8-point leading margin.
      // Keep that alignment box while drawing the full circle at the page margin.
      let inset = (side - 22) / 2
      return UIGraphicsImageRenderer(size: size).image { _ in
        let circle = UIBezierPath(ovalIn: CGRect(origin: .zero, size: size).insetBy(dx: 0.5, dy: 0.5))
        UIColor(Palette.card).resolvedColor(with: traits).setFill()
        circle.fill()
        ink.withAlphaComponent(0.08).setStroke()
        circle.lineWidth = 0.5
        circle.stroke()
        arrow.draw(at: CGPoint(x: (side - arrow.size.width) / 2 - 1, y: (side - arrow.size.height) / 2))
      }
      .withAlignmentRectInsets(UIEdgeInsets(top: inset, left: -8, bottom: inset, right: 0))
      .withRenderingMode(.alwaysOriginal)
      .imageFlippedForRightToLeftLayoutDirection()
    }
  }

  func makeUIViewController(context: Context) -> Controller {
    let controller = Controller()
    controller.view.isUserInteractionEnabled = false
    controller.view.backgroundColor = .clear
    return controller
  }

  func updateUIViewController(_ controller: Controller, context: Context) {}
}

extension View {
  /// On iOS 15, NavigationView can show its bar again when the embedded
  /// TabView changes pages. Keep one guard outside the individual tabs.
  @ViewBuilder
  func kettuTabRootNavigationBarHidden() -> some View {
    if #available(iOS 16.0, *) {
      kettuNavigationBarHidden()
    } else {
      kettuNavigationBarHidden().background(LegacyBar(.tabRoot))
    }
  }

  /// All pages of this iOS 15 TabView supply their own controls. No page
  /// should restore the native bar when switching to its neighbour.
  func kettuReplacedTabBar() -> some View {
    background(LegacyBar(.replacedTab))
  }

  @ViewBuilder
  func kettuHiddenTabBar() -> some View {
    if #available(iOS 18.0, *) {
      toolbarVisibility(.hidden, for: .tabBar)
    } else if #available(iOS 16.0, *) {
      toolbar(.hidden, for: .tabBar)
    } else {
      background(LegacyBar(.tab))
    }
  }

  @ViewBuilder
  func kettuHiddenBottomBar() -> some View {
    if #available(iOS 18.0, *) {
      toolbarVisibility(.hidden, for: .bottomBar)
    } else if #available(iOS 16.0, *) {
      toolbar(.hidden, for: .bottomBar)
    } else {
      background(LegacyBar(.bottom))
    }
  }

  @ViewBuilder
  func kettuNavigationBackgroundHidden(_ hidden: Bool = true) -> some View {
    if #available(iOS 18.0, *) {
      toolbarBackgroundVisibility(hidden ? .hidden : .automatic, for: .navigationBar)
    } else if #available(iOS 16.0, *) {
      toolbarBackground(hidden ? .hidden : .automatic, for: .navigationBar)
    } else {
      background { if hidden { LegacyBar(.background) } }
    }
  }

  @ViewBuilder
  func kettuNavigationBackground(_ color: Color) -> some View {
    if #available(iOS 18.0, *) {
      containerBackground(color, for: .navigation)
    } else {
      background(color.ignoresSafeArea())
    }
  }
}

// SwiftUI has no tab or bottom bar visibility preferences on iOS 15.
// Limit changes to the presenting controller and restore them on a pop or cancelled transition.
private struct LegacyBar: UIViewControllerRepresentable {
  enum Kind { case tabRoot, replacedTab, tab, bottom, background, color(UIColor), dark }
  let kind: Kind

  init(_ kind: Kind) { self.kind = kind }

  final class Controller: UIViewController {
    var kind = Kind.tab
    var restore: (() -> Void)?

    override func viewWillAppear(_ animated: Bool) {
      super.viewWillAppear(animated)
      guard restore == nil else { return }
      switch kind {
      case .tabRoot:
        guard let nav = navigationController, nav.viewControllers.count == 1 else { return }
        let previous = nav.isNavigationBarHidden
        restore = { [weak nav] in nav?.setNavigationBarHidden(previous, animated: false) }
        if !previous { nav.setNavigationBarHidden(true, animated: animated) }
      case .replacedTab:
        tabBarController?.tabBar.isHidden = true
      case .tab:
        guard let bar = tabBarController?.tabBar else { return }
        let previous = bar.isHidden
        restore = { [weak bar] in bar?.isHidden = previous }
        bar.isHidden = true
      case .bottom:
        guard let nav = navigationController else { return }
        let previous = nav.isToolbarHidden
        restore = { [weak nav] in nav?.setToolbarHidden(previous, animated: false) }
        nav.setToolbarHidden(true, animated: false)
      case .dark:
        guard let bar = navigationController?.navigationBar else { return }
        let previous = bar.overrideUserInterfaceStyle
        restore = { [weak bar] in bar?.overrideUserInterfaceStyle = previous }
        bar.overrideUserInterfaceStyle = .dark
      case .background, .color:
        guard let item = navigationController?.topViewController?.navigationItem else { return }
        let standard = item.standardAppearance
        let edge = item.scrollEdgeAppearance
        let compact = item.compactAppearance
        let compactEdge = item.compactScrollEdgeAppearance
        restore = { [weak item] in
          item?.standardAppearance = standard
          item?.scrollEdgeAppearance = edge
          item?.compactAppearance = compact
          item?.compactScrollEdgeAppearance = compactEdge
        }
        let transparent = UINavigationBarAppearance()
        if case .color(let color) = kind {
          transparent.configureWithOpaqueBackground()
          transparent.backgroundColor = color
        } else {
          transparent.configureWithTransparentBackground()
        }
        transparent.shadowColor = .clear
        if let bar = navigationController?.navigationBar.standardAppearance {
          transparent.setBackIndicatorImage(
            bar.backIndicatorImage, transitionMaskImage: bar.backIndicatorTransitionMaskImage)
        }
        item.standardAppearance = transparent
        item.scrollEdgeAppearance = transparent
        item.compactAppearance = transparent
        item.compactScrollEdgeAppearance = transparent
      }
    }

    override func viewDidLayoutSubviews() {
      super.viewDidLayoutSubviews()
      // SwiftUI may reapply the bar preference after viewWillAppear. A push
      // or a cancelled swipe must leave the destination in charge of its bar.
      guard case .tabRoot = kind, restore != nil, let nav = navigationController,
        nav.viewControllers.count == 1, !nav.isNavigationBarHidden
      else { return }
      nav.setNavigationBarHidden(true, animated: false)
    }

    override func viewWillDisappear(_ animated: Bool) {
      super.viewWillDisappear(animated)
      reset()
    }

    func reset() {
      restore?()
      restore = nil
    }
  }

  func makeUIViewController(context: Context) -> Controller {
    let controller = Controller()
    controller.kind = kind
    controller.view.isUserInteractionEnabled = false
    controller.view.backgroundColor = .clear
    return controller
  }

  func updateUIViewController(_ controller: Controller, context: Context) {}

  static func dismantleUIViewController(_ controller: Controller, coordinator: ()) {
    controller.reset()
  }
}

extension View {
  @ViewBuilder func kettuNavigationBarColor(_ color: Color) -> some View {
    if #available(iOS 16.0, *) {
      toolbarBackground(color, for: .navigationBar)
    } else {
      background(LegacyBar(.color(UIColor(color))))
    }
  }

  @ViewBuilder func kettuDarkNavigationBar() -> some View {
    if #available(iOS 16.0, *) {
      toolbarColorScheme(.dark, for: .navigationBar)
    } else {
      background(LegacyBar(.dark))
    }
  }
}

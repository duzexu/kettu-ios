import KettuKit
import SwiftUI

@main
struct KettuApp: App {
  @UIApplicationDelegateAdaptor(AppDelegate.self) private var delegate
  @State private var app = AppModel()
  @ObservedObject private var themeStore = ThemeStore.shared
  @AppStorage("appearance") private var appearance = Appearance.system
  @AppStorage(TextSizeChoice.key) private var textSize = TextSizeChoice.followsIOS
  @AppStorage(TextSizeChoice.replyKey) private var replyTextSize = TextSizeChoice.followsInterface
  @AppStorage(TextSizeChoice.codeKey) private var codeTextSize = TextSizeChoice.followsInterface
  /// The text size the interface was last drawn at; a new one draws every page again, its stacks
  /// kept, since type is measured when a page is drawn.
  @State private var drawnTextSize: Int

  init() {
    Typography.registerFonts()
    ProjectIconImageCache.registerSvgRasterizer { svg in
      await BlockRenderer.shared.renderSvg(svg)?.image
    }
    let textSize = UserDefaults.standard.object(forKey: TextSizeChoice.key) as? Int ?? TextSizeChoice.followsIOS
    let replyTextSize =
      UserDefaults.standard.object(forKey: TextSizeChoice.replyKey) as? Int ?? TextSizeChoice.followsInterface
    let codeTextSize =
      UserDefaults.standard.object(forKey: TextSizeChoice.codeKey) as? Int ?? TextSizeChoice.followsInterface
    Typography.sizeTraits = TextSizeChoice.traits(textSize)
    Typography.replySizeTraits = TextSizeChoice.traits(replyTextSize)
    Typography.codeSizeTraits = TextSizeChoice.traits(codeTextSize)
    _drawnTextSize = State(initialValue: textSize)
  }

  var body: some Scene {
    WindowGroup {
      #if DEBUG
        if UserDefaults.standard.string(forKey: "KettuGallery") == "requests" {
          RequestGallery()
            .kettuThemeStore(themeStore)
            .preferredColorScheme(themeStore.effectiveColorScheme(for: appearance))
            .onAppear { themeStore.syncWindowScenes() }
        } else if UserDefaults.standard.string(forKey: "KettuGallery") == "mcp" {
          McpGallery()
            .kettuApplication(app)
            .kettuThemeStore(themeStore)
            .preferredColorScheme(themeStore.effectiveColorScheme(for: appearance))
            .onAppear { themeStore.syncWindowScenes() }
        } else if UserDefaults.standard.string(forKey: "KettuGallery") == "thread" {
          ThreadGallery()
            .kettuThemeStore(themeStore)
            .preferredColorScheme(themeStore.effectiveColorScheme(for: appearance))
            .onAppear { themeStore.syncWindowScenes() }
        } else if CardGallery.isOn {
          CardGallery()
        } else if UserDefaults.standard.bool(forKey: "KettuGallery") {
          KitGallery()
            .kettuThemeStore(themeStore)
            .preferredColorScheme(themeStore.effectiveColorScheme(for: appearance))
            .onAppear { themeStore.syncWindowScenes() }
        } else {
          root
        }
      #else
        root
      #endif
    }
  }

  private var root: some View {
    observingProperties([app.$allHosts, app.$hostFilter, app.$hostOrder, app.account.$status]) {
      observingProperties(app.allHosts.flatMap { [$0.$info, $0.$state, $0.$account, $0.$refusedAccount] }) {
        themedRoot
      }
    }
  }

  private var themedRoot: some View {
    let _ = themeStore.generation
    let onlineHostId = themeStore.targetHost(in: app)?.id
    return RootView()
      .modifier(LanguageStage())
      .kettuTextSize(drawnTextSize)
      .kettuApplication(app)
      .kettuThemeStore(themeStore)
      .preferredColorScheme(themeStore.effectiveColorScheme(for: appearance))
      .toggleStyle(.soft)
      .tint(Palette.control)
      // `.primary`, `.secondary` and `.tertiary` resolve to the kit's three text levels.
      .foregroundStyle(Palette.ink, Palette.ink2, Palette.ink3)
      .id(drawnTextSize)
      .onAppear {
        TextSizeChoice.apply(textSize)
        TextSizeChoice.applyReply(replyTextSize)
        TextSizeChoice.applyCode(codeTextSize)
        themeStore.syncWindowScenes()
      }
      .kettuOnChange(of: themeStore.generation) { _, _ in
        themeStore.syncWindowScenes()
      }
      .kettuOnChange(of: textSize) { _, next in
        TextSizeChoice.apply(next)
        drawnTextSize = next
      }
      .kettuOnChange(of: replyTextSize) { _, next in
        TextSizeChoice.applyReply(next)
      }
      .kettuOnChange(of: codeTextSize) { _, next in
        TextSizeChoice.applyCode(next)
      }
      .task(id: onlineHostId) {
        if let host = themeStore.targetHost(in: app) {
          await themeStore.refresh(from: host)
        }
      }
  }
}

private extension View {
  @ViewBuilder func kettuTextSize(_ choice: Int) -> some View {
    if #available(iOS 17.0, *) {
      self
    } else if TextSizeChoice.sizes.indices.contains(choice) {
      dynamicTypeSize(TextSizeChoice.size(choice))
    } else {
      self
    }
  }
}

/// Draws the interface again in a newly chosen language: it fades out, changes and rises back, its
/// pages and their stacks as they were.
private struct LanguageStage: ViewModifier {
  @EnvironmentObject private var app: AppModel
  @Environment(\.accessibilityReduceMotion) private var reduceMotion
  @State private var shown: String?
  @State private var hidden = false
  @State private var pendingLanguage: String?

  func body(content: Content) -> some View {
    content
      .environment(\.locale, ShownLanguage.locale)
      .id(shown)
      .opacity(hidden ? 0 : 1)
      .blur(radius: hidden && !reduceMotion ? 4 : 0)
      .offset(y: hidden && !reduceMotion ? 4 : 0)
      .background(Palette.app.ignoresSafeArea())
      .kettuLegacyCompletion(finished: hidden) {
        guard hidden, let code = pendingLanguage else { return }
        pendingLanguage = nil
        reveal(code)
      }
      .kettuOnChange(of: app.language) { _, next in
        let code = next.localization
        guard code != (shown ?? ShownLanguage.code ?? Bundle.main.preferredLocalizations.first) else { return }
        let fade = Animation.easeOut(duration: 0.14)
        if #available(iOS 17.0, *) {
          withAnimation(fade) {
            hidden = true
          } completion: {
            reveal(code)
          }
        } else {
          pendingLanguage = code
          withAnimation(fade) { hidden = true }
        }
      }
  }

  private func reveal(_ code: String) {
    ShownLanguage.show(code)
    shown = code
    withAnimation(.timingCurve(0.22, 1, 0.36, 1, duration: 0.32)) { hidden = false }
  }
}

enum Appearance: String, CaseIterable, Identifiable {
  case system, light, dark

  var id: String { rawValue }

  var colorScheme: ColorScheme? {
    switch self {
    case .system: nil
    case .light: .light
    case .dark: .dark
    }
  }

  var title: LocalizedStringKey {
    switch self {
    case .system: "System"
    case .light: "Light"
    case .dark: "Dark"
    }
  }
}

struct RootView: View {
  @EnvironmentObject private var app: AppModel
  @Environment(\.scenePhase) private var scenePhase

  var body: some View {
    Group {
      switch app.phase {
      case .welcome: WelcomeView()
      case .main: MainView()
      }
    }
    .kettuOnChange(of: app.phase == .main, initial: true) { _, main in app.lock.showsMain(main) }
    // Its first phase counts too: the model starts in the background until the scene says otherwise.
    .kettuOnChange(of: scenePhase, initial: true) { old, new in
      if old == .active && new == .inactive {
        // Refresh the Live Activity as soon as the app begins leaving the foreground so the
        // Dynamic Island already reflects the focused session before the swipe-up transition ends.
        NotificationsModel.shared.syncLiveActivitiesNow(force: true)
      }
      app.setForeground(new != .background)
      app.lock.sceneChanged(from: old, to: new)
    }
    .localNetworkNote(isPresented: Binding(get: { app.needsLocalNetworkNote }, set: { _ in })) {
      app.continueAfterLocalNetworkNote()
    }
    .linkConfirmation()
  }
}

extension View {
  /// The note before the first direct connection. The system's local network prompt says only
  /// what the app wrote, so this comes first.
  func localNetworkNote(isPresented: Binding<Bool>, onContinue: @escaping () -> Void) -> some View {
    fullScreenCover(isPresented: isPresented) {
      LocalNetworkNoteView(onContinue: onContinue)
    }
  }
}

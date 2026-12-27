import Combine
import KettuKit
import SwiftUI

/// Keep native read tracking on iOS 17+. On earlier releases SwiftUI subscribes
/// only to the properties read by this content, without copying their values.
@ViewBuilder
func observingProperties<Content: View>(
  _ publishers: @autoclosure () -> [ObservableObjectPublisher?],
  @ViewBuilder content: @escaping () -> Content
) -> some View {
  if #available(iOS 17.0, *) {
    content()
  } else {
    PropertyObserver(changes: PropertyChanges(publishers()), content: content)
  }
}

/// Observe a conditional set of properties (for example, the visible requests).
/// The view owns the subscription only. The values stay on their original objects.
@MainActor @ViewBuilder
func observingReads<Content: View>(@ViewBuilder content: @escaping () -> Content) -> some View {
  if #available(iOS 17.0, *) {
    content()
  } else {
    ReadObserver(content: content)
  }
}

private final class ReadChanges: ObservableObject {
  private let tracking = KettuReadTracking()

  func read<Value>(_ make: () -> Value) -> Value {
    tracking.read(make) { [weak self] in
      MainActor.assumeIsolated { self?.objectWillChange.send() }
    }
  }
}

private struct ReadObserver<Content: View>: View {
  @StateObject private var changes = ReadChanges()
  let content: () -> Content

  var body: some View { changes.read(content) }
}

private final class PropertyChanges: ObservableObject {
  let objectWillChange: Publishers.MergeMany<ObservableObjectPublisher>

  init(_ publishers: [ObservableObjectPublisher?]) {
    objectWillChange = Publishers.MergeMany(publishers.compactMap { $0 })
  }
}

private struct PropertyObserver<Content: View>: View {
  @ObservedObject var changes: PropertyChanges
  let content: () -> Content

  var body: some View { content() }
}

extension EnvironmentValues {
  @Entry fileprivate var legacyApplication: AppModel? = nil

  // Some sheets also run without the app environment, so absence must stay optional.
  var kettuOptionalApplication: AppModel? {
    if #available(iOS 17.0, *) { return self[AppModel.self] }
    return legacyApplication
  }
}

// Keep the type-based environment for native Observation clients. Older
// SwiftUI views bind the same instance through EnvironmentObject.
extension View {
  @ViewBuilder func kettuApplication(_ app: AppModel) -> some View {
    if #available(iOS 17.0, *) {
      environment(app).environmentObject(app)
    } else {
      environmentObject(app).environment(\.legacyApplication, app)
    }
  }
}

extension View {
  @ViewBuilder func kettuThemeStore(_ store: ThemeStore) -> some View {
    if #available(iOS 17.0, *) {
      environment(store).environmentObject(store)
    } else {
      environmentObject(store).modifier(LegacyThemeColors(generation: store.generation))
    }
  }
}

// Refresh the dynamic colors without replacing the navigation hierarchy.
private struct LegacyThemeColors: ViewModifier {
  let generation: Int
  @State private var colors = SurfacePalette.standard

  func body(content: Content) -> some View {
    content
      .environment(\.kettuPalette, colors)
      .tint(colors.control)
      .foregroundStyle(colors.ink, colors.ink2, colors.ink3)
      .kettuOnChange(of: generation) { colors = SurfacePalette() }
  }
}

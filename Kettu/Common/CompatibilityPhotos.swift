import KettuKit
import PhotosUI
import SwiftUI
import UniformTypeIdentifiers

/// Hold the system selection itself. Keep PhotosPickerItem out of stored property types on iOS 15.
@MainActor
struct KettuPhotoItem: @preconcurrency Equatable {
  private let item: AnyHashable

  @available(iOS 16.0, *)
  fileprivate init(_ item: PhotosPickerItem) { self.item = item }

  fileprivate init(_ item: PHPickerResult) { self.item = item }

  @available(iOS 16.0, *)
  fileprivate var native: PhotosPickerItem? { item.base as? PhotosPickerItem }

  private var provider: NSItemProvider { (item.base as! PHPickerResult).itemProvider }

  var supportedContentTypes: [UTType] {
    if #available(iOS 16.0, *), let native { return native.supportedContentTypes }
    return provider.registeredTypeIdentifiers.compactMap { UTType($0) }
  }

  func loadTransferable(type: PickedImageTransfer.Type) async throws -> PickedImageTransfer? {
    if #available(iOS 16.0, *), let native { return try await native.loadTransferable(type: type) }
    let provider = provider
    guard provider.hasItemConformingToTypeIdentifier(UTType.image.identifier) else { return nil }
    return try await load { continuation in
      provider.loadFileRepresentation(forTypeIdentifier: UTType.image.identifier) { url, error in
        if let error { return continuation.resume(throwing: error) }
        guard let url else { return continuation.resume(returning: nil) }
        // Check the file size and consume the provider's URL before it expires.
        let outcome = PhotoLibraryAttachment.readTransferredImage(from: url, maxBytes: ByteStreams.maxUpload)
        continuation.resume(returning: PickedImageTransfer(outcome: outcome))
      }
    }
  }

  func loadTransferable(type: PickedVideoTransfer.Type) async throws -> PickedVideoTransfer? {
    if #available(iOS 16.0, *), let native { return try await native.loadTransferable(type: type) }
    let provider = provider
    guard provider.hasItemConformingToTypeIdentifier(UTType.movie.identifier) else { return nil }
    return try await load { continuation in
      provider.loadFileRepresentation(forTypeIdentifier: UTType.movie.identifier) { url, error in
        if let error { return continuation.resume(throwing: error) }
        guard let url else { return continuation.resume(returning: nil) }
        // The URL expires as soon as this callback returns.
        let outcome = PhotoLibraryAttachment.stageTransferredVideo(from: url, maxBytes: ByteStreams.maxUpload)
        continuation.resume(returning: PickedVideoTransfer(outcome: outcome))
      }
    }
  }

  private func load<T: Sendable>(
    _ start: (CheckedContinuation<T?, any Error>) -> Progress
  ) async throws -> T? {
    let progress = Progress(totalUnitCount: 1)
    return try await withTaskCancellationHandler {
      try Task.checkCancellation()
      return try await withCheckedThrowingContinuation { continuation in
        progress.addChild(start(continuation), withPendingUnitCount: 1)
      }
    } onCancel: {
      progress.cancel()
    }
  }
}

@available(iOS 16.0, *)
@MainActor
private func nativeSelection(_ items: Binding<[KettuPhotoItem]>) -> Binding<[PhotosPickerItem]> {
  Binding(
    get: { items.wrappedValue.compactMap(\.native) },
    set: { items.wrappedValue = $0.map(KettuPhotoItem.init) })
}

extension View {
  @ViewBuilder
  func kettuPhotosPicker(
    isPresented: Binding<Bool>, selection: Binding<KettuPhotoItem?>, matching filter: PHPickerFilter
  ) -> some View {
    if #available(iOS 16.0, *) {
      photosPicker(
        isPresented: isPresented,
        selection: Binding(
          get: { selection.wrappedValue?.native },
          set: { selection.wrappedValue = $0.map(KettuPhotoItem.init) }),
        matching: filter)
    } else {
      sheet(isPresented: isPresented) {
        LegacyPhotosPicker(filter: filter, limit: 1) { selection.wrappedValue = $0.first }
      }
    }
  }

  @ViewBuilder
  func kettuPhotosPicker(
    isPresented: Binding<Bool>, selection: Binding<[KettuPhotoItem]>, maxSelectionCount: Int,
    matching filter: PHPickerFilter, preferredItemEncoding: PHPickerConfiguration.AssetRepresentationMode = .automatic
  ) -> some View {
    if #available(iOS 16.0, *) {
      photosPicker(
        isPresented: isPresented, selection: nativeSelection(selection), maxSelectionCount: maxSelectionCount,
        matching: filter, preferredItemEncoding: preferredItemEncoding == .compatible ? .compatible : .automatic)
    } else {
      sheet(isPresented: isPresented) {
        LegacyPhotosPicker(filter: filter, limit: maxSelectionCount, encoding: preferredItemEncoding) {
          selection.wrappedValue = $0
        }
      }
    }
  }
}

struct KettuPhotosPicker<Label: View & Sendable>: View {
  @Binding var selection: [KettuPhotoItem]
  let maxSelectionCount: Int
  let matching: PHPickerFilter
  @ViewBuilder let label: () -> Label
  @State private var choosing = false

  var body: some View {
    if #available(iOS 16.0, *) {
      let prepared = label()
      PhotosPicker(
        selection: nativeSelection($selection), maxSelectionCount: maxSelectionCount, matching: matching
      ) { prepared }
    } else {
      Button {
        choosing = true
      } label: {
        label()
      }
      .kettuPhotosPicker(
        isPresented: $choosing, selection: $selection, maxSelectionCount: maxSelectionCount, matching: matching)
    }
  }
}

private struct LegacyPhotosPicker: UIViewControllerRepresentable {
  let filter: PHPickerFilter
  let limit: Int
  let encoding: PHPickerConfiguration.AssetRepresentationMode
  let selected: ([KettuPhotoItem]) -> Void
  @Environment(\.dismiss) private var dismiss

  init(
    filter: PHPickerFilter, limit: Int, encoding: PHPickerConfiguration.AssetRepresentationMode = .automatic,
    selected: @escaping ([KettuPhotoItem]) -> Void
  ) {
    self.filter = filter
    self.limit = limit
    self.encoding = encoding
    self.selected = selected
  }

  func makeCoordinator() -> Coordinator { Coordinator(self) }

  func makeUIViewController(context: Context) -> PHPickerViewController {
    var configuration = PHPickerConfiguration()
    configuration.filter = filter
    configuration.selectionLimit = limit
    configuration.preferredAssetRepresentationMode = encoding
    let picker = PHPickerViewController(configuration: configuration)
    picker.delegate = context.coordinator
    return picker
  }

  func updateUIViewController(_ picker: PHPickerViewController, context: Context) {
    context.coordinator.parent = self
  }

  final class Coordinator: NSObject, PHPickerViewControllerDelegate {
    var parent: LegacyPhotosPicker
    init(_ parent: LegacyPhotosPicker) { self.parent = parent }

    func picker(_ picker: PHPickerViewController, didFinishPicking results: [PHPickerResult]) {
      parent.dismiss()
      if !results.isEmpty { parent.selected(results.map(KettuPhotoItem.init)) }
    }
  }
}

import LinkPresentation
import QuickLook
import SwiftUI
import UIKit
import UniformTypeIdentifiers

/// Native iOS QuickLook preview for downloaded remote documents (PDF, Office, iWork, RTF, audio, etc.).
struct QuickLookPreview: UIViewControllerRepresentable {
  let url: URL

  func makeCoordinator() -> Coordinator { Coordinator(url: url) }

  func makeUIViewController(context: Context) -> QLPreviewController {
    let controller = QLPreviewController()
    controller.dataSource = context.coordinator
    return controller
  }

  func updateUIViewController(_ controller: QLPreviewController, context: Context) {
    if context.coordinator.url != url {
      context.coordinator.url = url
      controller.reloadData()
    }
  }

  final class Coordinator: NSObject, QLPreviewControllerDataSource {
    var url: URL

    init(url: URL) { self.url = url }

    func numberOfPreviewItems(in controller: QLPreviewController) -> Int { 1 }

    func previewController(_ controller: QLPreviewController, previewItemAt index: Int) -> any QLPreviewItem {
      url as NSURL
    }
  }
}

/// Pass the original value to the system. A preview title and a message subject are separate metadata.
struct KettuShareLink<Label: View>: View {
  private enum Item {
    case url(URL, preview: String?)
    case text(String, subject: String?)
  }

  private let item: Item
  private let label: Label

  init(item: URL, preview: String? = nil, @ViewBuilder label: () -> Label) {
    self.item = .url(item, preview: preview)
    self.label = label()
  }

  init(item: String, subject: String? = nil, @ViewBuilder label: () -> Label) {
    self.item = .text(item, subject: subject)
    self.label = label()
  }

  var body: some View {
    if #available(iOS 16.0, *) {
      switch item {
      case .url(let url, let title?):
        ShareLink(item: url, preview: SharePreview(title)) { label }
      case .url(let url, nil):
        ShareLink(item: url) { label }
      case .text(let text, let subject):
        ShareLink(item: text, subject: subject.map { Text(verbatim: $0) }) { label }
      }
    } else {
      LegacyShareButton(label: label) {
        switch item {
        case .url(let url, let title): ActivityShareSheet(url: url, preview: title)
        case .text(let text, let subject): ActivityShareSheet(text: text, subject: subject)
        }
      }
    }
  }
}

struct KettuImageShareLink: View {
  let image: UIImage
  let title: String

  var body: some View {
    if #available(iOS 16.0, *) {
      ShareLink(item: Image(uiImage: image), preview: SharePreview(Text(verbatim: title), image: Image(uiImage: image)))
    } else {
      LegacyShareButton(label: Label("Share", systemImage: "square.and.arrow.up")) {
        ActivityShareSheet(image: image, preview: title)
      }
    }
  }
}

/// Both system representations ask for the very same file, only when a recipient requests it.
nonisolated protocol KettuFileExport: Sendable {
  static var contentType: UTType { get }
  /// Return a fresh temporary export for each request. Never return a source or shared cache file.
  func file() async throws -> URL
}

@available(iOS 16.0, *)
private nonisolated struct TransferFile<Item: KettuFileExport>: Transferable {
  let item: Item

  static var transferRepresentation: some TransferRepresentation {
    FileRepresentation(exportedContentType: Item.contentType) { transfer in
      SentTransferredFile(try await transfer.item.file())
    }
  }
}

struct KettuFileShareLink<Item: KettuFileExport, Label: View>: View {
  let item: Item
  let preview: String
  var menuShare: KettuMenuShare? = nil
  @ViewBuilder let label: () -> Label

  var body: some View {
    if #available(iOS 16.0, *) {
      ShareLink(item: TransferFile(item: item), preview: SharePreview(preview), label: label)
    } else if let menuShare {
      Button {
        menuShare(ActivityShareSheet(file: item, preview: preview))
      } label: {
        label()
      }
    } else {
      LegacyShareButton(label: label()) {
        ActivityShareSheet(file: item, preview: preview)
      }
    }
  }
}

private struct LegacyShareButton<Label: View>: View {
  let label: Label
  let sheet: () -> ActivityShareSheet
  @State private var presented: ActivityShareSheet?

  var body: some View {
    Button {
      presented = sheet()
    } label: {
      label
    }
    .modifier(SharePresentation(presented: $presented))
  }
}

/// The menu's transient buttons disappear on selection. Anchor the sheet to their row or card.
typealias KettuMenuShare = @MainActor (ActivityShareSheet) -> Void

extension View {
  @ViewBuilder
  func kettuShareMenu<Actions: View>(
    @ViewBuilder actions: @escaping (KettuMenuShare?) -> Actions
  ) -> some View {
    if #available(iOS 16.0, *) {
      contextMenu { actions(nil) }
    } else {
      modifier(LegacyShareMenu(actions: actions))
    }
  }

  @ViewBuilder
  func kettuShareMenu<Actions: View, Preview: View>(
    @ViewBuilder actions: @escaping (KettuMenuShare?) -> Actions, @ViewBuilder preview: () -> Preview
  ) -> some View {
    if #available(iOS 16.0, *) {
      contextMenu {
        actions(nil)
      } preview: {
        preview()
      }
    } else {
      // SwiftUI 3 lifts the original row. Custom context-menu previews arrived in iOS 16.
      modifier(LegacyShareMenu(actions: actions))
    }
  }
}

private struct LegacyShareMenu<Actions: View>: ViewModifier {
  let actions: (KettuMenuShare?) -> Actions
  @State private var presented: ActivityShareSheet?

  func body(content: Content) -> some View {
    content.contextMenu { actions { presented = $0 } }
      .modifier(SharePresentation(presented: $presented))
  }
}

private struct SharePresentation: ViewModifier {
  @Binding var presented: ActivityShareSheet?
  @Environment(\.horizontalSizeClass) private var width

  func body(content: Content) -> some View {
    if width == .regular {
      content.popover(item: $presented, attachmentAnchor: .rect(.bounds)) { $0 }
    } else {
      content.sheet(item: $presented) { $0.kettuSheetSizes(includesMedium: true) }
    }
  }
}

/// Presents one original item. Metadata never becomes a second attachment.
struct ActivityShareSheet: UIViewControllerRepresentable, Identifiable {
  let id = UUID()
  private let make: () -> UIActivityViewController

  init(url: URL, preview: String? = nil, keeping: AnyObject? = nil) {
    make = {
      let item: Any = if let preview { ShareSource(value: url, title: preview) } else { url }
      let sheet = UIActivityViewController(activityItems: [item], applicationActivities: nil)
      if let keeping {
        sheet.completionWithItemsHandler = { _, _, _, _ in withExtendedLifetime(keeping) {} }
      }
      return sheet
    }
  }

  fileprivate init(text: String, subject: String?) {
    make = {
      let item: Any = if let subject { ShareSource(value: text, subject: subject) } else { text }
      return UIActivityViewController(activityItems: [item], applicationActivities: nil)
    }
  }

  fileprivate init(image: UIImage, preview: String) {
    make = {
      let source = ShareSource(value: image, title: preview)
      return UIActivityViewController(activityItems: [source], applicationActivities: nil)
    }
  }

  fileprivate init<Item: KettuFileExport>(file: Item, preview: String) {
    make = {
      let provider = ExportActivityItem(file: file, preview: preview)
      return UIActivityViewController(activityItems: [provider], applicationActivities: nil)
    }
  }

  func makeUIViewController(context: Context) -> UIActivityViewController { make() }

  func updateUIViewController(_ controller: UIActivityViewController, context: Context) {}
}

/// On iOS 15, Save to Files can outlive a file representation's callback-scoped copy.
/// Markup and Print also need the file URL itself. Let UIKit request it on selection.
private nonisolated final class ExportActivityItem: UIActivityItemProvider, @unchecked Sendable {
  private let load: @Sendable () async throws -> URL
  private let preview: String
  private let progress = Progress.discreteProgress(totalUnitCount: 2)
  private let representation = NSItemProvider()
  private static let exportError = ProgressUserInfoKey("ExportError")

  init<Item: KettuFileExport>(file: Item, preview: String) {
    load = { try await file.file() }
    self.preview = preview
    // Advertise the actual type before UIKit selects an activity. A nil item registers no type.
    representation.registerItem(forTypeIdentifier: Item.contentType.identifier) { [progress] completion, _, _ in
      if let url = progress.fileURL {
        completion?(url as NSURL, nil)
      } else {
        completion?(nil, progress.userInfo[Self.exportError] as? Error ?? CancellationError())
      }
    }
    super.init(placeholderItem: representation)
  }

  override func activityViewControllerLinkMetadata(_ controller: UIActivityViewController) -> LPLinkMetadata? {
    let metadata = LPLinkMetadata()
    metadata.title = preview
    return metadata
  }

  // UIKit reads the item in super.main(). Keep the asynchronous export off its synchronous path.
  override var item: Any {
    if let url = progress.fileURL { return url }
    return representation
  }

  override var isAsynchronous: Bool { true }
  override var isExecuting: Bool { progress.completedUnitCount == 1 }
  override var isFinished: Bool { progress.isFinished }

  override func start() {
    willChangeValue(forKey: "isExecuting")
    progress.completedUnitCount = 1
    didChangeValue(forKey: "isExecuting")
    let task = Task {
      defer { finish() }
      do {
        guard !isCancelled else { return }
        try Task.checkCancellation()
        let url = try await load()
        try Task.checkCancellation()
        progress.fileURL = url
      } catch {
        // Forward the export error to the recipient without inventing an empty attachment.
        progress.setUserInfoObject(error, forKey: Self.exportError)
      }
      if !isCancelled { super.main() }
    }
    progress.cancellationHandler = { task.cancel() }
    if isCancelled { task.cancel() }
  }

  override func cancel() {
    super.cancel()
    progress.cancel()
  }

  private func finish() {
    willChangeValue(forKey: "isExecuting")
    willChangeValue(forKey: "isFinished")
    progress.completedUnitCount = 2
    didChangeValue(forKey: "isFinished")
    didChangeValue(forKey: "isExecuting")
  }
}

private final class ShareSource: NSObject, UIActivityItemSource {
  let value: Any
  let title: String?
  let subject: String?

  init(value: Any, title: String? = nil, subject: String? = nil) {
    self.value = value
    self.title = title
    self.subject = subject
  }

  func activityViewControllerPlaceholderItem(_ controller: UIActivityViewController) -> Any { value }

  func activityViewController(
    _ controller: UIActivityViewController, itemForActivityType activityType: UIActivity.ActivityType?
  ) -> Any? { value }

  func activityViewController(
    _ controller: UIActivityViewController, subjectForActivityType activityType: UIActivity.ActivityType?
  ) -> String { subject ?? "" }

  func activityViewControllerLinkMetadata(_ controller: UIActivityViewController) -> LPLinkMetadata? {
    guard let title else { return nil }
    let metadata = LPLinkMetadata()
    metadata.title = title
    if let url = value as? URL { metadata.originalURL = url }
    if let image = value as? UIImage { metadata.imageProvider = NSItemProvider(object: image) }
    return metadata
  }
}

/// Identifiable wrapper so a downloaded temp URL can drive `.sheet(item:)`.
struct SharedFileItem: Identifiable, Hashable {
  let id = UUID()
  let url: URL
  let name: String
}

extension URL {
  nonisolated func kettuExportPath(_ path: String, directory: Bool = false) -> URL {
    if #available(iOS 16.0, *) {
      return directory ? appending(path: path, directoryHint: .isDirectory) : appending(path: path)
    }
    return appendingPathComponent(path, isDirectory: directory)
  }
}

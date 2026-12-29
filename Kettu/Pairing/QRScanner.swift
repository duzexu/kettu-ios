import AVFoundation
import SwiftUI
import VisionKit
import os

/// Whether the scanner can use the camera.
enum CameraAccess {
  case checking
  case ready
  /// The user or a profile does not let Kettu use the camera.
  case denied
  /// No camera that reads codes, as on the simulator.
  case unsupported

  /// Asks for the camera the first time it is needed.
  static func request() async -> CameraAccess {
    guard QRScanner.isSupported else { return .unsupported }
    switch AVCaptureDevice.authorizationStatus(for: .video) {
    case .authorized: break
    case .notDetermined:
      guard await AVCaptureDevice.requestAccess(for: .video) else { return .denied }
    default: return .denied
    }
    return QRScanner.isAvailable ? .ready : .denied
  }
}

struct QRScanner: View {
  let scans: Int
  let paused: Bool
  let found: (String) -> Void

  static var isSupported: Bool {
    if #available(iOS 16.0, *) { return DataScannerViewController.isSupported }
    return AVCaptureDevice.default(for: .video) != nil
  }

  static var isAvailable: Bool {
    if #available(iOS 16.0, *) { return DataScannerViewController.isAvailable }
    return AVCaptureDevice.default(for: .video)?.isConnected == true
  }

  var body: some View {
    if #available(iOS 16.0, *) {
      VisionQRScanner(scans: scans, paused: paused, found: found)
    } else {
      CaptureQRScanner(scans: scans, paused: paused, found: found)
    }
  }
}

/// VisionKit's live scanner, reading QR codes only; Kettu draws its own frame over it.
@available(iOS 16.0, *)
private struct VisionQRScanner: UIViewControllerRepresentable {
  /// Changing it starts scanning over, so a code that stayed in view is read again.
  var scans: Int
  /// Pauses recognition while a scanned code is already being processed or covered by a sheet.
  var paused = false
  var found: (String) -> Void

  func makeCoordinator() -> Coordinator { Coordinator(found: found) }

  func makeUIViewController(context: Context) -> DataScannerViewController {
    let scanner = DataScannerViewController(
      recognizedDataTypes: [.barcode(symbologies: [.qr])], qualityLevel: .balanced, recognizesMultipleItems: false,
      isHighFrameRateTrackingEnabled: false, isPinchToZoomEnabled: true, isGuidanceEnabled: false,
      isHighlightingEnabled: false)
    scanner.delegate = context.coordinator
    return scanner
  }

  func updateUIViewController(_ scanner: DataScannerViewController, context: Context) {
    context.coordinator.found = found
    context.coordinator.paused = paused
    if paused {
      if scanner.isScanning { scanner.stopScanning() }
      return
    }
    if context.coordinator.scans != scans {
      context.coordinator.scans = scans
      scanner.stopScanning()
    }
    guard !scanner.isScanning else { return }
    do {
      try scanner.startScanning()
    } catch {
      Logger(subsystem: "sh.kettu.ios", category: "pairing").error(
        "The scanner did not start: \(error.localizedDescription)")
    }
  }

  static func dismantleUIViewController(_ scanner: DataScannerViewController, coordinator: Coordinator) {
    coordinator.paused = true
    scanner.delegate = nil
    scanner.stopScanning()
  }

  final class Coordinator: NSObject, DataScannerViewControllerDelegate {
    var found: (String) -> Void
    var scans = 0
    var paused = false

    init(found: @escaping (String) -> Void) {
      self.found = found
    }

    func dataScanner(
      _ dataScanner: DataScannerViewController, didAdd addedItems: [RecognizedItem], allItems: [RecognizedItem]
    ) {
      guard !paused else { return }
      for case .barcode(let code) in addedItems {
        if let text = code.payloadStringValue {
          found(text)
          break
        }
      }
    }
  }
}

/// VisionKit's DataScannerViewController first ships on iOS 16. Use only the
/// camera preview and QR output on iOS 15. CameraAccess owns all permission checks.
@available(iOS, deprecated: 16.0, message: "Use VisionQRScanner on iOS 16 and later.")
private struct CaptureQRScanner: UIViewControllerRepresentable {
  let scans: Int
  let paused: Bool
  let found: (String) -> Void

  func makeUIViewController(context: Context) -> Preview { Preview() }

  func updateUIViewController(_ preview: Preview, context: Context) {
    preview.found = found
    preview.paused = paused
    guard !paused else { return }
    if preview.scans != scans {
      preview.scans = scans
      preview.lastCode = nil
    }
  }

  static func dismantleUIViewController(_ preview: Preview, coordinator: ()) {
    preview.found = nil
    preview.capture.stop()
  }

  final class Preview: UIViewController, @preconcurrency AVCaptureMetadataOutputObjectsDelegate {
    let capture = Capture()
    var found: ((String) -> Void)?
    var scans = 0
    var lastCode: String?
    private var visible = false
    var paused = false {
      didSet {
        guard paused != oldValue, visible else { return }
        if paused { capture.stop() } else { capture.start() }
      }
    }
    private lazy var preview = AVCaptureVideoPreviewLayer(session: capture.session)

    override func viewDidLoad() {
      super.viewDidLoad()
      preview.videoGravity = .resizeAspectFill
      view.layer.addSublayer(preview)
      view.addGestureRecognizer(UIPinchGestureRecognizer(target: self, action: #selector(pinch)))
      capture.configure(delegate: self)
    }

    override func viewDidAppear(_ animated: Bool) {
      super.viewDidAppear(animated)
      visible = true
      if !paused { capture.start() }
    }

    override func viewDidDisappear(_ animated: Bool) {
      super.viewDidDisappear(animated)
      visible = false
      capture.stop()
    }

    override func viewDidLayoutSubviews() {
      super.viewDidLayoutSubviews()
      preview.frame = view.bounds
      guard let orientation = view.window?.windowScene?.interfaceOrientation,
        let video = AVCaptureVideoOrientation(rawValue: orientation.rawValue),
        let connection = preview.connection, connection.isVideoOrientationSupported
      else { return }
      connection.videoOrientation = video
    }

    @objc private func pinch(_ gesture: UIPinchGestureRecognizer) {
      guard gesture.state == .changed else { return }
      capture.zoom(by: gesture.scale)
      gesture.scale = 1
    }

    // The metadata delegate is installed on the main queue. Like didAdd, do not
    // resubmit a code that is still visible unless the caller starts a new scan.
    func metadataOutput(
      _ output: AVCaptureMetadataOutput, didOutput objects: [AVMetadataObject], from connection: AVCaptureConnection
    ) {
      guard visible, !paused else { return }
      let code = (objects.first as? AVMetadataMachineReadableCodeObject)?.stringValue
      guard lastCode != code else { return }
      lastCode = code
      if let code { found?(code) }
    }
  }

  /// The preview layer attaches on the main thread before configuration. All
  /// changes to the session and the camera run in order on the capture queue.
  nonisolated final class Capture: @unchecked Sendable {
    let session = AVCaptureSession()
    private let queue = DispatchQueue(label: "sh.kettu.ios.qr-preview")
    private var device: AVCaptureDevice?

    func configure(delegate: Preview) {
      queue.async { [self] in
        guard let camera = AVCaptureDevice.default(for: .video) else { return }
        do {
          let input = try AVCaptureDeviceInput(device: camera)
          let output = AVCaptureMetadataOutput()
          session.beginConfiguration()
          defer {
            session.commitConfiguration()
            DispatchQueue.main.async { [weak delegate] in delegate?.viewIfLoaded?.setNeedsLayout() }
          }
          guard session.canAddInput(input) else { return }
          session.addInput(input)
          guard session.canAddOutput(output) else { return }
          session.addOutput(output)
          guard output.availableMetadataObjectTypes.contains(.qr) else { return }
          output.metadataObjectTypes = [.qr]
          output.setMetadataObjectsDelegate(delegate, queue: .main)
          device = camera
        } catch {
          Logger(subsystem: "sh.kettu.ios", category: "pairing").error(
            "The scanner did not start: \(error.localizedDescription)")
        }
      }
    }

    func start() {
      queue.async { [self] in
        if device != nil, !session.isRunning { session.startRunning() }
      }
    }

    func stop() {
      queue.async { [self] in
        if session.isRunning { session.stopRunning() }
      }
    }

    func zoom(by scale: CGFloat) {
      queue.async { [self] in
        guard let device, scale.isFinite, (try? device.lockForConfiguration()) != nil else { return }
        defer { device.unlockForConfiguration() }
        device.videoZoomFactor = min(
          device.maxAvailableVideoZoomFactor, max(device.minAvailableVideoZoomFactor, device.videoZoomFactor * scale))
      }
    }
  }
}

import Foundation

extension URL {
  public static var kettuApplicationSupportDirectory: URL {
    if #available(iOS 16.0, *) { return .applicationSupportDirectory }
    return FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
  }

  public static var kettuCachesDirectory: URL {
    if #available(iOS 16.0, *) { return .cachesDirectory }
    return FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)[0]
  }

  public static var kettuTemporaryDirectory: URL {
    if #available(iOS 16.0, *) { return .temporaryDirectory }
    return FileManager.default.temporaryDirectory
  }

  public static var kettuDocumentsDirectory: URL {
    if #available(iOS 16.0, *) { return .documentsDirectory }
    return FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
  }

  public enum KettuDirectoryHint {
    case inferFromPath, isDirectory, notDirectory
  }

  /// Local paths only. Preserve the caller's directory hint without probing the filesystem.
  public func kettuAppendingLocal(path: String) -> URL {
    kettuAppendingLocal(path: path, directoryHint: .inferFromPath)
  }

  public func kettuAppendingLocal(path: String, directoryHint: KettuDirectoryHint) -> URL {
    if #available(iOS 16.0, *) {
      switch directoryHint {
      case .inferFromPath: return appending(path: path)
      case .isDirectory: return appending(path: path, directoryHint: .isDirectory)
      case .notDirectory: return appending(path: path, directoryHint: .notDirectory)
      }
    }
    let directory = directoryHint == .isDirectory || (directoryHint == .inferFromPath && path.hasSuffix("/"))
    return appendingPathComponent(path, isDirectory: directory)
  }
}

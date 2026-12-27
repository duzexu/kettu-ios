import Foundation

extension URL {
  public func kettuHost(percentEncoded: Bool = true) -> String? {
    if #available(iOS 16.0, *) { return host(percentEncoded: percentEncoded) }
    if !percentEncoded { return host }
    // Read the encoded spelling, including existing percent escapes and ASCII IDN labels.
    guard let parts = URLComponents(url: self, resolvingAgainstBaseURL: true),
      let range = parts.rangeOfHost, let url = parts.string, !range.isEmpty
    else { return nil }
    let value = url[range]
    if value.first == "[", value.last == "]" { return String(value.dropFirst().dropLast()) }
    return String(value)
  }

  func kettuEncodedUser() -> String? {
    if #available(iOS 16.0, *) { return user(percentEncoded: true) }
    return URLComponents(url: self, resolvingAgainstBaseURL: true)?.percentEncodedUser
  }

  func kettuEncodedPassword() -> String? {
    if #available(iOS 16.0, *) { return password(percentEncoded: true) }
    return URLComponents(url: self, resolvingAgainstBaseURL: true)?.percentEncodedPassword
  }

  public func kettuPath(percentEncoded: Bool = true) -> String {
    if #available(iOS 16.0, *) { return path(percentEncoded: percentEncoded) }
    guard let parts = URLComponents(url: self, resolvingAgainstBaseURL: true) else { return "" }
    return percentEncoded ? parts.percentEncodedPath : parts.path
  }

  func kettuDecodedFragment() -> String? {
    if #available(iOS 16.0, *) { return fragment(percentEncoded: false) }
    return URLComponents(url: self, resolvingAgainstBaseURL: true)?.fragment
  }
}

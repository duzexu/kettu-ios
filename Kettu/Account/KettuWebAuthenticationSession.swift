import AuthenticationServices
import SwiftUI

/// Keeps a single login presenter for callers on either side of the SwiftUI API changes.
nonisolated struct KettuWebAuthenticationSession: Sendable {
  let authenticate: @MainActor @Sendable (URL, String) async throws -> URL
}

extension EnvironmentValues {
  nonisolated var kettuWebAuthenticationSession: KettuWebAuthenticationSession {
    if #available(iOS 16.4, *) {
      let session = webAuthenticationSession
      return KettuWebAuthenticationSession { url, scheme in
        if #available(iOS 17.4, *) {
          return try await session.authenticate(
            using: url, callback: .customScheme(scheme), preferredBrowserSession: .shared, additionalHeaderFields: [:])
        }
        return try await session.authenticate(
          using: url, callbackURLScheme: scheme, preferredBrowserSession: .shared)
      }
    }
    return KettuWebAuthenticationSession { url, scheme in
      guard
        let window = UIApplication.shared.connectedScenes
          .compactMap({ $0 as? UIWindowScene })
          .first(where: { $0.activationState == .foregroundActive })?.keyWindow
      else { throw ASWebAuthenticationSessionError(.presentationContextNotProvided) }
      return try await WebAuthenticationPresenter(window: window).open(url, scheme: scheme)
    }
  }
}

/// iOS 15–16.3 has the system web authentication controller but no SwiftUI environment action.
@MainActor
private final class WebAuthenticationPresenter: NSObject, ASWebAuthenticationPresentationContextProviding {
  private let window: UIWindow
  private var session: ASWebAuthenticationSession?
  private var completion: CheckedContinuation<URL, any Error>?

  init(window: UIWindow) { self.window = window }

  func presentationAnchor(for session: ASWebAuthenticationSession) -> ASPresentationAnchor { window }

  func open(_ url: URL, scheme: String) async throws -> URL {
    try await withTaskCancellationHandler {
      try Task.checkCancellation()
      return try await withCheckedThrowingContinuation { continuation in
        completion = continuation
        let controller = ASWebAuthenticationSession(url: url, callbackURLScheme: scheme) { [weak self] url, error in
          Task { @MainActor in
            if let url {
              self?.finish(.success(url))
            } else {
              self?.finish(.failure(error ?? ASWebAuthenticationSessionError(.presentationContextInvalid)))
            }
          }
        }
        controller.presentationContextProvider = self
        session = controller
        if !controller.start() { finish(.failure(ASWebAuthenticationSessionError(.presentationContextInvalid))) }
      }
    } onCancel: {
      Task { @MainActor in
        self.session?.cancel()
        self.finish(.failure(CancellationError()))
      }
    }
  }

  private func finish(_ result: Result<URL, any Error>) {
    guard let completion else { return }
    self.completion = nil
    session = nil
    completion.resume(with: result)
  }
}

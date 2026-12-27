import Combine
import KettuKit
import Observation
import SwiftUI

@available(iOS 17.0, *)
extension HostPlugins: Observable {}

/// One host's Kettu plugins as the Marketplace, the composer, New session and the thread show them:
/// what is installed, and what the plugins and the user's own folder give the slash list, the `@`
/// menu, New session's roles and the links in replies. Read when a screen that needs it appears,
/// and again on `plugins.changed` and each connection while one does. A host before plugins says
/// so once per connection, and its screens show what they showed before.
@MainActor
final class HostPlugins: @preconcurrency ObservableObject {
  var objectWillChange: Publishers.MergeMany<ObservableObjectPublisher> {
    Publishers.MergeMany(
      [
        $installed, $refs, $commands, $roles, $own,
        $loaded, $error, $supported,
      ].compactMap { $0 })
  }

  let host: HostModel
  @KettuTracked private(set) var installed: [InstalledKettuPlugin] = []
  @KettuTracked private(set) var refs: [PluginRefSource] = []
  @KettuTracked private(set) var commands: [KettuCommand] = []
  @KettuTracked private(set) var roles: [KettuRole] = []
  /// The plugins the agents keep themselves, which Kettu only lists; read when the Marketplace asks.
  @KettuTracked private(set) var own: AgentOwnPlugins? = nil
  @KettuTracked private(set) var loaded = false
  @KettuTracked private(set) var error: String? = nil
  /// False once the host said it does not know plugins.
  @KettuTracked private(set) var supported = true
  private var followers = 0
  private var following: Task<Void, Never>?

  private static var all: [String: HostPlugins] = [:]

  /// The host's plugins, the same for every screen.
  static func of(_ host: HostModel) -> HostPlugins {
    if let plugins = all[host.id], plugins.host === host { return plugins }
    let plugins = HostPlugins(host: host)
    all[host.id] = plugins
    return plugins
  }

  private init(host: HostModel) {
    self.host = host
  }

  func plugin(_ id: String) -> InstalledKettuPlugin? { installed.first { $0.id == id } }

  /// The plugin installed from a listing of the Kettu Marketplace.
  func plugin(ofListing id: String) -> InstalledKettuPlugin? {
    installed.first { if case .kettu(let listing) = $0.source { return listing == id } else { return false } }
  }

  /// The plugin an item of the kept skills or MCP servers came with, by the id it is kept by:
  /// `plugin:<plugin>:<name>`.
  func plugin(ofItem id: String) -> InstalledKettuPlugin? {
    guard id.hasPrefix("plugin:") else { return nil }
    let rest = id.dropFirst("plugin:".count)
    guard let colon = rest.firstIndex(of: ":") else { return nil }
    return plugin(String(rest[..<colon]))
  }

  /// The plugin's title in the interface language, or the id until it is read.
  func title(of pluginId: String) -> String {
    plugin(pluginId)?.contents.shownTitle(locale: WorkflowLocale.code) ?? pluginId
  }

  /// The mention sources and link kinds of the plugins that are on.
  var mentionSources: [(plugin: PluginRefSource, source: PluginMentionDecl)] {
    refs.flatMap { plugin in plugin.mentions.map { (plugin, $0) } }
  }

  /// The plugin whose link kind names the address, with the kind.
  func link(for url: URL) -> (plugin: PluginRefSource, link: PluginLinkDecl)? {
    for plugin in refs {
      if let link = plugin.links.first(where: { $0.matches(url) }) { return (plugin, link) }
    }
    return nil
  }

  /// Keeps the lists current while the calling screen shows.
  func follow() async {
    followers += 1
    if following == nil {
      following = Task { [weak self] in await self?.run() }
    }
    // Held until the screen goes, which cancels this task.
    while !Task.isCancelled { try? await Task.kettuSleep(for: .seconds(3600)) }
    followers -= 1
    if followers == 0 {
      following?.cancel()
      following = nil
    }
  }

  private func run() async {
    let updates = host.updates()
    await load()
    for await update in updates {
      switch update {
      case .connected, .foreground: await load()
      case .event(let json) where json["type"]?.stringValue == "plugins.changed": await load()
      default: break
      }
    }
  }

  func load() async {
    guard host.state.isConnected else { return }
    let client = host.client
    async let list = Self.attempt { try await client.plugins() }
    async let sources = Self.attempt { try await client.pluginRefs() }
    async let slash = Self.attempt { try await client.kettuCommands() }
    async let named = Self.attempt { try await client.kettuRoles() }
    let (read, foundSources, foundSlash, foundNamed) = await (list, sources, slash, named)
    switch read {
    case .success(let plugins):
      installed = plugins
      supported = true
      error = nil
    case .failure(let failure):
      if (failure as? HostRequestError)?.unknownMethod == true {
        supported = false
        installed = []
        error = nil
      } else {
        error = failure.localizedDescription
      }
    }
    // Each list falls back to none: a host that lacks one still draws the others.
    refs = (try? foundSources.get()) ?? []
    commands = (try? foundSlash.get()) ?? []
    roles = (try? foundNamed.get()) ?? []
    loaded = true
  }

  private nonisolated static func attempt<T: Sendable>(_ body: @Sendable () async throws -> T) async -> Result<
    T, Error
  > {
    do { return .success(try await body()) } catch { return .failure(error) }
  }

  /// The agents' own plugins, read once the Marketplace shows them; a host without the call has none.
  func loadOwn(refresh: Bool = false) async {
    guard host.state.isConnected else { return }
    own = try? await host.client.ownPlugins(refresh: refresh)
  }

  /// Takes the host's answer to a change at once, before its event comes.
  func keep(_ plugin: InstalledKettuPlugin) {
    if let index = installed.firstIndex(where: { $0.id == plugin.id }) {
      installed[index] = plugin
    } else {
      installed.append(plugin)
    }
  }

  func drop(_ id: String) { installed.removeAll { $0.id == id } }
}

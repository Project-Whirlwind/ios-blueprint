import SwiftUI
import UIKit

/// How the app talks to a backend: the bundled in-memory mock (default when no
/// API_BASE_URL is configured, forced by the -mock-api launch argument), or the
/// live product API.
struct AppConfig {
    enum Mode {
        case mock
        case live(URL)
    }
    let mode: Mode

    var label: String {
        switch mode {
        case .mock: "mock (in-memory)"
        case .live(let url): url.absoluteString
        }
    }

    static func detect(
        arguments: [String] = ProcessInfo.processInfo.arguments,
        infoValue: String? = Bundle.main.object(forInfoDictionaryKey: "APIBaseURL") as? String
    ) -> AppConfig {
        if arguments.contains("-mock-api") {
            return AppConfig(mode: .mock)
        }
        if let raw = infoValue, !raw.isEmpty, let url = URL(string: raw), url.scheme != nil {
            return AppConfig(mode: .live(url))
        }
        return AppConfig(mode: .mock)
    }
}

@main
struct BlueprintApp: App {
    @State private var session: AuthSession
    private let client: any APIClient
    private let cache: ResponseCache
    private let config: AppConfig

    init() {
        let keychain = KeychainStore(
            service: Bundle.main.bundleIdentifier ?? "app.example.blueprint")
        if ProcessInfo.processInfo.arguments.contains("-reset-auth") {
            keychain.wipe()
        }
        // UI tests tap through transitions; animations make those taps flaky.
        if ProcessInfo.processInfo.arguments.contains("-disable-animations") {
            UIView.setAnimationsEnabled(false)
        }

        let config = AppConfig.detect()
        let cache = ResponseCache()
        let session = AuthSession(keychain: keychain)

        let client: any APIClient
        switch config.mode {
        case .mock:
            client = MockAPIClient()
        case .live(let baseURL):
            client = LiveAPIClient(
                baseURL: baseURL,
                tokenProvider: { force in
                    try await session.validAccessToken(forceRefresh: force)
                },
                onUnauthorized: {
                    await session.forceSignOut()
                }
            )
        }
        session.client = client
        session.onSignOut = { await cache.wipe() }

        self.config = config
        self.cache = cache
        self.client = client
        _session = State(initialValue: session)
    }

    var body: some Scene {
        WindowGroup {
            RootView(client: client, cache: cache, config: config)
                .environment(session)
        }
    }
}

struct RootView: View {
    @Environment(AuthSession.self) private var session
    let client: any APIClient
    let cache: ResponseCache
    let config: AppConfig

    var body: some View {
        if session.user != nil {
            MainTabView(client: client, cache: cache, config: config)
        } else {
            LoginView()
        }
    }
}

struct MainTabView: View {
    @State private var itemList: ItemListModel
    let config: AppConfig
    let cache: ResponseCache

    init(client: any APIClient, cache: ResponseCache, config: AppConfig) {
        _itemList = State(initialValue: ItemListModel(client: client, cache: cache))
        self.config = config
        self.cache = cache
    }

    var body: some View {
        TabView {
            ItemListView(model: itemList)
                .tabItem { Label("Items", systemImage: "square.stack") }
            SettingsView(config: config, cache: cache)
                .tabItem { Label("Settings", systemImage: "gearshape") }
        }
    }
}

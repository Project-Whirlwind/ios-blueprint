import SwiftUI

struct SettingsView: View {
    @Environment(AuthSession.self) private var session
    let config: AppConfig
    let cache: ResponseCache
    @State private var cacheCount = 0
    @State private var showSignOutConfirm = false

    var body: some View {
        NavigationStack {
            List {
                Section("Account") {
                    LabeledContent("Email", value: session.user?.email ?? "—")
                }
                Section("Diagnostics") {
                    LabeledContent("API endpoint", value: config.label)
                    LabeledContent("Cached responses", value: "\(cacheCount)")
                    Button("Clear cache") {
                        Task {
                            await cache.wipe()
                            cacheCount = await cache.entryCount
                        }
                    }
                    LabeledContent("Version", value: Self.versionString)
                }
                Section {
                    Button("Sign Out", role: .destructive) {
                        showSignOutConfirm = true
                    }
                    .accessibilityIdentifier("sign-out")
                }
            }
            .navigationTitle("Settings")
            .task { cacheCount = await cache.entryCount }
            .confirmationDialog(
                "Sign out?", isPresented: $showSignOutConfirm, titleVisibility: .visible
            ) {
                Button("Sign Out", role: .destructive) {
                    Task { await session.signOut() }
                }
            }
        }
    }

    private static var versionString: String {
        let version =
            Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String
            ?? "?"
        let build = Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "?"
        return "\(version) (\(build))"
    }
}

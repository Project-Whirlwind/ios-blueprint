import Foundation

/// Read-through cache: the last good decoded response per key, stored as JSON
/// files in Application Support. No sync engine, no offline mutations; just
/// "reopen the app in airplane mode and still see your stuff".
/// ponytail: flat files, one per key; move to SQLite only if key count or size
/// ever makes directory scans slow.
actor ResponseCache {
    private let directory: URL

    init(directory: URL? = nil) {
        self.directory =
            directory
            ?? FileManager.default
            .urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("ResponseCache", isDirectory: true)
    }

    func read<T: Decodable & Sendable>(_ type: T.Type, key: String) -> T? {
        guard let data = try? Data(contentsOf: fileURL(for: key)) else { return nil }
        return try? APIJSON.decoder.decode(type, from: data)
    }

    func write<T: Encodable & Sendable>(_ value: T, key: String) {
        guard let data = try? APIJSON.encoder.encode(value) else { return }
        try? FileManager.default.createDirectory(
            at: directory, withIntermediateDirectories: true)
        try? data.write(to: fileURL(for: key), options: .atomic)
    }

    func wipe() {
        try? FileManager.default.removeItem(at: directory)
    }

    var entryCount: Int {
        (try? FileManager.default.contentsOfDirectory(atPath: directory.path).count) ?? 0
    }

    private func fileURL(for key: String) -> URL {
        let safe = key.map { $0.isLetter || $0.isNumber ? $0 : "_" }
        return directory.appendingPathComponent(String(safe) + ".json")
    }
}

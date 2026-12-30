import Foundation

/// Offline-first outbox: edits are queued on the device and pushed when the connection is back.
public actor SyncQueue {
    private var pending: [UUID: Inspection] = [:]
    private let api: InspectionAPI
    private let fileURL: URL?

    public init(api: InspectionAPI, fileURL: URL? = nil) {
        self.api = api
        self.fileURL = fileURL
        if let fileURL, let data = try? Data(contentsOf: fileURL),
           let saved = try? JSONDecoder().decode([Inspection].self, from: data) {
            pending = Dictionary(uniqueKeysWithValues: saved.map { ($0.id, $0) })
        }
    }

    public var count: Int { pending.count }

    /// Keeps only the latest version of each inspection.
    public func enqueue(_ inspection: Inspection) {
        pending[inspection.id] = inspection
        persist()
    }

    /// Uploads everything; failed items stay queued for the next attempt. Returns how many were sent.
    @discardableResult
    public func flush() async -> Int {
        var sent = 0
        for inspection in pending.values.sorted(by: { $0.updatedAt < $1.updatedAt }) {
            do {
                try await api.upload(inspection)
                pending[inspection.id] = nil
                sent += 1
            } catch {
                continue
            }
        }
        persist()
        return sent
    }

    private func persist() {
        guard let fileURL else { return }
        try? JSONEncoder().encode(Array(pending.values)).write(to: fileURL, options: .atomic)
    }
}

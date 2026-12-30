import Foundation

public enum AnswerStatus: String, Codable, Sendable, CaseIterable {
    case pass, fail, notApplicable
}

public struct ChecklistItem: Codable, Identifiable, Hashable, Sendable {
    public let id: UUID
    public var title: String
    public var status: AnswerStatus?

    public init(id: UUID = UUID(), title: String, status: AnswerStatus? = nil) {
        self.id = id
        self.title = title
        self.status = status
    }
}

public struct Inspection: Codable, Identifiable, Hashable, Sendable {
    public let id: UUID
    public var site: String
    public var items: [ChecklistItem]
    public var updatedAt: Date

    public init(id: UUID = UUID(), site: String, items: [ChecklistItem], updatedAt: Date = Date()) {
        self.id = id
        self.site = site
        self.items = items
        self.updatedAt = updatedAt
    }

    /// Share of answered items, 0...1.
    public var progress: Double {
        guard !items.isEmpty else { return 0 }
        return Double(items.filter { $0.status != nil }.count) / Double(items.count)
    }

    /// Score 0...100 over the items that apply (not-applicable items are ignored).
    public var score: Int {
        let scored = items.compactMap(\.status).filter { $0 != .notApplicable }
        guard !scored.isEmpty else { return 100 }
        return Int((Double(scored.filter { $0 == .pass }.count) / Double(scored.count) * 100).rounded())
    }

    public var isComplete: Bool { items.allSatisfy { $0.status != nil } }
}

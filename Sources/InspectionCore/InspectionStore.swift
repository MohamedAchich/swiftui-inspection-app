import Foundation
import Observation

/// View model shared by the SwiftUI screens.
@MainActor
@Observable
public final class InspectionStore {
    public private(set) var inspections: [Inspection] = []
    public private(set) var isLoading = false
    public private(set) var errorMessage: String?
    public private(set) var pendingSync = 0

    private let api: InspectionAPI
    private let queue: SyncQueue

    public init(api: InspectionAPI, queue: SyncQueue) {
        self.api = api
        self.queue = queue
    }

    public func load() async {
        isLoading = true
        defer { isLoading = false }
        do {
            inspections = try await api.fetchInspections().sorted { $0.site < $1.site }
            errorMessage = nil
        } catch {
            errorMessage = "Could not load inspections. Showing saved data."
        }
    }

    public func answer(_ itemID: UUID, in inspectionID: UUID, with status: AnswerStatus) async {
        guard let i = inspections.firstIndex(where: { $0.id == inspectionID }),
              let j = inspections[i].items.firstIndex(where: { $0.id == itemID }) else { return }
        inspections[i].items[j].status = status
        inspections[i].updatedAt = Date()
        await queue.enqueue(inspections[i])
        pendingSync = await queue.count
    }

    public func sync() async {
        await queue.flush()
        pendingSync = await queue.count
    }
}

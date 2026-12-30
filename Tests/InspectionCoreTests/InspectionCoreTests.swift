import XCTest
@testable import InspectionCore
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif

final class MockTransport: HTTPTransport, @unchecked Sendable {
    var responses: [(Data, Int)]
    private(set) var requests: [URLRequest] = []
    init(_ responses: [(Data, Int)]) { self.responses = responses }
    func send(_ request: URLRequest) async throws -> (Data, Int) {
        requests.append(request)
        return responses.isEmpty ? (Data(), 200) : responses.removeFirst()
    }
}

final class InspectionCoreTests: XCTestCase {
    let base = URL(string: "https://api.example.test")!

    func testScoreIgnoresNotApplicableAndProgressCountsAnswers() {
        let inspection = Inspection(site: "Tower 12", items: [
            ChecklistItem(title: "Antenna", status: .pass),
            ChecklistItem(title: "Cabinet", status: .fail),
            ChecklistItem(title: "Generator", status: .notApplicable),
            ChecklistItem(title: "Fence"),
        ])
        XCTAssertEqual(inspection.score, 50)
        XCTAssertEqual(inspection.progress, 0.75, accuracy: 0.001)
        XCTAssertFalse(inspection.isComplete)
    }

    func testFetchDecodesInspectionsAndRejectsBadStatus() async throws {
        let json = #"[{"id":"7C7F5F7A-3C2B-4C47-9B8F-1E2D3C4B5A69","site":"Depot","items":[],"updatedAt":"2026-12-30T10:00:00Z"}]"#
        let ok = InspectionAPI(baseURL: base, transport: MockTransport([(Data(json.utf8), 200)]))
        let list = try await ok.fetchInspections()
        XCTAssertEqual(list.map(\.site), ["Depot"])

        let failing = InspectionAPI(baseURL: base, transport: MockTransport([(Data(), 500)]))
        do { _ = try await failing.fetchInspections(); XCTFail("expected an error") }
        catch { XCTAssertEqual(error as? APIError, .badStatus(500)) }
    }

    func testSyncQueueKeepsLatestVersionAndRetriesFailures() async {
        let transport = MockTransport([(Data(), 503), (Data(), 200)])
        let queue = SyncQueue(api: InspectionAPI(baseURL: base, transport: transport))
        var inspection = Inspection(site: "Depot", items: [])
        await queue.enqueue(inspection)
        inspection.site = "Depot B"
        await queue.enqueue(inspection)
        let queued = await queue.count
        XCTAssertEqual(queued, 1)

        let firstTry = await queue.flush()
        XCTAssertEqual(firstTry, 0)
        let stillQueued = await queue.count
        XCTAssertEqual(stillQueued, 1)

        let secondTry = await queue.flush()
        XCTAssertEqual(secondTry, 1)
        let remaining = await queue.count
        XCTAssertEqual(remaining, 0)
        XCTAssertEqual(transport.requests.last?.httpMethod, "PUT")
    }

    func testSyncQueueSurvivesRestart() async {
        let file = FileManager.default.temporaryDirectory.appendingPathComponent("queue-\(UUID()).json")
        let api = InspectionAPI(baseURL: base, transport: MockTransport([(Data(), 500)]))
        await SyncQueue(api: api, fileURL: file).enqueue(Inspection(site: "Depot", items: []))
        let reloaded = SyncQueue(api: api, fileURL: file)
        let count = await reloaded.count
        XCTAssertEqual(count, 1)
    }

    @MainActor
    func testStoreQueuesAnswersAndSyncs() async {
        let item = ChecklistItem(title: "Antenna")
        let inspection = Inspection(site: "Tower", items: [item])
        let data = try! InspectionAPI.encoder.encode([inspection])
        let api = InspectionAPI(baseURL: base, transport: MockTransport([(data, 200), (Data(), 200)]))
        let store = InspectionStore(api: api, queue: SyncQueue(api: api))
        await store.load()
        await store.answer(item.id, in: inspection.id, with: .pass)
        XCTAssertEqual(store.inspections.first?.score, 100)
        XCTAssertEqual(store.pendingSync, 1)
        await store.sync()
        XCTAssertEqual(store.pendingSync, 0)
    }
}

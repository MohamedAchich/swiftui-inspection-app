#if canImport(SwiftUI)
import SwiftUI
import InspectionCore

public struct InspectionListView: View {
    @State private var store: InspectionStore

    public init(store: InspectionStore) { _store = State(initialValue: store) }

    public var body: some View {
        NavigationStack {
            List(store.inspections) { inspection in
                NavigationLink(value: inspection.id) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(inspection.site).font(.headline)
                        ProgressView(value: inspection.progress)
                        Text("Score \(inspection.score)%").font(.caption).foregroundStyle(.secondary)
                    }
                }
            }
            .navigationTitle("Inspections")
            .navigationDestination(for: UUID.self) { id in
                ChecklistView(store: store, inspectionID: id)
            }
            .toolbar {
                if store.pendingSync > 0 {
                    Button("Sync \(store.pendingSync)") { Task { await store.sync() } }
                }
            }
            .overlay { if store.isLoading { ProgressView() } }
            .refreshable { await store.load() }
            .task { await store.load() }
        }
    }
}

struct ChecklistView: View {
    let store: InspectionStore
    let inspectionID: UUID

    var body: some View {
        if let inspection = store.inspections.first(where: { $0.id == inspectionID }) {
            List(inspection.items) { item in
                HStack {
                    Text(item.title)
                    Spacer()
                    Picker(item.title, selection: Binding(
                        get: { item.status },
                        set: { new in if let new { Task { await store.answer(item.id, in: inspectionID, with: new) } } })) {
                        Text("–").tag(AnswerStatus?.none)
                        Text("Pass").tag(AnswerStatus?.some(.pass))
                        Text("Fail").tag(AnswerStatus?.some(.fail))
                        Text("N/A").tag(AnswerStatus?.some(.notApplicable))
                    }
                    .labelsHidden()
                }
            }
            .navigationTitle(inspection.site)
        }
    }
}
#endif

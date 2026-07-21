import Combine
import Foundation

@MainActor
final class AnalysisSessionManager: ObservableObject {
    @Published private(set) var selectedRecords: [SupplementRecord] = []

    private let logger: BoundaryLogger

    init(logger: BoundaryLogger) {
        self.logger = logger
    }

    var isReadyForAnalysis: Bool {
        selectedRecords.count >= 2
    }

    func add(record: SupplementRecord) {
        guard !selectedRecords.contains(record) else {
            return
        }
        selectedRecords.append(record)
        logger.log(component: "AnalysisSessionManager", event: "add_record", metadata: [
            "recordID": record.id,
            "source": record.provenance.source.rawValue,
            "selectionCount": String(selectedRecords.count)
        ])
    }

    func remove(record: SupplementRecord) {
        selectedRecords.removeAll(where: { $0.id == record.id })
        logger.log(component: "AnalysisSessionManager", event: "remove_record", metadata: [
            "recordID": record.id,
            "selectionCount": String(selectedRecords.count)
        ])
    }

    func clear() {
        selectedRecords.removeAll()
        logger.log(component: "AnalysisSessionManager", event: "clear_selection")
    }

    func makeRequest() -> AnalysisRequest? {
        guard isReadyForAnalysis else {
            logger.log(component: "AnalysisSessionManager", event: "make_request_blocked", metadata: [
                "selectionCount": String(selectedRecords.count)
            ])
            return nil
        }

        let request = AnalysisRequest(sessionID: UUID(), selectedRecords: selectedRecords, createdAt: Date())
        logger.log(component: "AnalysisSessionManager", event: "make_request_complete", metadata: [
            "selectionCount": String(selectedRecords.count),
            "sessionID": request.sessionID.uuidString
        ])
        return request
    }
}

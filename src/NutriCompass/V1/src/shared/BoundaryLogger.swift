import Foundation
import OSLog

struct BoundaryLogger {
    private let logger = Logger(subsystem: "NutriCompass", category: "Boundary")
    private let encoder = JSONEncoder()

    init() {
        encoder.outputFormatting = [.sortedKeys]
    }

    func log(component: String, event: String, metadata: [String: String] = [:]) {
        let payload = LogEnvelope(component: component, event: event, metadata: metadata, timestamp: Date())
        if let data = try? encoder.encode(payload), let text = String(data: data, encoding: .utf8) {
            logger.info("\(text, privacy: .public)")
        } else {
            logger.info("{\"component\":\"\(component, privacy: .public)\",\"event\":\"\(event, privacy: .public)\"}")
        }
    }
}

private struct LogEnvelope: Encodable {
    let component: String
    let event: String
    let metadata: [String: String]
    let timestamp: Date
}

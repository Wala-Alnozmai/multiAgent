import Foundation

enum RecordSource: String, Codable, CaseIterable, Hashable {
    case personalLibrary
    case referenceDatabase

    var label: String {
        switch self {
        case .personalLibrary:
            return "Personal Library"
        case .referenceDatabase:
            return "Reference Database"
        }
    }
}

struct Provenance: Codable, Hashable {
    let source: RecordSource
    let sourceRecordID: String
    let importedAt: Date
    let annotations: [String]
}

struct IngredientFact: Identifiable, Codable, Hashable {
    let id: String
    let name: String
    let amount: String?
    let role: String?

    init(id: String = UUID().uuidString, name: String, amount: String? = nil, role: String? = nil) {
        self.id = id
        self.name = name
        self.amount = amount
        self.role = role
    }
}

struct ScanMetadata: Codable, Hashable {
    let capturedAt: Date
    let assetDebugName: String
    let retainedImageFilename: String?
}

struct SupplementRecord: Identifiable, Codable, Hashable {
    let id: String
    let canonicalName: String
    let productName: String
    let brandName: String?
    let summary: String
    let ingredients: [IngredientFact]
    let activeCompounds: [IngredientFact]
    let dosageFacts: [IngredientFact]
    let formulationDetails: [String]
    let ocrText: String?
    let provenance: Provenance
    let scanMetadata: ScanMetadata?

    var displayName: String {
        if let brandName, !brandName.isEmpty {
            return "\(brandName) \(productName)"
        }
        return productName
    }

    var searchableText: String {
        ([canonicalName, productName, brandName ?? "", summary] +
         ingredients.map(\.name) +
         activeCompounds.map(\.name) +
         dosageFacts.compactMap(\.amount) +
         formulationDetails).joined(separator: " ").lowercased()
    }
}

struct CapturedLabelPayload: Identifiable, Hashable {
    let id: UUID
    let imageData: Data?
    let capturedAt: Date
    let assetDebugName: String
    let seededText: String?
}

struct StructuredExtractionResult: Hashable {
    let ocrText: String
    let proposedName: String
    let ingredients: [IngredientFact]
    let activeCompounds: [IngredientFact]
    let dosageFacts: [IngredientFact]
    let formulationDetails: [String]
    let uncertaintyMarkers: [String]
    let processingStatus: String
}

struct UnifiedSearchResponse: Hashable {
    let query: String
    let personalLibrary: [SupplementRecord]
    let referenceDatabase: [SupplementRecord]
    let generatedAt: Date

    var totalCount: Int {
        personalLibrary.count + referenceDatabase.count
    }
}

struct ScanReviewDraft: Identifiable, Hashable {
    let id: String
    let payload: CapturedLabelPayload
    let extraction: StructuredExtractionResult
    let candidateMatches: UnifiedSearchResponse
}

struct AnalysisRequest: Hashable {
    let sessionID: UUID
    let selectedRecords: [SupplementRecord]
    let createdAt: Date
}

enum EvidenceLevel: String, Codable, CaseIterable, Hashable {
    case high
    case moderate
    case limited
    case inconclusive

    var label: String {
        rawValue.capitalized
    }
}

struct EvidenceRecord: Identifiable, Codable, Hashable {
    let id: String
    let relatedCanonicalNames: [String]
    let title: String
    let summary: String
    let observedEffect: String
    let evidenceLevel: EvidenceLevel
    let conflictingFindings: [String]
    let uncertaintyNotes: [String]
    let provenanceCitations: [String]
}

struct InteractionFinding: Identifiable, Hashable {
    let id: String
    let relatedRecords: [SupplementRecord]
    let observedEffect: String
    let summary: String
    let evidenceLevel: EvidenceLevel
    let conflictingFindings: [String]
    let uncertaintyNotes: [String]
    let provenanceCitations: [String]
}

struct InteractionAnalysisResult: Hashable {
    let request: AnalysisRequest
    let findings: [InteractionFinding]
    let globalUncertaintyNotes: [String]
    let generatedAt: Date
}

struct AnalysisPresentation: Hashable {
    let title: String
    let disclaimer: String
    let selectedRecords: [SupplementRecord]
    let findings: [InteractionFinding]
    let globalUncertaintyNotes: [String]
    let provenanceFooter: String
}

struct ReferenceSeedRecord: Codable {
    let id: String
    let canonicalName: String
    let productName: String
    let brandName: String?
    let summary: String
    let ingredients: [IngredientFact]
    let activeCompounds: [IngredientFact]
    let dosageFacts: [IngredientFact]
    let formulationDetails: [String]
}

extension SupplementRecord {
    func matches(query: String) -> Bool {
        let normalizedQuery = query.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !normalizedQuery.isEmpty else {
            return true
        }

        return searchableText.contains(normalizedQuery)
    }
}

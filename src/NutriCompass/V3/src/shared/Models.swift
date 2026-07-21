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

enum PublicDataset: String, Codable, CaseIterable, Hashable {
    case dsld
    case pubMedAbstracts
    case mesh2026
    case faers

    var label: String {
        switch self {
        case .dsld:
            return "DSLD"
        case .pubMedAbstracts:
            return "PubMed-Derived Abstracts"
        case .mesh2026:
            return "MeSH 2026"
        case .faers:
            return "FAERS"
        }
    }
}

struct DatasetManifest: Identifiable, Codable, Hashable {
    let id: String
    let dataset: PublicDataset
    let datasetVersion: String
    let expectedRecordCount: Int
    let bootstrapRecordCount: Int
    let localIndexFilename: String
    let schemaVersion: String
    let bootstrapMode: String
    let bundledAt: Date
    let notes: [String]
}

struct LocalIndexHandle: Identifiable, Hashable {
    let id: String
    let dataset: PublicDataset
    let manifest: DatasetManifest
    let localIndexPath: String
    let isAvailableLocally: Bool
}

struct IngredientOntologyRecord: Identifiable, Codable, Hashable {
    let id: String
    let canonicalName: String
    let synonyms: [String]
    let constituentCompounds: [String]
    let dsldIngredientIDs: [String]
}

struct IngredientCandidateRecord: Identifiable, Codable, Hashable {
    let id: String
    let rawText: String
    let normalizedSearchText: String
    let sourceLabel: String
    let sourceOffsets: [String]
    let confidence: Double
}

struct NormalizedIngredientRecord: Identifiable, Codable, Hashable {
    let id: String
    let canonicalIngredientID: String
    let canonicalName: String
    let matchedDSLDIngredientIDs: [String]
    let matchedOntologySynonyms: [String]
    let constituentCompounds: [String]
    let sourceCandidates: [IngredientCandidateRecord]
}

struct TerminologyGroundingRecord: Identifiable, Codable, Hashable {
    let id: String
    let normalizedIngredientID: String
    let descriptorID: String
    let descriptorName: String
    let entryTerms: [String]
    let retrievalTerms: [String]
    let linkedPubMedIDs: [String]
}

struct DescriptorMatchRecord: Identifiable, Codable, Hashable {
    let id: String
    let descriptorID: String
    let descriptorName: String
    let entryTerms: [String]
    let linkedPubMedIDs: [String]
}

struct AbstractMatchRecord: Identifiable, Codable, Hashable {
    let id: String
    let pubMedID: String
    let title: String
    let abstractText: String
    let meshDescriptorIDs: [String]
    let relatedIngredientIDs: [String]
    let observedEffects: [String]
    let evidenceLevel: EvidenceLevel
}

struct AdverseEventMatchRecord: Identifiable, Codable, Hashable {
    let id: String
    let ingredientID: String
    let reactionTerm: String
    let reportCount: Int
    let reportingWindow: String
}

struct AssociationLinkRecord: Identifiable, Codable, Hashable {
    let id: String
    let canonicalIngredientID: String
    let supplementCanonicalNames: [String]
    let constituentCompounds: [String]
    let descriptorIDs: [String]
    let relatedPubMedIDs: [String]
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

struct LiteratureEvidenceRecord: Identifiable, Codable, Hashable {
    let id: String
    let title: String
    let summary: String
    let observedEffect: String
    let evidenceLevel: EvidenceLevel
    let linkedCanonicalNames: [String]
    let matchedPubMedIDs: [String]
    let provenanceCitations: [String]
    let uncertaintyNotes: [String]
}

struct AdverseEventEvidenceRecord: Identifiable, Codable, Hashable {
    let id: String
    let linkedCanonicalNames: [String]
    let reactionTerm: String
    let aggregateCount: Int
    let summary: String
    let provenanceCitations: [String]
    let uncertaintyNotes: [String]
}

struct RetrievalBundle: Hashable {
    let cacheKey: String
    let normalizedIngredients: [NormalizedIngredientRecord]
    let terminologyGrounding: [TerminologyGroundingRecord]
    let associationLinks: [AssociationLinkRecord]
    let literatureEvidence: [LiteratureEvidenceRecord]
    let adverseEventEvidence: [AdverseEventEvidenceRecord]
    let datasetManifests: [DatasetManifest]
    let cacheStatus: String
}

struct ComposedFinding: Identifiable, Hashable {
    let id: String
    let title: String
    let relatedCanonicalNames: [String]
    let observedEffect: String
    let summary: String
    let evidenceLevel: EvidenceLevel
    let conflictingFindings: [String]
    let uncertaintyNotes: [String]
    let provenanceCitations: [String]
}

struct ComposedAnalysisRecord: Hashable {
    let request: AnalysisRequest
    let findings: [ComposedFinding]
    let globalGaps: [String]
    let datasetManifestSummary: [DatasetManifest]
    let stageNotes: [String]
    let generatedAt: Date
}

struct PolicyReviewedAnalysisPresentation: Hashable {
    let title: String
    let disclaimer: String
    let selectedRecords: [SupplementRecord]
    let findings: [InteractionFinding]
    let globalUncertaintyNotes: [String]
    let provenanceFooter: String
    let datasetManifestSummary: [DatasetManifest]
    let stageNotes: [String]
    let policyNotes: [String]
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
    let title: String
}

struct InteractionAnalysisResult: Hashable {
    let request: AnalysisRequest
    let findings: [InteractionFinding]
    let globalUncertaintyNotes: [String]
    let normalizedIngredients: [NormalizedIngredientRecord]
    let terminologyGrounding: [TerminologyGroundingRecord]
    let retrievalBundle: RetrievalBundle
    let composedAnalysis: ComposedAnalysisRecord
    let reviewedPresentation: PolicyReviewedAnalysisPresentation
    let generatedAt: Date
}

struct AnalysisPresentation: Hashable {
    let title: String
    let disclaimer: String
    let selectedRecords: [SupplementRecord]
    let findings: [InteractionFinding]
    let globalUncertaintyNotes: [String]
    let provenanceFooter: String
    let datasetManifestSummary: [DatasetManifest]
    let stageNotes: [String]
    let policyNotes: [String]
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
    let dsldIngredientIDs: [String]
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

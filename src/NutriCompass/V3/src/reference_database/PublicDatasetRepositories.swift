import Foundation

struct DSLDCanonicalIngredientRecord: Identifiable, Hashable {
    let id: String
    let canonicalName: String
    let synonyms: [String]
    let constituentCompounds: [String]
}

struct DSLDIndexRepository {
    private let records: [DSLDCanonicalIngredientRecord]
    private let registry: SQLiteIndexRegistry
    private let logger: BoundaryLogger

    init(dataStore: LocalReferenceDataStore, registry: SQLiteIndexRegistry, logger: BoundaryLogger) {
        self.registry = registry
        self.logger = logger
        self.records = dataStore.loadIngredientOntologyRecords().flatMap { record in
            record.dsldIngredientIDs.map { ingredientID in
                DSLDCanonicalIngredientRecord(
                    id: ingredientID,
                    canonicalName: record.canonicalName,
                    synonyms: record.synonyms,
                    constituentCompounds: record.constituentCompounds
                )
            }
        }
    }

    func lookupCandidates(for term: String) -> [DSLDCanonicalIngredientRecord] {
        _ = registry.handle(for: .dsld)
        let normalized = term.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let matches = records.filter {
            $0.canonicalName.contains(normalized) || $0.synonyms.contains(where: { $0.lowercased().contains(normalized) })
        }
        logger.log(component: "DSLDIndexRepository", event: "lookup_candidates", metadata: [
            "term": normalized,
            "count": String(matches.count)
        ])
        return matches
    }

    func canonicalIngredientRecords() -> [DSLDCanonicalIngredientRecord] {
        records
    }
}

struct MeSHOntologyRepository {
    private let records: [DescriptorMatchRecord]
    private let registry: SQLiteIndexRegistry
    private let logger: BoundaryLogger

    init(dataStore: LocalReferenceDataStore, registry: SQLiteIndexRegistry, logger: BoundaryLogger) {
        self.records = dataStore.loadDescriptorRecords()
        self.registry = registry
        self.logger = logger
    }

    func descriptors(for normalizedIngredient: NormalizedIngredientRecord) -> [DescriptorMatchRecord] {
        _ = registry.handle(for: .mesh2026)
        let canonical = normalizedIngredient.canonicalName.lowercased()
        let matches = records.filter {
            $0.descriptorName.lowercased().contains(canonical) ||
            $0.entryTerms.contains(where: { canonical.contains($0.lowercased()) || $0.lowercased().contains(canonical) })
        }
        logger.log(component: "MeSHOntologyRepository", event: "descriptor_lookup", metadata: [
            "ingredientID": normalizedIngredient.id,
            "count": String(matches.count)
        ])
        return matches
    }
}

struct PubMedAbstractIndexRepository {
    private let records: [AbstractMatchRecord]
    private let registry: SQLiteIndexRegistry
    private let logger: BoundaryLogger

    init(dataStore: LocalReferenceDataStore, registry: SQLiteIndexRegistry, logger: BoundaryLogger) {
        self.records = dataStore.loadAbstractRecords()
        self.registry = registry
        self.logger = logger
    }

    func abstracts(pubMedIDs: [String], normalizedIngredientIDs: [String]) -> [AbstractMatchRecord] {
        _ = registry.handle(for: .pubMedAbstracts)
        let matchSet = Set(pubMedIDs)
        let ingredientSet = Set(normalizedIngredientIDs)
        let matches = records.filter {
            !Set($0.relatedIngredientIDs).isDisjoint(with: ingredientSet) || matchSet.contains($0.pubMedID)
        }
        logger.log(component: "PubMedAbstractIndexRepository", event: "abstract_lookup", metadata: [
            "pubMedCount": String(pubMedIDs.count),
            "resultCount": String(matches.count)
        ])
        return matches
    }
}

struct FAERSIndexRepository {
    private let records: [AdverseEventMatchRecord]
    private let registry: SQLiteIndexRegistry
    private let logger: BoundaryLogger

    init(dataStore: LocalReferenceDataStore, registry: SQLiteIndexRegistry, logger: BoundaryLogger) {
        self.records = dataStore.loadAdverseEventRecords()
        self.registry = registry
        self.logger = logger
    }

    func adverseEvents(ingredientIDs: [String]) -> [AdverseEventMatchRecord] {
        _ = registry.handle(for: .faers)
        let identifiers = Set(ingredientIDs)
        let matches = records.filter { identifiers.contains($0.ingredientID) }
        logger.log(component: "FAERSIndexRepository", event: "adverse_event_lookup", metadata: [
            "ingredientCount": String(ingredientIDs.count),
            "resultCount": String(matches.count)
        ])
        return matches
    }
}

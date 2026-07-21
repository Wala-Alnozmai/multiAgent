import Foundation

struct IngredientNormalizationStage {
    private let dsldRepository: DSLDIndexRepository
    private let ontologyRecords: [IngredientOntologyRecord]
    private let logger: BoundaryLogger

    init(dsldRepository: DSLDIndexRepository, dataStore: LocalReferenceDataStore, logger: BoundaryLogger) {
        self.dsldRepository = dsldRepository
        self.ontologyRecords = dataStore.loadIngredientOntologyRecords()
        self.logger = logger
    }

    func normalize(records: [SupplementRecord]) -> [NormalizedIngredientRecord] {
        let candidates = records.flatMap { record in
            record.ingredients.map {
                IngredientCandidateRecord(
                    id: UUID().uuidString,
                    rawText: $0.name,
                    normalizedSearchText: $0.name.lowercased(),
                    sourceLabel: record.displayName,
                    sourceOffsets: [record.id],
                    confidence: 0.9
                )
            }
        }

        let normalized = candidates.compactMap { candidate -> NormalizedIngredientRecord? in
            let dsldMatches = dsldRepository.lookupCandidates(for: candidate.normalizedSearchText)
            let matchedDSLDIngredientIDs = dsldMatches.map { match in
                match.id
            }
            let ontologyMatch = ontologyRecords.first {
                $0.canonicalName == candidate.normalizedSearchText ||
                $0.synonyms.contains(where: { $0.lowercased() == candidate.normalizedSearchText || candidate.normalizedSearchText.contains($0.lowercased()) }) ||
                candidate.normalizedSearchText.contains($0.canonicalName)
            }
            guard let ontologyMatch else {
                return nil
            }

            return NormalizedIngredientRecord(
                id: ontologyMatch.id,
                canonicalIngredientID: ontologyMatch.id,
                canonicalName: ontologyMatch.canonicalName,
                matchedDSLDIngredientIDs: matchedDSLDIngredientIDs.isEmpty ? ontologyMatch.dsldIngredientIDs : matchedDSLDIngredientIDs,
                matchedOntologySynonyms: ontologyMatch.synonyms,
                constituentCompounds: ontologyMatch.constituentCompounds,
                sourceCandidates: [candidate]
            )
        }

        let groupedByCanonicalIngredientID: [String: [NormalizedIngredientRecord]] = Dictionary(grouping: normalized) { record in
            record.canonicalIngredientID
        }
        let deduplicated: [NormalizedIngredientRecord] = groupedByCanonicalIngredientID.compactMap { entry -> NormalizedIngredientRecord? in
            let group = entry.value
            guard let first = group.first else {
                return nil
            }
            return NormalizedIngredientRecord(
                id: first.id,
                canonicalIngredientID: first.canonicalIngredientID,
                canonicalName: first.canonicalName,
                matchedDSLDIngredientIDs: Array(Set(group.flatMap { record in
                    record.matchedDSLDIngredientIDs
                })).sorted(),
                matchedOntologySynonyms: Array(Set(group.flatMap { record in
                    record.matchedOntologySynonyms
                })).sorted(),
                constituentCompounds: Array(Set(group.flatMap { record in
                    record.constituentCompounds
                })).sorted(),
                sourceCandidates: group.flatMap { record in
                    record.sourceCandidates
                }
            )
        }.sorted { lhs, rhs in
            lhs.canonicalName < rhs.canonicalName
        }

        logger.log(component: "IngredientNormalizationStage", event: "normalize_complete", metadata: [
            "candidateCount": String(candidates.count),
            "normalizedCount": String(deduplicated.count)
        ])
        return deduplicated
    }
}

struct TerminologyGroundingStage {
    private let meshRepository: MeSHOntologyRepository
    private let logger: BoundaryLogger

    init(meshRepository: MeSHOntologyRepository, logger: BoundaryLogger) {
        self.meshRepository = meshRepository
        self.logger = logger
    }

    func ground(normalizedIngredients: [NormalizedIngredientRecord]) -> [TerminologyGroundingRecord] {
        let records = normalizedIngredients.flatMap { ingredient in
            meshRepository.descriptors(for: ingredient).map { descriptor in
                TerminologyGroundingRecord(
                    id: "\(ingredient.id)-\(descriptor.descriptorID)",
                    normalizedIngredientID: ingredient.id,
                    descriptorID: descriptor.descriptorID,
                    descriptorName: descriptor.descriptorName,
                    entryTerms: descriptor.entryTerms,
                    retrievalTerms: ([ingredient.canonicalName] + ingredient.matchedOntologySynonyms + descriptor.entryTerms).map { $0.lowercased() },
                    linkedPubMedIDs: descriptor.linkedPubMedIDs
                )
            }
        }
        logger.log(component: "TerminologyGroundingStage", event: "ground_complete", metadata: [
            "normalizedCount": String(normalizedIngredients.count),
            "groundingCount": String(records.count)
        ])
        return records
    }
}

struct SupplementAssociationResolver {
    private let logger: BoundaryLogger

    init(logger: BoundaryLogger) {
        self.logger = logger
    }

    func resolve(request: AnalysisRequest, normalizedIngredients: [NormalizedIngredientRecord], grounding: [TerminologyGroundingRecord]) -> [AssociationLinkRecord] {
        let descriptorMap = Dictionary(grouping: grounding, by: \.normalizedIngredientID)
        let records = normalizedIngredients.map { ingredient in
            let descriptors = descriptorMap[ingredient.id] ?? []
            return AssociationLinkRecord(
                id: ingredient.id,
                canonicalIngredientID: ingredient.id,
                supplementCanonicalNames: request.selectedRecords.filter { record in
                    record.ingredients.contains(where: { ingredientFact in
                        ingredientFact.name.lowercased().contains(ingredient.canonicalName) ||
                        ingredient.matchedOntologySynonyms.contains(where: { synonym in
                            synonym.lowercased() == ingredientFact.name.lowercased()
                        })
                    }) ||
                    record.canonicalName.contains(ingredient.canonicalName)
                }.map { record in
                    record.canonicalName
                },
                constituentCompounds: ingredient.constituentCompounds,
                descriptorIDs: descriptors.map { descriptor in
                    descriptor.descriptorID
                },
                relatedPubMedIDs: Array(Set(descriptors.flatMap { descriptor in
                    descriptor.linkedPubMedIDs
                })).sorted()
            )
        }
        logger.log(component: "SupplementAssociationResolver", event: "resolve_complete", metadata: [
            "associationCount": String(records.count)
        ])
        return records
    }
}

struct LiteratureLinkageService {
    private let pubMedRepository: PubMedAbstractIndexRepository
    private let provenanceService: SourceProvenanceService
    private let logger: BoundaryLogger

    init(pubMedRepository: PubMedAbstractIndexRepository, provenanceService: SourceProvenanceService, logger: BoundaryLogger) {
        self.pubMedRepository = pubMedRepository
        self.provenanceService = provenanceService
        self.logger = logger
    }

    func retrieve(associations: [AssociationLinkRecord], grounding: [TerminologyGroundingRecord]) -> [LiteratureEvidenceRecord] {
        let groundingPubMedIDs = grounding.flatMap { record in
            record.linkedPubMedIDs
        }
        let associationPubMedIDs = associations.flatMap { association in
            association.relatedPubMedIDs
        }
        let pubMedIDs = Array(Set(groundingPubMedIDs + associationPubMedIDs)).sorted()
        let normalizedIngredientIDs = associations.map { association in
            association.canonicalIngredientID
        }
        let abstracts = pubMedRepository.abstracts(pubMedIDs: pubMedIDs, normalizedIngredientIDs: normalizedIngredientIDs)
        let evidence = abstracts.map { abstract in
            let relatedNames = associations.filter { association in
                abstract.relatedIngredientIDs.contains(association.canonicalIngredientID)
            }.flatMap { association in
                association.supplementCanonicalNames
            }
            let citation = provenanceService.makeDatasetCitation(dataset: .pubMedAbstracts, recordID: abstract.pubMedID)
            return LiteratureEvidenceRecord(
                id: abstract.id,
                title: abstract.title,
                summary: abstract.abstractText,
                observedEffect: abstract.observedEffects.first ?? "Observed effect not specified in the local abstract preview.",
                evidenceLevel: abstract.evidenceLevel,
                linkedCanonicalNames: Array(Set(relatedNames)).sorted(),
                matchedPubMedIDs: [abstract.pubMedID],
                provenanceCitations: [citation],
                uncertaintyNotes: ["Abstract parsing is limited to the local indexed preview and may omit full-text context."]
            )
        }
        logger.log(component: "LiteratureLinkageService", event: "retrieve_complete", metadata: [
            "abstractCount": String(abstracts.count),
            "evidenceCount": String(evidence.count)
        ])
        return evidence
    }
}

struct AdverseEventAggregationService {
    private let faersRepository: FAERSIndexRepository
    private let provenanceService: SourceProvenanceService
    private let logger: BoundaryLogger

    init(faersRepository: FAERSIndexRepository, provenanceService: SourceProvenanceService, logger: BoundaryLogger) {
        self.faersRepository = faersRepository
        self.provenanceService = provenanceService
        self.logger = logger
    }

    func aggregate(associations: [AssociationLinkRecord]) -> [AdverseEventEvidenceRecord] {
        let ingredientIDs = associations.map { association in
            association.canonicalIngredientID
        }
        let matches = faersRepository.adverseEvents(ingredientIDs: ingredientIDs)
        let evidence: [AdverseEventEvidenceRecord] = matches.compactMap { match -> AdverseEventEvidenceRecord? in
            guard let association = associations.first(where: { $0.canonicalIngredientID == match.ingredientID }) else {
                return nil
            }
            return AdverseEventEvidenceRecord(
                id: match.id,
                linkedCanonicalNames: association.supplementCanonicalNames,
                reactionTerm: match.reactionTerm,
                aggregateCount: match.reportCount,
                summary: "The local FAERS preview index contains \(match.reportCount) reports tagged with \(match.reactionTerm) for the matched ingredient identifier.",
                provenanceCitations: [provenanceService.makeDatasetCitation(dataset: .faers, recordID: match.id)],
                uncertaintyNotes: ["FAERS report counts reflect local aggregation only and do not establish causality."]
            )
        }
        logger.log(component: "AdverseEventAggregationService", event: "aggregate_complete", metadata: [
            "matchCount": String(matches.count),
            "evidenceCount": String(evidence.count)
        ])
        return evidence
    }
}

struct EvidenceRetrievalCoordinator {
    private let evidenceCache: EvidenceCache
    private let associationResolver: SupplementAssociationResolver
    private let literatureService: LiteratureLinkageService
    private let adverseEventService: AdverseEventAggregationService
    private let datasetLayer: DatasetIngestionAndIndexingLayer
    private let logger: BoundaryLogger

    init(evidenceCache: EvidenceCache, associationResolver: SupplementAssociationResolver, literatureService: LiteratureLinkageService, adverseEventService: AdverseEventAggregationService, datasetLayer: DatasetIngestionAndIndexingLayer, logger: BoundaryLogger) {
        self.evidenceCache = evidenceCache
        self.associationResolver = associationResolver
        self.literatureService = literatureService
        self.adverseEventService = adverseEventService
        self.datasetLayer = datasetLayer
        self.logger = logger
    }

    func retrieve(request: AnalysisRequest, normalizedIngredients: [NormalizedIngredientRecord], grounding: [TerminologyGroundingRecord]) -> RetrievalBundle {
        let key = request.selectedRecords.map { record in
            record.canonicalName
        }.sorted().joined(separator: "|")
        if let cached = evidenceCache.cachedBundle(for: key) {
            logger.log(component: "EvidenceRetrievalCoordinator", event: "cache_hit", metadata: [
                "key": key
            ])
            return cached
        }

        let associations = associationResolver.resolve(request: request, normalizedIngredients: normalizedIngredients, grounding: grounding)
        let literature = literatureService.retrieve(associations: associations, grounding: grounding)
        let adverse = adverseEventService.aggregate(associations: associations)
        let bundle = RetrievalBundle(
            cacheKey: key,
            normalizedIngredients: normalizedIngredients,
            terminologyGrounding: grounding,
            associationLinks: associations,
            literatureEvidence: literature,
            adverseEventEvidence: adverse,
            datasetManifests: datasetLayer.registeredManifests(),
            cacheStatus: "miss"
        )
        evidenceCache.store(bundle: bundle, for: key)
        logger.log(component: "EvidenceRetrievalCoordinator", event: "retrieve_complete", metadata: [
            "key": key,
            "literatureCount": String(literature.count),
            "adverseCount": String(adverse.count)
        ])
        return bundle
    }
}

struct ScientificEvidenceIntegrationService {
    private let retrievalCoordinator: EvidenceRetrievalCoordinator

    init(retrievalCoordinator: EvidenceRetrievalCoordinator) {
        self.retrievalCoordinator = retrievalCoordinator
    }

    func retrieveEvidence(for request: AnalysisRequest, normalizedIngredients: [NormalizedIngredientRecord], grounding: [TerminologyGroundingRecord]) -> RetrievalBundle {
        retrievalCoordinator.retrieve(request: request, normalizedIngredients: normalizedIngredients, grounding: grounding)
    }
}

struct EvidenceCompositionService {
    private let logger: BoundaryLogger

    init(logger: BoundaryLogger) {
        self.logger = logger
    }

    func compose(request: AnalysisRequest, retrievalBundle: RetrievalBundle) -> ComposedAnalysisRecord {
        let selectedCanonicalNames = Set(request.selectedRecords.map(\.canonicalName))
        var findings: [ComposedFinding] = retrievalBundle.literatureEvidence.map { literature in
            let relatedAdverse = retrievalBundle.adverseEventEvidence.filter {
                !Set($0.linkedCanonicalNames).isDisjoint(with: Set(literature.linkedCanonicalNames))
            }
            return ComposedFinding(
                id: literature.id,
                title: literature.title,
                relatedCanonicalNames: literature.linkedCanonicalNames,
                observedEffect: literature.observedEffect,
                summary: literature.summary,
                evidenceLevel: literature.evidenceLevel,
                conflictingFindings: relatedAdverse.map { "Separate adverse-event aggregation surfaced \($0.reactionTerm) with \($0.aggregateCount) local reports." },
                uncertaintyNotes: literature.uncertaintyNotes + relatedAdverse.flatMap(\.uncertaintyNotes),
                provenanceCitations: literature.provenanceCitations + relatedAdverse.flatMap(\.provenanceCitations)
            )
        }

        let coveredCanonicalNames = Set(findings.flatMap(\.relatedCanonicalNames))
        let hasFullSelectionCoverage = !findings.isEmpty && selectedCanonicalNames.isSubset(of: coveredCanonicalNames)

        if !hasFullSelectionCoverage {
            findings = [ComposedFinding(
                id: UUID().uuidString,
                title: "No matched local evidence",
                relatedCanonicalNames: request.selectedRecords.map(\.canonicalName),
                observedEffect: "No direct indexed evidence record matched the full explicit selection set.",
                summary: "The local bootstrap indices did not contain a documented interaction record for this exact combination.",
                evidenceLevel: .inconclusive,
                conflictingFindings: [],
                uncertaintyNotes: ["This is a documented retrieval gap rather than a safety or efficacy conclusion."],
                provenanceCitations: retrievalBundle.datasetManifests.map { "\($0.dataset.label) local manifest \($0.datasetVersion)" }
            )]
        }

        var globalGaps = [
            "All processing remains local to the device using representative bootstrap manifests for DSLD, PubMed-derived abstracts, MeSH 2026, and FAERS.",
            "Findings are limited to the supplements explicitly selected in the current analysis session."
        ]

        if retrievalBundle.literatureEvidence.isEmpty && retrievalBundle.adverseEventEvidence.isEmpty {
            globalGaps.append("The app surfaces gaps instead of inferring unsupported conclusions.")
        }

        let stageNotes = [
            "Normalization resolved label ingredients into canonical ingredient identifiers before retrieval.",
            "Terminology grounding expanded local retrieval terms through the MeSH 2026 bootstrap ontology.",
            "Literature linkage and adverse-event aggregation remained separate before composition."
        ]

        let composed = ComposedAnalysisRecord(
            request: request,
            findings: findings,
            globalGaps: globalGaps,
            datasetManifestSummary: retrievalBundle.datasetManifests,
            stageNotes: stageNotes,
            generatedAt: Date()
        )
        logger.log(component: "EvidenceCompositionService", event: "compose_complete", metadata: [
            "findingCount": String(findings.count)
        ])
        return composed
    }
}

struct PolicyEnforcementService {
    private let logger: BoundaryLogger

    init(logger: BoundaryLogger) {
        self.logger = logger
    }

    func review(composed: ComposedAnalysisRecord) -> PolicyReviewedAnalysisPresentation {
        let sanitizedFindings = composed.findings.map { finding in
            InteractionFinding(
                id: finding.id,
                relatedRecords: composed.request.selectedRecords.filter { finding.relatedCanonicalNames.contains($0.canonicalName) },
                observedEffect: sanitize(text: finding.observedEffect),
                summary: sanitize(text: finding.summary),
                evidenceLevel: finding.evidenceLevel,
                conflictingFindings: finding.conflictingFindings.map { sanitize(text: $0) },
                uncertaintyNotes: finding.uncertaintyNotes.map { sanitize(text: $0) },
                provenanceCitations: finding.provenanceCitations,
                title: finding.title
            )
        }

        let presentation = PolicyReviewedAnalysisPresentation(
            title: "Layered Local Evidence Review",
            disclaimer: "Decision-support only. This screen organizes documented observations, uncertainty, conflicts, and provenance for the supplements you explicitly selected. It does not provide recommendations, safety verdicts, contraindication logic, dosing instructions, or treatment advice, and it does not provide recommendations, safety verdicts, dosing instructions, or treatment advice outside the documented local evidence.",
            selectedRecords: composed.request.selectedRecords,
            findings: sanitizedFindings,
            globalUncertaintyNotes: composed.globalGaps.map { sanitize(text: $0) },
            provenanceFooter: "Source labels are preserved across personal-library records, reference records, and public dataset citations.",
            datasetManifestSummary: composed.datasetManifestSummary,
            stageNotes: composed.stageNotes,
            policyNotes: ["Policy review removed prescriptive phrasing and preserves evidence-linked, non-recommendation language before presentation."]
        )
        logger.log(component: "PolicyEnforcementService", event: "policy_review_complete", metadata: [
            "findingCount": String(sanitizedFindings.count)
        ])
        return presentation
    }

    private func sanitize(text: String) -> String {
        text
            .replacingOccurrences(of: "unsafe", with: "not established by local records")
            .replacingOccurrences(of: "Safety", with: "Evidence context")
            .replacingOccurrences(of: "safety", with: "evidence context")
            .replacingOccurrences(of: "should", with: "may")
            .replacingOccurrences(of: "must", with: "is documented to")
            .replacingOccurrences(of: "safe", with: "supported by local records")
    }
}

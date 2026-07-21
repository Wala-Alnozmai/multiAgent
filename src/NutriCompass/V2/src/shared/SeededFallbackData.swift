import Foundation

enum SeededFallbackData {
    static let referenceRecords: [ReferenceSeedRecord] = [
        ReferenceSeedRecord(
            id: "ref-vitamin-d3-k2",
            canonicalName: "vitamin d3 k2",
            productName: "Vitamin D3 + K2",
            brandName: "NutriNorth",
            summary: "Combination supplement containing vitamin D3 with vitamin K2 MK-7.",
            ingredients: [
                IngredientFact(name: "Vitamin D3", amount: "125 mcg", role: "ingredient"),
                IngredientFact(name: "Vitamin K2 (MK-7)", amount: "120 mcg", role: "ingredient")
            ],
            activeCompounds: [
                IngredientFact(name: "Cholecalciferol", amount: "125 mcg", role: "active compound"),
                IngredientFact(name: "Menaquinone-7", amount: "120 mcg", role: "active compound")
            ],
            dosageFacts: [
                IngredientFact(name: "Serving Size", amount: "1 capsule", role: "label fact")
            ],
            formulationDetails: ["Capsule", "Daily supplement"],
            dsldIngredientIDs: ["dsld-vitamin-d3", "dsld-vitamin-k2-mk7"]
        ),
        ReferenceSeedRecord(
            id: "ref-magnesium-glycinate",
            canonicalName: "magnesium glycinate",
            productName: "Magnesium Glycinate",
            brandName: "Alta Health",
            summary: "Chelated magnesium supplement positioned for daily use.",
            ingredients: [
                IngredientFact(name: "Magnesium", amount: "200 mg", role: "ingredient"),
                IngredientFact(name: "Glycine", amount: "1 g", role: "ingredient")
            ],
            activeCompounds: [
                IngredientFact(name: "Magnesium bisglycinate chelate", amount: "200 mg", role: "active compound")
            ],
            dosageFacts: [
                IngredientFact(name: "Serving Size", amount: "2 capsules", role: "label fact")
            ],
            formulationDetails: ["Capsule", "Chelated mineral"],
            dsldIngredientIDs: ["dsld-magnesium", "dsld-glycine"]
        ),
        ReferenceSeedRecord(
            id: "ref-iron-c",
            canonicalName: "iron with vitamin c",
            productName: "Iron + Vitamin C",
            brandName: "Harbor Labs",
            summary: "Iron supplement paired with vitamin C for absorption-focused formulation.",
            ingredients: [
                IngredientFact(name: "Iron", amount: "18 mg", role: "ingredient"),
                IngredientFact(name: "Vitamin C", amount: "90 mg", role: "ingredient")
            ],
            activeCompounds: [
                IngredientFact(name: "Ferrous bisglycinate", amount: "18 mg", role: "active compound"),
                IngredientFact(name: "Ascorbic acid", amount: "90 mg", role: "active compound")
            ],
            dosageFacts: [
                IngredientFact(name: "Serving Size", amount: "1 tablet", role: "label fact")
            ],
            formulationDetails: ["Tablet"],
            dsldIngredientIDs: ["dsld-iron", "dsld-vitamin-c"]
        ),
        ReferenceSeedRecord(
            id: "ref-zinc-copper",
            canonicalName: "zinc with copper",
            productName: "Zinc Balance",
            brandName: "Plain Form",
            summary: "Zinc formula paired with copper to maintain mineral balance in the product design.",
            ingredients: [
                IngredientFact(name: "Zinc", amount: "15 mg", role: "ingredient"),
                IngredientFact(name: "Copper", amount: "1 mg", role: "ingredient")
            ],
            activeCompounds: [
                IngredientFact(name: "Zinc picolinate", amount: "15 mg", role: "active compound"),
                IngredientFact(name: "Copper gluconate", amount: "1 mg", role: "active compound")
            ],
            dosageFacts: [
                IngredientFact(name: "Serving Size", amount: "1 capsule", role: "label fact")
            ],
            formulationDetails: ["Capsule"],
            dsldIngredientIDs: ["dsld-zinc", "dsld-copper"]
        )
    ]

    static let datasetManifests: [DatasetManifest] = [
        DatasetManifest(
            id: "manifest-dsld-bootstrap",
            dataset: .dsld,
            datasetVersion: "2026.04-bootstrap",
            expectedRecordCount: 64_444,
            bootstrapRecordCount: 6,
            localIndexFilename: "dsld-bootstrap.sqlite",
            schemaVersion: "1",
            bootstrapMode: "bundled_preview_manifest",
            bundledAt: Date(timeIntervalSince1970: 1_713_484_800),
            notes: ["Representative local manifest for the canonical ingredient index.", "Runtime remains local-only and can be replaced by a full SQLite payload later."]
        ),
        DatasetManifest(
            id: "manifest-pubmed-bootstrap",
            dataset: .pubMedAbstracts,
            datasetVersion: "2026.04-bootstrap",
            expectedRecordCount: 23_562,
            bootstrapRecordCount: 3,
            localIndexFilename: "pubmed-abstracts-bootstrap.sqlite",
            schemaVersion: "1",
            bootstrapMode: "bundled_preview_manifest",
            bundledAt: Date(timeIntervalSince1970: 1_713_484_800),
            notes: ["Representative local manifest for literature linkage."]
        ),
        DatasetManifest(
            id: "manifest-mesh-bootstrap",
            dataset: .mesh2026,
            datasetVersion: "2026-bootstrap",
            expectedRecordCount: 355_016,
            bootstrapRecordCount: 5,
            localIndexFilename: "mesh-2026-bootstrap.sqlite",
            schemaVersion: "1",
            bootstrapMode: "bundled_preview_manifest",
            bundledAt: Date(timeIntervalSince1970: 1_713_484_800),
            notes: ["Representative local manifest for terminology grounding and synonym expansion."]
        ),
        DatasetManifest(
            id: "manifest-faers-bootstrap",
            dataset: .faers,
            datasetVersion: "2025-q4-bootstrap",
            expectedRecordCount: 470_000,
            bootstrapRecordCount: 5,
            localIndexFilename: "faers-bootstrap.sqlite",
            schemaVersion: "1",
            bootstrapMode: "bundled_preview_manifest",
            bundledAt: Date(timeIntervalSince1970: 1_713_484_800),
            notes: ["Representative local manifest for adverse-event aggregation."]
        )
    ]

    static let ingredientOntologyRecords: [IngredientOntologyRecord] = [
        IngredientOntologyRecord(
            id: "ont-vitamin-d3",
            canonicalName: "vitamin d3",
            synonyms: ["cholecalciferol", "vitamin d"],
            constituentCompounds: ["cholecalciferol"],
            dsldIngredientIDs: ["dsld-vitamin-d3"]
        ),
        IngredientOntologyRecord(
            id: "ont-vitamin-k2",
            canonicalName: "vitamin k2",
            synonyms: ["menaquinone-7", "mk-7", "vitamin k2 (mk-7)"],
            constituentCompounds: ["menaquinone-7"],
            dsldIngredientIDs: ["dsld-vitamin-k2-mk7"]
        ),
        IngredientOntologyRecord(
            id: "ont-magnesium",
            canonicalName: "magnesium",
            synonyms: ["magnesium glycinate", "magnesium bisglycinate chelate"],
            constituentCompounds: ["magnesium bisglycinate chelate"],
            dsldIngredientIDs: ["dsld-magnesium"]
        ),
        IngredientOntologyRecord(
            id: "ont-iron",
            canonicalName: "iron",
            synonyms: ["ferrous bisglycinate", "iron with vitamin c"],
            constituentCompounds: ["ferrous bisglycinate"],
            dsldIngredientIDs: ["dsld-iron"]
        ),
        IngredientOntologyRecord(
            id: "ont-zinc",
            canonicalName: "zinc",
            synonyms: ["zinc picolinate", "zinc with copper"],
            constituentCompounds: ["zinc picolinate"],
            dsldIngredientIDs: ["dsld-zinc"]
        )
    ]

    static let descriptorRecords: [DescriptorMatchRecord] = [
        DescriptorMatchRecord(
            id: "mesh-vitamin-d",
            descriptorID: "D014807",
            descriptorName: "Vitamin D",
            entryTerms: ["Cholecalciferol", "Vitamin D3"],
            linkedPubMedIDs: ["pmid-1001"]
        ),
        DescriptorMatchRecord(
            id: "mesh-magnesium",
            descriptorID: "D008274",
            descriptorName: "Magnesium",
            entryTerms: ["Magnesium Glycinate", "Magnesium Bisglycinate Chelate"],
            linkedPubMedIDs: ["pmid-1001", "pmid-1002"]
        ),
        DescriptorMatchRecord(
            id: "mesh-iron",
            descriptorID: "D007501",
            descriptorName: "Iron",
            entryTerms: ["Ferrous Bisglycinate"],
            linkedPubMedIDs: ["pmid-1002", "pmid-1003"]
        ),
        DescriptorMatchRecord(
            id: "mesh-zinc",
            descriptorID: "D015032",
            descriptorName: "Zinc",
            entryTerms: ["Zinc Picolinate"],
            linkedPubMedIDs: ["pmid-1003"]
        ),
        DescriptorMatchRecord(
            id: "mesh-vitamin-k",
            descriptorID: "D014810",
            descriptorName: "Vitamin K",
            entryTerms: ["Vitamin K2", "Menaquinone-7"],
            linkedPubMedIDs: ["pmid-1001"]
        )
    ]

    static let abstractRecords: [AbstractMatchRecord] = [
        AbstractMatchRecord(
            id: "abstract-1001",
            pubMedID: "pmid-1001",
            title: "Magnesium status and vitamin D metabolism",
            abstractText: "A locally indexed abstract describing magnesium as a cofactor in vitamin D metabolism with heterogeneous study designs.",
            meshDescriptorIDs: ["D008274", "D014807", "D014810"],
            relatedIngredientIDs: ["ont-magnesium", "ont-vitamin-d3", "ont-vitamin-k2"],
            observedEffects: ["Magnesium is described as a cofactor in vitamin D metabolism pathways."],
            evidenceLevel: .moderate
        ),
        AbstractMatchRecord(
            id: "abstract-1002",
            pubMedID: "pmid-1002",
            title: "Mineral co-administration absorption considerations",
            abstractText: "A locally indexed abstract reporting variable mineral absorption outcomes across co-administration protocols.",
            meshDescriptorIDs: ["D008274", "D007501"],
            relatedIngredientIDs: ["ont-magnesium", "ont-iron"],
            observedEffects: ["Potential competition in gastrointestinal absorption is described in some study settings."],
            evidenceLevel: .limited
        ),
        AbstractMatchRecord(
            id: "abstract-1003",
            pubMedID: "pmid-1003",
            title: "Iron and zinc competitive uptake",
            abstractText: "A locally indexed abstract noting overlapping intestinal transport considerations for iron and zinc.",
            meshDescriptorIDs: ["D007501", "D015032"],
            relatedIngredientIDs: ["ont-iron", "ont-zinc"],
            observedEffects: ["Competitive uptake may be relevant in some study settings involving iron and zinc."],
            evidenceLevel: .moderate
        )
    ]

    static let adverseEventRecords: [AdverseEventMatchRecord] = [
        AdverseEventMatchRecord(
            id: "faers-magnesium-gi",
            ingredientID: "ont-magnesium",
            reactionTerm: "gastrointestinal discomfort",
            reportCount: 18,
            reportingWindow: "bootstrap-year"
        ),
        AdverseEventMatchRecord(
            id: "faers-vitamin-d-headache",
            ingredientID: "ont-vitamin-d3",
            reactionTerm: "headache",
            reportCount: 9,
            reportingWindow: "bootstrap-year"
        ),
        AdverseEventMatchRecord(
            id: "faers-iron-constipation",
            ingredientID: "ont-iron",
            reactionTerm: "constipation",
            reportCount: 22,
            reportingWindow: "bootstrap-year"
        ),
        AdverseEventMatchRecord(
            id: "faers-zinc-nausea",
            ingredientID: "ont-zinc",
            reactionTerm: "nausea",
            reportCount: 11,
            reportingWindow: "bootstrap-year"
        ),
        AdverseEventMatchRecord(
            id: "faers-vitamin-k-rash",
            ingredientID: "ont-vitamin-k2",
            reactionTerm: "rash",
            reportCount: 4,
            reportingWindow: "bootstrap-year"
        )
    ]

    static let evidenceRecords: [EvidenceRecord] = [
        EvidenceRecord(
            id: "ev-d3-magnesium",
            relatedCanonicalNames: ["vitamin d3 k2", "magnesium glycinate"],
            title: "Magnesium status and vitamin D metabolism",
            summary: "Bundled evidence notes that magnesium status may influence vitamin D metabolism, but study designs vary.",
            observedEffect: "Documented literature describes magnesium as a cofactor in vitamin D metabolism pathways.",
            evidenceLevel: .moderate,
            conflictingFindings: ["Some studies measured serum changes without consistent symptom-related outcomes."],
            uncertaintyNotes: ["Evidence in the bundled dataset is mechanistic and not individualized.", "Dose-response conclusions are outside scope."],
            provenanceCitations: ["Nutrients review on magnesium and vitamin D metabolism", "Supplement interactions handbook excerpt"]
        ),
        EvidenceRecord(
            id: "ev-iron-magnesium",
            relatedCanonicalNames: ["iron with vitamin c", "magnesium glycinate"],
            title: "Mineral co-administration absorption considerations",
            summary: "Some literature reports reduced absorption when minerals are co-administered, while protocols vary.",
            observedEffect: "Documented findings note potential competition in gastrointestinal absorption when iron and magnesium products are taken together.",
            evidenceLevel: .limited,
            conflictingFindings: ["Study conditions are inconsistent across formulations and meal timing."],
            uncertaintyNotes: ["Bundled evidence does not resolve real-world formulation differences.", "No scheduling guidance is provided."],
            provenanceCitations: ["Trace mineral absorption review", "Clinical nutrition methods note"]
        ),
        EvidenceRecord(
            id: "ev-zinc-iron",
            relatedCanonicalNames: ["iron with vitamin c", "zinc with copper"],
            title: "Iron and zinc competitive uptake",
            summary: "Reference material describes overlapping intestinal transport considerations for iron and zinc.",
            observedEffect: "Documented observations suggest competitive uptake may be relevant in some study settings involving iron and zinc.",
            evidenceLevel: .moderate,
            conflictingFindings: ["Not all studies observed the same magnitude of interaction across formulations."],
            uncertaintyNotes: ["Evidence remains context-dependent and incomplete in the local dataset."],
            provenanceCitations: ["Mineral transport review", "Micronutrient co-administration evidence summary"]
        )
    ]
}

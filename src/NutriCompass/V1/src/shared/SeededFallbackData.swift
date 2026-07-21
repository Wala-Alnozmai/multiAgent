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
            formulationDetails: ["Capsule", "Daily supplement"]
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
            formulationDetails: ["Capsule", "Chelated mineral"]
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
            formulationDetails: ["Tablet"]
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
            formulationDetails: ["Capsule"]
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

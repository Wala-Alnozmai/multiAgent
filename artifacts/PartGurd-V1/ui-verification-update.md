# UI Specification Adherence Report

## Metadata
- Produced By: UIVerificationAgent (HADES Phase 5)
- Based On: requirements-update.md (Interface Specifications), architecture-update.md, supplied SwiftUI source files only
- Date: 2026-05-30
- Verification Mode: Source-based only; no screenshots, DOM snapshots, or live rendering were available, so findings are limited to what is observable in source
- Overall USAR Score: 50% (1 conformant, 3 partially conformant, 1 non-conformant across 5 checked specification elements)

## Element-by-Element Assessment

### UI-001: Home and workflow entry surfaces - Preserve separate entry points for receipt verification, repair estimation support, and direct diagnostic lookup - Interaction model: tap-based selection into the existing native navigation flow.
- **Status**: CONFORMANT
- **Evidence**: `RootNavigationView` defines separate tab entry to `DiagnosticLookupView`, while `HomeView` presents distinct workflow cards for `Receipt Verification` and `Estimate Support`. Each workflow card uses `NavigationLink(destination: IngestionView(workflow: workflow))`, which satisfies tap-based native navigation. Observed in `PartGuardApp/Features/Home/HomeView.swift:8-23`, `PartGuardApp/Features/Home/HomeView.swift:33-48`, and `PartGuardApp/Features/Home/HomeView.swift:72-88`.
- **Specification**: The UI must preserve distinct entry points for receipt verification, estimate support, and direct diagnostic lookup with tap-based navigation.

### UI-002: Review and verification results surfaces - Display observed market comparison wording and never label the comparison basis as MSRP - Interaction model: list and detail review with deterministic per-part rationale.
- **Status**: PARTIALLY_CONFORMANT
- **Evidence**: `VerificationResultsView` provides a list/detail review flow for per-part results, and `PartResultDetailView` shows `Document Price`, `Market <basis>`, `Expected Range`, and `Deterministic Rationale`. No MSRP wording is present in the provided source. Observed in `PartGuardApp/Features/Verification/VerificationResultsView.swift:31-43` and `PartGuardApp/Features/Verification/VerificationResultsView.swift:139-158`.
- **Specification**: Verification surfaces must use observed market terminology, avoid MSRP wording, and provide deterministic rationale per part.
- **Gap**: The source uses generic `Market` and `Expected Range` labels rather than explicitly presenting the basis as observed market or observed market range. The intent is partly met, but the terminology is not fully aligned with the updated specification.
- **Severity**: MINOR

### UI-003: Estimate-support and diagnostic lookup surfaces - Display standardized OBD code content, diagnostic reference metadata, and symptom-to-component mappings as separately attributable reference content - Interaction model: search, select, and inspect supporting details.
- **Status**: PARTIALLY_CONFORMANT
- **Evidence**: `DiagnosticLookupView` supports search/select inspection through an OBD-code entry field, symptom tab, and joined result display. `JoinedCodeDetailView` separates content into `OBD Code`, `Diagnostic Reference`, and `Related Symptoms` sections, which is strong evidence of separately attributable joined-result attribution. `EstimateSupportView` and `EstimateLineItemDetailView` show non-diagnostic reference content, related diagnostic codes, symptom signals, and systems/components. Observed in `PartGuardApp/Features/DiagnosticLookup/DiagnosticLookupView.swift:14-29`, `PartGuardApp/Features/DiagnosticLookup/DiagnosticLookupView.swift:42-70`, `PartGuardApp/Features/DiagnosticLookup/DiagnosticLookupView.swift:83-133`, and `PartGuardApp/Features/EstimateSupport/EstimateSupportView.swift:42-49`, `PartGuardApp/Features/EstimateSupport/EstimateSupportView.swift:137-180`.
- **Specification**: The UI must display standardized OBD content, diagnostic reference metadata, and symptom-to-component mappings as separately attributable reference content with search/select/inspect behavior.
- **Gap**: Direct diagnostic lookup appears aligned, but the estimate-support detail view does not visibly expose a distinct diagnostic-reference metadata section comparable to the lookup screen. In the supplied source, estimate support shows codes, symptoms, components, and rationale, but separate attribution for diagnostic reference metadata is not explicit.
- **Severity**: MAJOR

### UI-004: Dataset and cache state surfaces - Display deterministic missing-dataset, stale-cache, or cache-rebuild-needed states when required local data is unavailable - Interaction model: informative state plus retry or return actions.
- **Status**: NON_CONFORMANT
- **Evidence**: The supplied views include general empty/error states such as `Code Not Found`, `No symptoms loaded.`, `No Reference Data Found`, `None found in local dataset.`, and `No Verification Results`. However, none of the provided UI files explicitly surface missing dataset, stale cache, incompatible cache, or cache rebuild needed states, nor do they show a dedicated informative retry/return pattern for those conditions. Observed in `PartGuardApp/Features/DiagnosticLookup/DiagnosticLookupView.swift:59-67`, `PartGuardApp/Features/DiagnosticLookup/DiagnosticLookupView.swift:159-188`, `PartGuardApp/Features/EstimateSupport/EstimateSupportView.swift:16-22`, `PartGuardApp/Features/EstimateSupport/EstimateSupportView.swift:155-158`, and `PartGuardApp/Features/Verification/VerificationResultsView.swift:16-22`.
- **Specification**: The UI must expose deterministic missing-data, stale-cache, and cache-rebuild-needed states when required local datasets or cache data are unavailable.
- **Gap**: Source-visible empty/error handling is generic and workflow-level; it does not identify dataset or cache readiness problems, does not distinguish stale cache from absent data, and does not show the specified deterministic state messaging for local dataset/cache failures.
- **Severity**: CRITICAL

### UI-005: Traceability surfaces - Allow the user to inspect source text, extracted values, and dataset-version-backed comparison or lookup rationale - Interaction model: drill-down detail from existing review and result screens.
- **Status**: PARTIALLY_CONFORMANT
- **Evidence**: Drill-down detail exists in both verification and estimate-support flows through `NavigationLink` to detail screens. The verification detail screen exposes extracted value evidence such as `Document Price` and a `Deterministic Rationale`; estimate-support detail shows `Reference Rationale`. Observed in `PartGuardApp/Features/Verification/VerificationResultsView.swift:36-40`, `PartGuardApp/Features/Verification/VerificationResultsView.swift:139-158`, `PartGuardApp/Features/EstimateSupport/EstimateSupportView.swift:42-46`, and `PartGuardApp/Features/EstimateSupport/EstimateSupportView.swift:182-185`.
- **Specification**: The UI must allow inspection of source text, extracted values, and dataset-version-backed rationale from review/result screens.
- **Gap**: The provided source shows drill-down and rationale, but not source text excerpts, not explicit dataset version references, and not a clearly version-backed lookup/comparison traceability surface in the target views.
- **Severity**: MAJOR

## USAR Score Breakdown

| Category | Conformant | Partially Conformant | Non-Conformant | Total |
|----------|-----------|---------------------|----------------|-------|
| Layout | 1 | 0 | 0 | 1 |
| Navigation | 0 | 1 | 0 | 1 |
| Input Elements | 0 | 1 | 0 | 1 |
| Output Display | 0 | 1 | 1 | 2 |
| Accessibility | 0 | 0 | 0 | 0 |
| **Total** | **1** | **3** | **1** | **5** |

**USAR = (Conformant + 0.5 × Partially Conformant) / Total × 100%**

**USAR = (1 + 0.5 x 3) / 5 x 100% = 50%**

## Critical Findings
- UI-004 is non-conformant in the supplied source. The provided views do not expose explicit missing-dataset, stale-cache, incompatible-cache, or cache-rebuild-needed UI states, despite the updated specification requiring deterministic local-data readiness messaging.

## Recommendations
- For UI-004, add explicit source-visible state surfaces for required local data readiness in the relevant workflow screens so users can distinguish: missing dataset, stale cache, incompatible cache schema, and cache rebuild required. Each state should include clear deterministic messaging and an observable retry or return action.

## Source Limitation Note
This report is based only on the supplied source files and update documents:
- `artifacts/requirements-update.md`
- `artifacts/architecture-update.md`
- `PartGuardApp/Features/Home/HomeView.swift`
- `PartGuardApp/Features/DiagnosticLookup/DiagnosticLookupView.swift`
- `PartGuardApp/Features/EstimateSupport/EstimateSupportView.swift`
- `PartGuardApp/Features/Verification/VerificationResultsView.swift`

No screenshots, simulator captures, accessibility snapshots, or rendered DOM/native view hierarchies were available. Because of that, this report verifies specification adherence from implementation intent and source-visible UI structure only, not from observed runtime rendering, spacing, styling, or actual interaction behavior.

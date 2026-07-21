// Feature: Diagnostic Lookup
// Traces To: FR-018, FR-019, FR-020, FR-021, FR-030, UI-008, INPUT-006, INPUT-007, UX-006

import SwiftUI

struct DiagnosticLookupView: View {
    @Environment(DirectLookupCoordinator.self) private var coordinator
    @State private var codeInput = ""
    @State private var selectedTab = 0   // 0=OBD Code, 1=Symptom

    var body: some View {
        @Bindable var coord = coordinator

        VStack(spacing: 0) {
            Picker("Lookup Type", selection: $selectedTab) {
                Text("OBD Code").tag(0)
                Text("Symptom").tag(1)
            }
            .pickerStyle(.segmented)
            .padding()

            if selectedTab == 0 {
                OBDCodeLookupView(coordinator: coordinator)
            } else {
                SymptomLookupView(coordinator: coordinator)
            }
        }
        .navigationTitle("Diagnostic Lookup")
        .navigationBarTitleDisplayMode(.large)
    }
}

// MARK: - OBD Code Lookup (FR-018, FR-019, FR-032, INPUT-006)

private struct OBDCodeLookupView: View {
    let coordinator: DirectLookupCoordinator
    @State private var codeInput = ""

    var body: some View {
        @Bindable var coord = coordinator

        List {
            Section {
                HStack {
                    TextField("e.g. P0300", text: $codeInput)
                        .textInputAutocapitalization(.characters)
                        .disableAutocorrection(true)
                        .onSubmit { coordinator.lookupCodeJoined(codeInput) }
                    Button("Look Up") {
                        coordinator.lookupCodeJoined(codeInput)
                    }
                    .buttonStyle(.bordered)
                    .disabled(codeInput.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            } header: {
                Text("Enter OBD Diagnostic Code")
            }

            if let error = coordinator.codeError {
                Section {
                    EmptyStateView(
                        title: "Code Not Found",
                        message: error,
                        systemImage: "magnifyingglass",
                        retryAction: { coordinator.clearResults() }
                    )
                }
            } else if let join = coordinator.codeJoinResult {
                JoinedCodeDetailView(join: join)
            }
        }
    }
}

// MARK: - Joined result: OBD section + diagnostic reference section + related symptoms section
// Each section is separately attributable per architecture-update.md (FR-019, FR-032).
// MUST NOT be presented as a confirmed diagnosis (AI-SC-010).

private struct JoinedCodeDetailView: View {
    let join: DiagnosticJoinResult

    var body: some View {
        // --- OBD Code section (standardized definition from obd_codes dataset) ---
        Section("OBD Code — \(join.codeRecord.code)") {
            LabeledContent("Code", value: join.codeRecord.code)
            Text(join.codeRecord.standardizedDefinition)
                .font(.subheadline)
            if let system = join.codeRecord.systemCategory {
                LabeledContent("System Category", value: system)
            }
            if !join.codeRecord.relatedSystemsOrComponents.isEmpty {
                LabeledContent("Related Components",
                               value: join.codeRecord.relatedSystemsOrComponents.joined(separator: ", "))
            }
        }

        // --- Diagnostic Reference section (supplemental from diagnostic_reference dataset) ---
        if let ref = join.referenceRecord {
            Section("Diagnostic Reference") {
                if let desc = ref.extendedDescription {
                    Text(desc).font(.subheadline)
                }
                if let notes = ref.technicalNotes {
                    LabeledContent("Technical Notes", value: notes)
                        .font(.caption)
                }
                if let source = ref.referenceSource {
                    LabeledContent("Source", value: source)
                        .font(.caption)
                }
                if !ref.aliases.isEmpty {
                    LabeledContent("Aliases", value: ref.aliases.joined(separator: ", "))
                        .font(.caption)
                }
            }
        }

        // --- Related Symptoms section (from symptoms dataset, intersection-derived) ---
        if !join.relatedSymptoms.isEmpty {
            Section("Related Symptoms (\(join.relatedSymptoms.count))") {
                ForEach(join.relatedSymptoms) { symptom in
                    VStack(alignment: .leading, spacing: 2) {
                        Text(symptom.symptomLabel).font(.subheadline)
                        if !symptom.mappedSystemsOrComponents.isEmpty {
                            Text(symptom.mappedSystemsOrComponents.joined(separator: ", "))
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                    .padding(.vertical, 2)
                }
            }
        }
    }
}

// MARK: - Symptom Lookup (FR-020, FR-021, INPUT-007)

private struct SymptomLookupView: View {
    let coordinator: DirectLookupCoordinator

    var body: some View {
        List {
            if let result = coordinator.symptomResult {
                Section("Result: \(result.symptomLabel)") {
                    Text(result.symptomLabel).font(.headline)
                    if !result.mappedSystemsOrComponents.isEmpty {
                        LabeledContent("Mapped Components",
                                       value: result.mappedSystemsOrComponents.joined(separator: ", "))
                    }
                    if !result.complaintDerivedMetadata.isEmpty {
                        ForEach(result.complaintDerivedMetadata.sorted(by: { $0.key < $1.key }), id: \.key) { k, v in
                            LabeledContent(k, value: v).font(.caption)
                        }
                    }
                }
            }

            Section("Supported Symptoms") {
                if coordinator.allSymptoms.isEmpty {
                    Text("No symptoms loaded.").foregroundStyle(.secondary)
                } else {
                    ForEach(coordinator.allSymptoms) { symptom in
                        Button {
                            coordinator.lookupSymptom(id: symptom.symptomID)
                        } label: {
                            HStack {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(symptom.symptomLabel).font(.subheadline)
                                    Text(symptom.mappedSystemsOrComponents.joined(separator: ", "))
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                                Spacer()
                                if coordinator.symptomResult?.symptomID == symptom.symptomID {
                                    Image(systemName: "checkmark")
                                        .foregroundStyle(.blue)
                                }
                            }
                        }
                        .buttonStyle(.plain)
                    }
                }
            }

            if let error = coordinator.symptomError {
                Section {
                    Text(error).foregroundStyle(.red).font(.caption)
                }
            }
        }
    }
}

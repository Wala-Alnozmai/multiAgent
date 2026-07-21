import SwiftUI

struct AnalysisView: View {
    @ObservedObject private var sessionManager: AnalysisSessionManager
    @StateObject private var viewModel: AnalysisViewModel

    init(environment: AppEnvironment) {
        self.sessionManager = environment.analysisSessionManager
        _viewModel = StateObject(wrappedValue: AnalysisViewModel(
            analysisSessionManager: environment.analysisSessionManager,
            orchestrator: environment.interactionAnalysisOrchestrator,
            composer: environment.evidenceSummaryComposer,
            logger: environment.logger
        ))
    }

    var body: some View {
        NavigationStack {
            List {
                Section("Selected Supplements") {
                    if sessionManager.selectedRecords.isEmpty {
                        Text("No supplements selected yet.")
                            .foregroundStyle(.secondary)
                    } else {
                        ForEach(sessionManager.selectedRecords) { record in
                            HStack {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(record.displayName)
                                    Text(record.provenance.source.label)
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                                Spacer()
                                Button("Remove") {
                                    sessionManager.remove(record: record)
                                }
                            }
                        }
                    }
                }

                Section {
                    Button("Run Analysis") {
                        viewModel.runAnalysis()
                    }
                    .disabled(!sessionManager.isReadyForAnalysis || viewModel.isRunning)
                } footer: {
                    Text(viewModel.statusMessage)
                }

                if let presentation = viewModel.presentation {
                    Section("Boundary") {
                        Text(presentation.disclaimer)
                    }

                    if !presentation.datasetManifestSummary.isEmpty {
                        Section("Local Indices") {
                            ForEach(presentation.datasetManifestSummary) { manifest in
                                VStack(alignment: .leading, spacing: 6) {
                                    Text(manifest.dataset.label)
                                        .font(.headline)
                                    Text("Manifest: \(manifest.datasetVersion)")
                                    Text("Local index file: \(manifest.localIndexFilename)")
                                        .font(.footnote)
                                        .foregroundStyle(.secondary)
                                    Text("Bootstrap preview records: \(manifest.bootstrapRecordCount) of \(manifest.expectedRecordCount)")
                                        .font(.footnote)
                                        .foregroundStyle(.secondary)
                                }
                                .padding(.vertical, 4)
                            }
                        }
                    }

                    Section("Findings") {
                        ForEach(presentation.findings) { finding in
                            VStack(alignment: .leading, spacing: 8) {
                                Text(finding.title)
                                    .font(.headline)
                                Text(finding.relatedRecords.map(\.displayName).joined(separator: " + "))
                                    .font(.subheadline)
                                    .foregroundStyle(.secondary)
                                LabeledContent("Evidence Level", value: finding.evidenceLevel.label)
                                Text(finding.observedEffect)
                                Text(finding.summary)
                                    .foregroundStyle(.secondary)
                                if !finding.conflictingFindings.isEmpty {
                                    Text("Conflicting Findings: \(finding.conflictingFindings.joined(separator: " "))")
                                        .font(.footnote)
                                }
                                if !finding.uncertaintyNotes.isEmpty {
                                    Text("Uncertainty: \(finding.uncertaintyNotes.joined(separator: " "))")
                                        .font(.footnote)
                                        .foregroundStyle(.secondary)
                                }
                                Text("Provenance: \(finding.provenanceCitations.joined(separator: " | "))")
                                    .font(.footnote)
                                    .foregroundStyle(.secondary)
                            }
                            .padding(.vertical, 6)
                        }
                    }

                    if !presentation.globalUncertaintyNotes.isEmpty {
                        Section("Global Gaps") {
                            ForEach(presentation.globalUncertaintyNotes, id: \.self) { note in
                                Text(note)
                            }
                        }
                    }

                    if !presentation.stageNotes.isEmpty {
                        Section("Pipeline Stages") {
                            ForEach(presentation.stageNotes, id: \.self) { note in
                                Text(note)
                            }
                        }
                    }

                    if !presentation.policyNotes.isEmpty {
                        Section("Policy Review") {
                            ForEach(presentation.policyNotes, id: \.self) { note in
                                Text(note)
                            }
                        }
                    }

                    Section("Provenance") {
                        Text(presentation.provenanceFooter)
                    }
                }
            }
            .navigationTitle(viewModel.presentation?.title ?? "Analysis")
        }
    }
}

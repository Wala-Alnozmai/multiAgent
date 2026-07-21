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
            RefreshScreen(title: viewModel.presentation?.title ?? "Analysis", subtitle: "Evidence-linked summaries remain subordinate to provenance, uncertainty, and explicit user selection.") {
                RefreshCard {
                    RefreshSectionHeader(title: "Selected Supplements", caption: sessionManager.isReadyForAnalysis ? "Ready for analysis" : "Select at least two records")

                    if sessionManager.selectedRecords.isEmpty {
                        RefreshEmptyStateCard(title: "No Selection Yet", message: "Add records from Home search, scan review, or Library before running an analysis.", systemImage: "waveform.badge.plus")
                    } else {
                        ForEach(sessionManager.selectedRecords) { record in
                            HStack(alignment: .top) {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(record.displayName)
                                        .foregroundStyle(RefreshTheme.textPrimary)
                                    Text(record.provenance.source.label)
                                        .font(.caption)
                                        .foregroundStyle(RefreshTheme.textSecondary)
                                }
                                Spacer()
                                Button("Remove") {
                                    sessionManager.remove(record: record)
                                }
                                .buttonStyle(RefreshSecondaryButtonStyle())
                                .frame(maxWidth: 100)
                            }
                        }
                    }

                    Button(viewModel.isRunning ? "Running Analysis..." : "Run Analysis") {
                        viewModel.runAnalysis()
                    }
                    .buttonStyle(RefreshPrimaryButtonStyle())
                    .disabled(!sessionManager.isReadyForAnalysis || viewModel.isRunning)

                    Text(viewModel.statusMessage)
                        .font(.footnote)
                        .foregroundStyle(RefreshTheme.textMuted)
                }

                if let presentation = viewModel.presentation {
                    RefreshDisclaimerCard(title: "Boundary", message: presentation.disclaimer)

                    HStack(spacing: 12) {
                        RefreshStatCard(label: "Records", value: "\(sessionManager.selectedRecords.count)", caption: "Explicit user selection")
                        RefreshStatCard(label: "Findings", value: "\(presentation.findings.count)", caption: presentation.findings.isEmpty ? "No findings yet" : "Evidence-linked summaries")
                    }

                    if !presentation.datasetManifestSummary.isEmpty {
                        RefreshCard {
                            RefreshSectionHeader(title: "Local Indices", caption: "Source manifests used in this run")
                            ForEach(presentation.datasetManifestSummary) { manifest in
                                VStack(alignment: .leading, spacing: 6) {
                                    Text(manifest.dataset.label)
                                        .font(.headline)
                                        .foregroundStyle(RefreshTheme.textPrimary)
                                    Text("Manifest: \(manifest.datasetVersion)")
                                        .foregroundStyle(RefreshTheme.textSecondary)
                                    Text("Local index file: \(manifest.localIndexFilename)")
                                        .font(.footnote)
                                        .foregroundStyle(RefreshTheme.textSecondary)
                                    Text("Bootstrap preview records: \(manifest.bootstrapRecordCount) of \(manifest.expectedRecordCount)")
                                        .font(.footnote)
                                        .foregroundStyle(RefreshTheme.textMuted)
                                }
                            }
                        }
                    }

                    RefreshCard {
                        RefreshSectionHeader(title: "Findings", caption: "Evidence and uncertainty remain visible")
                        if presentation.findings.isEmpty {
                            RefreshEmptyStateCard(title: "No Findings", message: "Run analysis after selecting at least two records to populate this surface.", systemImage: "doc.text.magnifyingglass")
                        } else {
                            ForEach(presentation.findings) { finding in
                                RefreshCard(padding: 16) {
                                    Text(finding.title)
                                        .font(.headline)
                                        .foregroundStyle(RefreshTheme.textPrimary)
                                    Text(finding.relatedRecords.map(\.displayName).joined(separator: " + "))
                                        .font(.subheadline)
                                        .foregroundStyle(RefreshTheme.textSecondary)
                                    RefreshMetricRow(title: "Evidence Level", value: finding.evidenceLevel.label, tint: RefreshTheme.accent)
                                    Text(finding.observedEffect)
                                        .foregroundStyle(RefreshTheme.textPrimary)
                                    Text(finding.summary)
                                        .foregroundStyle(RefreshTheme.textSecondary)
                                    if !finding.conflictingFindings.isEmpty {
                                        Text("Conflicting Findings: \(finding.conflictingFindings.joined(separator: " "))")
                                            .font(.footnote)
                                            .foregroundStyle(RefreshTheme.warning)
                                    }
                                    if !finding.uncertaintyNotes.isEmpty {
                                        Text("Uncertainty: \(finding.uncertaintyNotes.joined(separator: " "))")
                                            .font(.footnote)
                                            .foregroundStyle(RefreshTheme.textSecondary)
                                    }
                                    Text("Provenance: \(finding.provenanceCitations.joined(separator: " | "))")
                                        .font(.footnote)
                                        .foregroundStyle(RefreshTheme.textMuted)
                                }
                            }
                        }
                    }

                    if !presentation.globalUncertaintyNotes.isEmpty {
                        AnalysisNotesCard(title: "Global Gaps", notes: presentation.globalUncertaintyNotes)
                    }

                    if !presentation.stageNotes.isEmpty {
                        AnalysisNotesCard(title: "Pipeline Stages", notes: presentation.stageNotes)
                    }

                    if !presentation.policyNotes.isEmpty {
                        AnalysisNotesCard(title: "Policy Review", notes: presentation.policyNotes)
                    }

                    RefreshDisclaimerCard(title: "Provenance", message: presentation.provenanceFooter)
                }
            }
            .toolbar(.hidden, for: .navigationBar)
        }
    }
}

private struct AnalysisNotesCard: View {
    let title: String
    let notes: [String]

    var body: some View {
        RefreshCard {
            RefreshSectionHeader(title: title)
            ForEach(notes, id: \.self) { note in
                Text(note)
                    .font(.footnote)
                    .foregroundStyle(RefreshTheme.textSecondary)
            }
        }
    }
}

// Feature: Settings — read-only shell with Data / About / Licenses sections
// Traces To: FR-015, FR-016, FR-017, FR-019, UI-010, UI-011, UI-012, NFR-001, DHP-002
// AI-SC Compliance:
//   AI-SC-004: No new actionable advice; only static bundled text and bundle metadata.
//   AI-SC-006: Legal / license text is bundled locally; no runtime generation.

import SwiftUI

struct SettingsView: View {
    private let appVersion: String = {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "—"
    }()
    private let buildNumber: String = {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "—"
    }()

    @State private var showLicenses = false

    var body: some View {
        ZStack {
            PGScreenBackground()
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    // Large title header
                    Text("Settings")
                        .font(.system(size: 34, weight: .bold))
                        .foregroundStyle(PGTheme.Color.textPrimary)
                        .padding(.horizontal, PGTheme.Spacing.md)
                        .padding(.top, PGTheme.Spacing.xl)
                        .padding(.bottom, PGTheme.Spacing.lg)

                    // MARK: Data section
                    PGSectionHeader(title: "Data")
                    PGSurface {
                        PGSettingsRow(title: "Dataset Source", value: "Bundled (Local)")
                        PGDivider()
                        PGSettingsRow(title: "Cache", value: "SQLite (On-device)")
                        PGDivider()
                        PGSettingsRow(title: "Data Privacy")
                        PGDivider()
                        PGSettingsRow(title: "MSRP update unavailable")
                    }
                    Text("All part and diagnostic data is stored locally on this device. No usage data is sent to external servers.")
                        .font(PGTheme.Font.muted)
                        .foregroundStyle(PGTheme.Color.textSecondary)
                        .padding(.horizontal, PGTheme.Spacing.md)
                        .padding(.top, PGTheme.Spacing.sm)
                        .padding(.bottom, PGTheme.Spacing.lg)

                    // MARK: About section
                    PGSectionHeader(title: "About")
                    PGSurface {
                        PGSettingsRow(title: "App", value: "PartGuard Version 1.0")
                        PGDivider()
                        PGSettingsRow(title: "Platform", value: "iOS")
                    }
                    Spacer().frame(height: PGTheme.Spacing.lg)

                    // MARK: Licenses section
                    PGSectionHeader(title: "Licenses")
                    PGSurface {
                        Button {
                            showLicenses = true
                        } label: {
                            PGSettingsRow(title: "Open Source Licenses", hasDisclosure: true)
                        }
                        .buttonStyle(.plain)
                        PGDivider()
                        PGSettingsRow(title: "OBDIICodes MIT")
                        PGDivider()
                        PGSettingsRow(title: "NHTSA-derived datasets")
                    }
                    Text("PartGuard uses only on-device processing and bundled reference data. No third-party data services are used.")
                        .font(PGTheme.Font.muted)
                        .foregroundStyle(PGTheme.Color.textSecondary)
                        .padding(.horizontal, PGTheme.Spacing.md)
                        .padding(.top, PGTheme.Spacing.sm)
                        .padding(.bottom, PGTheme.Spacing.xxl)
                }
            }
            .scrollContentBackground(.hidden)
        }
        .sheet(isPresented: $showLicenses) {
            LicensesDetailView()
        }
    }
}

// MARK: - Supporting sub-views

private struct PGSectionHeader: View {
    let title: String
    var body: some View {
        Text(title.uppercased())
            .font(.system(size: 12, weight: .semibold))
            .foregroundStyle(PGTheme.Color.textSecondary)
            .padding(.horizontal, PGTheme.Spacing.md)
            .padding(.bottom, 6)
    }
}

private struct PGSurface<Content: View>: View {
    @ViewBuilder let content: Content
    var body: some View {
        VStack(spacing: 0) {
            content
        }
        .background(
            RoundedRectangle(cornerRadius: PGTheme.Radius.card)
                .fill(PGTheme.Color.surface)
                .overlay(
                    RoundedRectangle(cornerRadius: PGTheme.Radius.card)
                        .strokeBorder(PGTheme.Color.separator, lineWidth: 0.5)
                )
        )
        .padding(.horizontal, PGTheme.Spacing.md)
    }
}

private struct LicensesDetailView: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ZStack {
                PGScreenBackground()
                ScrollView {
                    Text(licensesText)
                        .font(PGTheme.Font.muted)
                        .foregroundStyle(PGTheme.Color.textSecondary)
                        .padding(PGTheme.Spacing.md)
                }
            }
            .navigationTitle("Licenses")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }
                        .foregroundStyle(PGTheme.Color.accent)
                }
            }
        }
        .preferredColorScheme(.dark)
    }

    private let licensesText: String = """
    PartGuard — Open Source Acknowledgments

    OBDIICodes Dataset
    License: MIT License
    Copyright (c) contributors to the OBDIICodes project.
    Permission is hereby granted, free of charge, to any person obtaining a copy
    of this software and associated documentation files (the "Software"), to deal
    in the Software without restriction, including without limitation the rights
    to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
    copies of the Software, and to permit persons to whom the Software is
    furnished to do so, subject to the following conditions:
    The above copyright notice and this permission notice shall be included in all
    copies or substantial portions of the Software.
    THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
    IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
    FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT.

    NHTSA-Derived Dataset
    The diagnostic reference data in PartGuard is derived in part from datasets
    published by the National Highway Traffic Safety Administration (NHTSA),
    an agency of the U.S. Department of Transportation. NHTSA data is in the
    public domain. PartGuard's derivative dataset is provided for informational
    purposes only and does not constitute an official NHTSA publication or
    endorsement.

    Apple Frameworks
    This application is built with Apple SwiftUI, Foundation, and standard iOS
    system frameworks. No additional third-party libraries are bundled.

    On-device caching uses Apple's built-in SQLite3 system library.

    © 2026 PartGuard. All rights reserved.
    """
}

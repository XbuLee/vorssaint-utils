// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Vorssaint

import SwiftUI

/// Expanded Orca dashboard inside the Dynamic Island.
struct NotchOrcaView: View {
    let size: CGSize
    @ObservedObject private var orca = NotchOrcaService.shared
    @ObservedObject private var l10n = L10n.shared
    @Environment(\.notchSettingsPreview) private var preview

    private var text: NotchOrcaStrings { FeatureStrings.notchOrca(l10n.language) }

    var body: some View {
        VStack(spacing: 8) {
            headerBar
            content
        }
        .frame(width: size.width, height: size.height, alignment: .top)
        .onAppear {
            guard !preview else { return }
            orca.syncWithPreferences()
            orca.refreshNow()
        }
    }

    private var headerBar: some View {
        HStack(spacing: 10) {
            HStack(spacing: 10) {
                summaryChip(
                    dotColor: orca.snapshot.summary.workingCount > 0 ? .green : .secondary.opacity(0.45),
                    count: orca.snapshot.summary.workingCount,
                    label: text.runningLabel
                )
                if orca.snapshot.summary.attentionCount > 0 {
                    summaryChip(
                        dotColor: .orange,
                        count: orca.snapshot.summary.attentionCount,
                        label: text.attentionLabel
                    )
                }
                Text("\(orca.snapshot.summary.totalActiveCount) \(text.activeLabel)")
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
                    .monospacedDigit()
                    .lineLimit(1)
            }
            Spacer(minLength: 4)
            HStack(spacing: 4) {
                NotchIconButton(symbol: "arrow.clockwise", title: text.refresh) {
                    orca.refreshNow()
                }
                .disabled(orca.isRefreshing)
                NotchIconButton(symbol: "arrow.up.forward.app", title: text.openOrca) {
                    orca.openOrcaApp()
                }
            }
        }
        .padding(.horizontal, 2)
    }

    private func summaryChip(dotColor: Color, count: Int, label: String) -> some View {
        HStack(spacing: 5) {
            Circle()
                .fill(dotColor)
                .frame(width: 6, height: 6)
            Text("\(count)")
                .font(.system(size: 11.5, weight: .semibold))
                .monospacedDigit()
                .foregroundStyle(.primary)
            Text(label)
                .font(.system(size: 11))
                .foregroundStyle(.secondary)
                .lineLimit(1)
        }
    }

    @ViewBuilder private var content: some View {
        switch orca.snapshot.connection {
        case .loading where orca.snapshot.items.isEmpty:
            VStack(spacing: 8) {
                ProgressView().controlSize(.small)
                Text(text.loading)
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)

        case .cliUnavailable:
            NotchEmptyView(symbol: "terminal", message: text.notInstalledTitle) {
                Text(text.notInstalledDetail)
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 12)
            }

        case .failed(let detail) where orca.snapshot.items.isEmpty:
            NotchEmptyView(symbol: "exclamationmark.triangle", message: text.disconnectedTitle) {
                VStack(spacing: 6) {
                    Text(detail)
                        .font(.system(size: 10.5))
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                        .multilineTextAlignment(.center)
                    NotchPillButton(title: text.refresh, prominent: true) {
                        orca.refreshNow()
                    }
                }
            }

        default:
            if orca.snapshot.items.isEmpty {
                NotchEmptyView(symbol: NotchModule.orca.symbol, message: text.emptyTitle) {
                    Text(text.emptyDetail)
                        .font(.system(size: 11))
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }
            } else {
                ScrollView {
                    LazyVStack(spacing: 4) {
                        ForEach(orca.snapshot.items) { item in
                            NotchOrcaTaskRow(item: item, text: text) {
                                orca.jump(to: item)
                            }
                        }
                    }
                    .padding(.bottom, 4)
                }
                .scrollIndicators(.automatic)
                .notchScrollEdgeFade()
            }
        }
    }
}

private struct NotchOrcaTaskRow: View {
    let item: NotchOrcaWorkspaceItem
    let text: NotchOrcaStrings
    let onTap: () -> Void

    @State private var hovering = false

    private var dotColor: Color {
        switch item.effectiveState {
        case .working: return .green
        case .needsYou, .unread: return .orange
        case .done: return .secondary.opacity(0.6)
        case .idle: return .secondary.opacity(0.35)
        }
    }

    private var statusText: String {
        switch item.effectiveState {
        case .working: return text.workingStatus
        case .needsYou: return text.needsYouStatus
        case .unread: return text.unreadStatus
        case .done: return text.doneStatus
        case .idle: return text.idleStatus
        }
    }

    private var helpText: String {
        let detail = item.tooltipDetail
        if detail.isEmpty {
            return "\(statusText) · \(text.jumpHint)"
        }
        return "\(statusText) · \(detail) · \(text.jumpHint)"
    }

    var body: some View {
        Button(action: onTap) {
            HStack(spacing: 8) {
                Circle()
                    .fill(dotColor)
                    .frame(width: 7, height: 7)
                    .padding(.leading, 2)

                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 6) {
                        Text(item.headlineTitle)
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(.primary)
                            .lineLimit(1)
                            .truncationMode(.tail)

                        if let badge = item.agentBadge {
                            Text(badge)
                                .font(.system(size: 10, weight: .medium))
                                .foregroundStyle(.secondary)
                                .padding(.horizontal, 5)
                                .padding(.vertical, 1)
                                .background(Color.white.opacity(0.08), in: Capsule())
                                .lineLimit(1)
                        }

                        if item.workingAgentCount > 1 {
                            Text("×\(item.workingAgentCount)")
                                .font(.system(size: 10, weight: .medium))
                                .monospacedDigit()
                                .foregroundStyle(.secondary)
                        }
                    }

                    if !item.subtitleText.isEmpty {
                        Text(item.subtitleText)
                            .font(.system(size: 11))
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                            .truncationMode(.tail)
                    }
                }

                Spacer(minLength: 4)

                Image(systemName: "arrow.up.forward")
                    .font(.system(size: 10, weight: .medium))
                    .foregroundStyle(.secondary.opacity(hovering ? 0.9 : 0.35))
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 6)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(Color.white.opacity(hovering ? 0.10 : 0.04))
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onHover { hovering = $0 }
        .help(helpText)
    }
}

/// Closed island strip for active or attention-needing Orca tasks.
struct NotchOrcaStrip: View {
    @ObservedObject var service: NotchService
    var displayGeometry: NotchGeometry? = nil
    @ObservedObject private var orca = NotchOrcaService.shared
    @ObservedObject private var l10n = L10n.shared

    private var geometry: NotchGeometry { displayGeometry ?? service.compactActivityGeometry }
    private var summary: NotchOrcaSummary { orca.snapshot.summary }
    private var textSize: CGFloat { NotchTimerSupport.stripTextSize(height: geometry.compactActivityContentHeight) }
    private var iconSize: CGFloat {
        min(12, max(9, geometry.compactActivityContentHeight - 8))
    }
    private var iconInset: CGFloat { geometry.compactActivityEdgeInset(boxHeight: iconSize, radius: iconSize / 2) }
    private var textInset: CGFloat { geometry.compactActivityEdgeInset(boxHeight: textSize * 0.72, radius: 0) }

    var body: some View {
        Button { service.openActivity(.orca) } label: {
            HStack(spacing: 0) {
                HStack(spacing: 4) {
                    Circle()
                        .fill(summary.workingCount > 0 ? Color.green : Color.orange)
                        .frame(width: 6, height: 6)
                    Image(systemName: NotchModule.orca.symbol)
                        .font(.system(size: iconSize, weight: .medium))
                        .foregroundStyle(.white.opacity(0.85))
                }
                .padding(.leading, iconInset)
                .frame(width: geometry.compactActivityWingWidth, height: geometry.compactActivityContentHeight,
                       alignment: .leading)
                .opacity(geometry.compactActivityWingWidth >= 28 ? 1 : 0)

                Color.clear.frame(width: geometry.compactActivityCameraGap)

                HStack(spacing: 4) {
                    if summary.workingCount > 0 {
                        Text("\(summary.workingCount)")
                            .font(.system(size: textSize, weight: .medium))
                            .monospacedDigit()
                            .foregroundStyle(.white.opacity(0.92))
                    }
                    if summary.attentionCount > 0 {
                        Circle()
                            .fill(Color.orange)
                            .frame(width: 5, height: 5)
                        Text("\(summary.attentionCount)")
                            .font(.system(size: textSize, weight: .medium))
                            .monospacedDigit()
                            .foregroundStyle(.orange)
                    }
                }
                .lineLimit(1)
                .padding(.trailing, textInset)
                .frame(width: geometry.compactActivityWingWidth, height: geometry.compactActivityContentHeight,
                       alignment: .trailing)
                .opacity(geometry.compactActivityWingWidth >= 34 ? 1 : 0)
            }
            .frame(height: geometry.compactActivityContentHeight)
            .padding(.horizontal, geometry.compactActivityHorizontalPadding)
            .padding(.top, geometry.compactActivityTopPadding)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(FeatureStrings.notchOrca(l10n.language).title)
        .accessibilityValue(summary.compactReading)
        .accessibilityHint(FeatureStrings.notch(l10n.language).open)
    }
}

/// Floating capsule strip for active or attention-needing Orca tasks.
struct NotchCapsuleOrcaStrip: View {
    @ObservedObject var service: NotchService
    let size: CGSize
    var displayGeometry: NotchGeometry? = nil
    @ObservedObject private var orca = NotchOrcaService.shared
    @ObservedObject private var l10n = L10n.shared

    private var summary: NotchOrcaSummary { orca.snapshot.summary }

    var body: some View {
        let geometry = displayGeometry ?? service.geometry
        let side = NotchCapsuleLayout.side(geometry)
        HStack(spacing: NotchCapsuleLayout.spacing) {
            Circle()
                .fill(summary.workingCount > 0 ? Color.green : Color.orange)
                .frame(width: 6, height: 6)
            Image(systemName: NotchModule.orca.symbol)
                .font(.system(size: NotchCapsuleLayout.symbolSize, weight: .medium))
                .foregroundStyle(.white.opacity(0.85))
            if summary.workingCount > 0 {
                Text("\(summary.workingCount)")
                    .font(Font(NotchCapsuleLayout.levelFont as CTFont))
                    .monospacedDigit()
                    .foregroundStyle(.white.opacity(0.92))
            }
            if summary.attentionCount > 0 {
                Circle()
                    .fill(Color.orange)
                    .frame(width: 5, height: 5)
                Text("\(summary.attentionCount)")
                    .font(Font(NotchCapsuleLayout.levelFont as CTFont))
                    .monospacedDigit()
                    .foregroundStyle(.orange)
            }
        }
        .padding(.leading, side + NotchCapsuleLayout.endPadding)
        .padding(.trailing, side + NotchCapsuleLayout.endPadding)
        .frame(width: size.width, height: geometry.stripHeight)
        .foregroundStyle(.white)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(FeatureStrings.notchOrca(l10n.language).title)
        .accessibilityValue(summary.compactReading)
        .accessibilityHint(FeatureStrings.notch(l10n.language).open)
    }
}

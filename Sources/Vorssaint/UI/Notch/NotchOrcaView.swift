// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Vorssaint

import SwiftUI

/// Expanded Orca dashboard inside the Dynamic Island.
struct NotchOrcaView: View {
    let size: CGSize
    @ObservedObject private var orca = NotchOrcaService.shared
    @ObservedObject private var l10n = L10n.shared
    @Environment(\.notchSettingsPreview) private var preview

    @State private var headerBarHeight: CGFloat = NotchOrcaSupport.headerBarHeight

    private var text: NotchOrcaStrings { FeatureStrings.notchOrca(l10n.language) }

    private var filteredItems: [NotchOrcaTask] {
        NotchOrcaSupport.filterItems(orca.snapshot.items, by: orca.selectedFilter)
    }

    var body: some View {
        VStack(spacing: NotchOrcaSupport.headerSpacing) {
            headerBar
                .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { measured in
                    if measured.isFinite, measured > 0 {
                        headerBarHeight = measured
                    }
                }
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
        HStack(spacing: 6) {
            HStack(spacing: 4) {
                filterChip(
                    filter: .attention,
                    dotColor: orca.snapshot.summary.attentionCount > 0 ? .orange : .secondary.opacity(0.4),
                    count: orca.snapshot.summary.attentionCount,
                    label: text.attentionLabel
                )
                filterChip(
                    filter: .running,
                    dotColor: orca.snapshot.summary.workingCount > 0 ? .green : .secondary.opacity(0.4),
                    count: orca.snapshot.summary.workingCount,
                    label: text.runningLabel
                )
                filterChip(
                    filter: .all,
                    dotColor: nil,
                    count: orca.snapshot.summary.totalActiveCount,
                    label: text.allFilterLabel
                )
            }

            Spacer(minLength: 4)

            HStack(spacing: 4) {
                timeWindowPicker
                NotchIconButton(
                    symbol: orca.viewMode == .stream ? "square.grid.2x2" : "list.bullet",
                    title: orca.viewMode == .stream ? text.switchToGridView : text.switchToStreamView
                ) {
                    orca.toggleViewMode()
                }
                NotchIconButton(symbol: "arrow.clockwise", title: text.refresh) {
                    orca.refreshNow()
                }
                .disabled(orca.isRefreshing)
                NotchIconButton(symbol: "arrow.up.forward.app", title: text.openOrca) {
                    openOrcaApp()
                }
            }
        }
        .padding(.horizontal, 2)
    }

    private func filterChip(
        filter: NotchOrcaFilter,
        dotColor: Color?,
        count: Int,
        label: String
    ) -> some View {
        let isActive = orca.selectedFilter == filter
        return Button {
            if filter == .all || orca.selectedFilter == filter {
                orca.setFilter(.all)
            } else {
                orca.setFilter(filter)
            }
        } label: {
            HStack(spacing: 4) {
                if let dotColor {
                    Circle()
                        .fill(dotColor)
                        .frame(width: 5.5, height: 5.5)
                }
                Text("\(count)")
                    .font(.system(size: 11, weight: .semibold))
                    .monospacedDigit()
                    .foregroundStyle(.primary.opacity(isActive ? 1.0 : 0.85))
                Text(label)
                    .font(.system(size: 10.5, weight: isActive ? .medium : .regular))
                    .foregroundStyle(isActive ? Color.white.opacity(0.92) : Color.secondary)
                    .lineLimit(1)
            }
            .padding(.horizontal, 7)
            .padding(.vertical, 3.5)
            .background(
                Capsule(style: .continuous)
                    .fill(Color.white.opacity(isActive ? 0.14 : 0.04))
            )
            .overlay(
                Capsule(style: .continuous)
                    .strokeBorder(Color.white.opacity(isActive ? 0.18 : 0.06), lineWidth: 0.5)
            )
            .contentShape(Capsule())
        }
        .buttonStyle(.plain)
    }

    private var timeWindowPicker: some View {
        HStack(spacing: 1) {
            ForEach(NotchOrcaTimeWindow.allCases) { window in
                let isSelected = orca.timeWindow == window
                Button {
                    orca.setTimeWindow(window)
                } label: {
                    Text(window.label)
                        .font(.system(size: 10, weight: isSelected ? .semibold : .regular))
                        .monospacedDigit()
                        .foregroundStyle(isSelected ? .primary : .secondary)
                        .padding(.horizontal, 5.5)
                        .padding(.vertical, 3)
                        .background(
                            Capsule(style: .continuous)
                                .fill(Color.white.opacity(isSelected ? 0.16 : 0))
                        )
                        .contentShape(Capsule())
                }
                .buttonStyle(.plain)
            }
        }
        .padding(2)
        .background(
            Capsule(style: .continuous)
                .fill(Color.white.opacity(0.05))
        )
        .overlay(
            Capsule(style: .continuous)
                .strokeBorder(Color.white.opacity(0.07), lineWidth: 0.5)
        )
        .help(text.timeWindowHint)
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
            } else if filteredItems.isEmpty {
                NotchEmptyView(symbol: "line.3.horizontal.decrease.circle", message: text.filterEmptyTitle) {
                    Text(text.filterEmptyDetail)
                        .font(.system(size: 11))
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }
            } else {
                TimelineView(.periodic(from: .now, by: 15)) { timeline in
                    let layoutKey = orca.layoutKey
                    ScrollView {
                        Group {
                            if orca.viewMode == .stream {
                                streamContent(now: timeline.date)
                            } else {
                                gridContent(now: timeline.date)
                            }
                        }
                        .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { bodyHeight in
                            guard !preview, bodyHeight.isFinite, bodyHeight > 0 else { return }
                            NotchService.shared.updateOrcaContentHeight(
                                headerBarHeight + NotchOrcaSupport.headerSpacing + bodyHeight,
                                layoutKey: layoutKey
                            )
                        }
                    }
                    .scrollIndicators(.automatic)
                    .notchScrollEdgeFade()
                }
            }
        }
    }

    private func streamContent(now: Date) -> some View {
        let groups = NotchOrcaSupport.groupItems(filteredItems)
        return VStack(alignment: .leading, spacing: NotchOrcaSupport.groupSpacing) {
            ForEach(groups) { group in
                VStack(alignment: .leading, spacing: NotchOrcaSupport.groupHeaderSpacing) {
                    groupHeader(for: group)
                    LazyVStack(spacing: NotchOrcaSupport.streamRowSpacing) {
                        ForEach(group.items) { task in
                            NotchOrcaTaskRow(task: task, text: text, now: now) {
                                jump(to: task)
                            }
                        }
                    }
                }
            }
        }
        .padding(.bottom, NotchOrcaSupport.bottomPadding)
    }

    private func gridContent(now: Date) -> some View {
        let groups = NotchOrcaSupport.groupItems(filteredItems)
        let columns = [
            GridItem(.flexible(), spacing: NotchOrcaSupport.gridRowSpacing, alignment: .top),
            GridItem(.flexible(), spacing: NotchOrcaSupport.gridRowSpacing, alignment: .top)
        ]

        return VStack(alignment: .leading, spacing: NotchOrcaSupport.groupSpacing) {
            ForEach(groups) { group in
                VStack(alignment: .leading, spacing: NotchOrcaSupport.groupHeaderSpacing) {
                    groupHeader(for: group)
                    LazyVGrid(columns: columns, spacing: NotchOrcaSupport.gridRowSpacing) {
                        ForEach(group.items) { task in
                            NotchOrcaTaskCard(task: task, text: text, now: now) {
                                jump(to: task)
                            }
                        }
                    }
                }
            }
        }
        .padding(.bottom, NotchOrcaSupport.bottomPadding)
    }

    private func groupHeader(for group: NotchOrcaTaskGroup) -> some View {
        HStack(spacing: 5) {
            Circle()
                .fill(groupDotColor(group.kind))
                .frame(width: 5, height: 5)
            Text(groupTitle(group.kind))
                .font(.system(size: 10.5, weight: .semibold))
                .foregroundStyle(.secondary)
            Text("\(group.items.count)")
                .font(.system(size: 10, weight: .medium))
                .monospacedDigit()
                .foregroundStyle(.secondary.opacity(0.75))
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 2)
    }

    private func groupTitle(_ kind: NotchOrcaGroupKind) -> String {
        switch kind {
        case .attention: return text.attentionLabel
        case .running: return text.runningLabel
        case .recent: return text.recentGroupLabel
        }
    }

    private func groupDotColor(_ kind: NotchOrcaGroupKind) -> Color {
        switch kind {
        case .attention: return .orange
        case .running: return .green
        case .recent: return .secondary.opacity(0.55)
        }
    }

    private func jump(to task: NotchOrcaTask) {
        if !preview { NotchService.shared.collapse() }
        orca.jump(to: task)
    }

    private func openOrcaApp() {
        if !preview { NotchService.shared.collapse() }
        orca.openOrcaApp()
    }
}

/// Default single-column flat task row.
private struct NotchOrcaTaskRow: View {
    let task: NotchOrcaTask
    let text: NotchOrcaStrings
    let now: Date
    let onTap: () -> Void

    @State private var hovering = false

    private var dotColor: Color {
        NotchOrcaUIStyle.dotColor(for: task.state)
    }

    private var timeLabel: String? {
        NotchOrcaUIStyle.timeLabel(for: task, now: now, text: text)
    }

    private var helpText: String {
        NotchOrcaUIStyle.tooltip(for: task, now: now, text: text)
    }

    var body: some View {
        Button(action: onTap) {
            HStack(spacing: 8) {
                Circle()
                    .fill(dotColor)
                    .frame(width: 6.5, height: 6.5)
                    .padding(.leading, 2)

                VStack(alignment: .leading, spacing: 2.5) {
                    HStack(spacing: 5) {
                        if let botTag = task.sourceLabel, botTag.caseInsensitiveCompare(task.title) != .orderedSame {
                            Text(botTag)
                                .font(.system(size: 9.5, weight: .medium))
                                .foregroundStyle(.secondary)
                                .padding(.horizontal, 5)
                                .padding(.vertical, 1)
                                .background(Color.white.opacity(0.08), in: Capsule())
                                .lineLimit(1)
                                .fixedSize(horizontal: true, vertical: false)
                        }

                        Text(task.title)
                            .font(.system(size: 11.5, weight: .medium))
                            .foregroundStyle(.primary)
                            .lineLimit(1)
                            .truncationMode(.tail)

                        if let pr = task.linkedPR {
                            Text(pr.badgeText)
                                .font(.system(size: 9.5, weight: .medium))
                                .monospacedDigit()
                                .foregroundStyle(.primary.opacity(0.8))
                                .padding(.horizontal, 4.5)
                                .padding(.vertical, 1)
                                .background(Color.white.opacity(0.10), in: Capsule())
                                .lineLimit(1)
                                .fixedSize(horizontal: true, vertical: false)
                        }

                        if let badge = task.agentType {
                            Text(badge)
                                .font(.system(size: 9.5, weight: .medium))
                                .foregroundStyle(.secondary)
                                .padding(.horizontal, 4.5)
                                .padding(.vertical, 1)
                                .background(Color.white.opacity(0.06), in: Capsule())
                                .lineLimit(1)
                                .fixedSize(horizontal: true, vertical: false)
                        }
                    }

                    if !task.subtitle.isEmpty {
                        Text(task.subtitle)
                            .font(.system(size: 10.5))
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                            .truncationMode(.tail)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                HStack(spacing: 5) {
                    if let timeLabel {
                        Text(timeLabel)
                            .font(.system(size: 10, weight: .medium))
                            .monospacedDigit()
                            .foregroundStyle(task.state == .working ? Color.green.opacity(0.9) : Color.secondary)
                            .lineLimit(1)
                    }

                    NotchOrcaJumpBadge(isPrecise: task.isPreciseJump, hovering: hovering)
                }
                .fixedSize(horizontal: true, vertical: false)
            }
            .padding(.horizontal, 9)
            .padding(.vertical, 7)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(Color.white.opacity(hovering ? 0.09 : 0.04))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .strokeBorder(Color.white.opacity(hovering ? 0.14 : 0.055), lineWidth: 0.5)
            )
            .contentShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
        }
        .buttonStyle(.plain)
        .onHover { hovering = $0 }
        .help(helpText)
    }
}

/// Equal-height compact 2-column grid card (no nested expansion).
private struct NotchOrcaTaskCard: View {
    let task: NotchOrcaTask
    let text: NotchOrcaStrings
    let now: Date
    let onTap: () -> Void

    @State private var hovering = false

    private var dotColor: Color {
        NotchOrcaUIStyle.dotColor(for: task.state)
    }

    private var timeLabel: String? {
        NotchOrcaUIStyle.timeLabel(for: task, now: now, text: text)
    }

    private var helpText: String {
        NotchOrcaUIStyle.tooltip(for: task, now: now, text: text)
    }

    var body: some View {
        Button(action: onTap) {
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 5) {
                    Circle()
                        .fill(dotColor)
                        .frame(width: 6, height: 6)

                    Text(task.title)
                        .font(.system(size: 11.5, weight: .semibold))
                        .foregroundStyle(.primary)
                        .lineLimit(1)
                        .truncationMode(.tail)

                    Spacer(minLength: 2)

                    if let timeLabel {
                        Text(timeLabel)
                            .font(.system(size: 10, weight: .medium))
                            .monospacedDigit()
                            .foregroundStyle(task.state == .working ? Color.green.opacity(0.9) : Color.secondary)
                            .lineLimit(1)
                    }

                    NotchOrcaJumpBadge(isPrecise: task.isPreciseJump, hovering: hovering)
                }

                if task.hasMetadata {
                    HStack(spacing: 4) {
                        if let botTag = task.sourceLabel {
                            Text(botTag)
                                .font(.system(size: 9.5, weight: .medium))
                                .foregroundStyle(.secondary)
                                .padding(.horizontal, 5)
                                .padding(.vertical, 1)
                                .background(Color.white.opacity(0.08), in: Capsule())
                                .lineLimit(1)
                        }
                        if let pr = task.linkedPR {
                            Text(pr.badgeText)
                                .font(.system(size: 9.5, weight: .medium))
                                .monospacedDigit()
                                .foregroundStyle(.primary.opacity(0.8))
                                .padding(.horizontal, 5)
                                .padding(.vertical, 1)
                                .background(Color.white.opacity(0.10), in: Capsule())
                                .lineLimit(1)
                        }
                        if let badge = task.agentType {
                            Text(badge)
                                .font(.system(size: 9.5, weight: .medium))
                                .foregroundStyle(.secondary)
                                .padding(.horizontal, 5)
                                .padding(.vertical, 1)
                                .background(Color.white.opacity(0.06), in: Capsule())
                                .lineLimit(1)
                        }
                        Spacer(minLength: 0)
                    }
                }

                if !task.subtitle.isEmpty {
                    Text(task.subtitle)
                        .font(.system(size: 10))
                        .foregroundStyle(.secondary)
                        .lineLimit(task.hasMetadata ? 1 : 2)
                        .truncationMode(.tail)
                        .multilineTextAlignment(.leading)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }

                Spacer(minLength: 0)
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 7)
            .frame(maxWidth: .infinity, minHeight: NotchOrcaSupport.gridCardHeight, maxHeight: NotchOrcaSupport.gridCardHeight, alignment: .topLeading)
            .background(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(Color.white.opacity(hovering ? 0.09 : 0.045))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .strokeBorder(Color.white.opacity(hovering ? 0.14 : 0.06), lineWidth: 0.5)
            )
            .contentShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
        }
        .buttonStyle(.plain)
        .onHover { hovering = $0 }
        .help(helpText)
    }
}

private struct NotchOrcaJumpBadge: View {
    let isPrecise: Bool
    let hovering: Bool

    var body: some View {
        Image(systemName: isPrecise ? "arrow.up.forward" : "macwindow")
            .font(.system(size: isPrecise ? 9.5 : 9, weight: .medium))
            .foregroundStyle(.secondary.opacity(isPrecise ? (hovering ? 0.9 : 0.4) : (hovering ? 0.65 : 0.22)))
    }
}

private enum NotchOrcaUIStyle {
    static func dotColor(for state: NotchOrcaTaskState) -> Color {
        switch state {
        case .needsYou, .unread: return .orange
        case .working: return .green
        case .done: return .secondary.opacity(0.6)
        case .idle: return .secondary.opacity(0.35)
        }
    }

    static func statusText(for state: NotchOrcaTaskState, text: NotchOrcaStrings) -> String {
        switch state {
        case .working: return text.workingStatus
        case .needsYou: return text.needsYouStatus
        case .unread: return text.unreadStatus
        case .done: return text.doneStatus
        case .idle: return text.idleStatus
        }
    }

    static func timeLabel(for task: NotchOrcaTask, now: Date, text: NotchOrcaStrings) -> String? {
        if task.state == .working {
            return NotchOrcaSupport.formatWorkingDuration(since: task.workingStartedAt ?? task.lastActivityAt, now: now, text: text)
        }
        return NotchOrcaSupport.formatRelativeTime(for: task.lastActivityAt, now: now, text: text)
    }

    static func tooltip(for task: NotchOrcaTask, now: Date, text: NotchOrcaStrings) -> String {
        var parts: [String] = [statusText(for: task.state, text: text)]
        let exactTimestamp = task.state == .working ? (task.workingStartedAt ?? task.lastActivityAt) : task.lastActivityAt
        if let exact = NotchOrcaSupport.formatExactTime(exactTimestamp, now: now) {
            parts.append(exact)
        }
        if !task.tooltipDetail.isEmpty {
            parts.append(task.tooltipDetail)
        }
        if !task.subtitle.isEmpty {
            parts.append(task.subtitle)
        }
        parts.append(task.isPreciseJump ? text.jumpHint : text.folderJumpHint)
        return parts.joined(separator: " · ")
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
                        if let elapsed = summary.compactElapsedText, !elapsed.isEmpty {
                            Text("\(summary.workingCount) · \(elapsed)")
                                .font(.system(size: textSize, weight: .medium))
                                .monospacedDigit()
                                .foregroundStyle(.white.opacity(0.92))
                        } else {
                            Text("\(summary.workingCount)")
                                .font(.system(size: textSize, weight: .medium))
                                .monospacedDigit()
                                .foregroundStyle(.white.opacity(0.92))
                        }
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
                if let elapsed = summary.compactElapsedText, !elapsed.isEmpty {
                    Text("\(summary.workingCount) · \(elapsed)")
                        .font(Font(NotchCapsuleLayout.levelFont as CTFont))
                        .monospacedDigit()
                        .foregroundStyle(.white.opacity(0.92))
                } else {
                    Text("\(summary.workingCount)")
                        .font(Font(NotchCapsuleLayout.levelFont as CTFont))
                        .monospacedDigit()
                        .foregroundStyle(.white.opacity(0.92))
                }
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
        .lineLimit(1)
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

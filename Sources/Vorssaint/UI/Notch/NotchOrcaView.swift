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

    private var filteredItems: [NotchOrcaWorkspaceItem] {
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
                    filter: .running,
                    dotColor: orca.snapshot.summary.workingCount > 0 ? .green : .secondary.opacity(0.4),
                    count: orca.snapshot.summary.workingCount,
                    label: text.runningLabel
                )
                filterChip(
                    filter: .attention,
                    dotColor: orca.snapshot.summary.attentionCount > 0 ? .orange : .secondary.opacity(0.4),
                    count: orca.snapshot.summary.attentionCount,
                    label: text.attentionLabel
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
                    symbol: orca.viewMode == .board ? "list.bullet" : "square.grid.2x2",
                    title: orca.viewMode == .board ? text.switchToListView : text.switchToBoardView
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
                            if orca.viewMode == .board {
                                boardContent(now: timeline.date)
                            } else {
                                listContent(now: timeline.date)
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

    private func boardContent(now: Date) -> some View {
        let groups = NotchOrcaSupport.groupItems(filteredItems)
        let columns = [
            GridItem(.flexible(), spacing: 6, alignment: .top),
            GridItem(.flexible(), spacing: 6, alignment: .top)
        ]

        return VStack(alignment: .leading, spacing: 10) {
            ForEach(groups) { group in
                VStack(alignment: .leading, spacing: 5) {
                    groupHeader(for: group)
                    LazyVGrid(columns: columns, spacing: 6) {
                        ForEach(group.items) { item in
                            NotchOrcaTaskCard(
                                item: item,
                                text: text,
                                now: now,
                                isExpanded: orca.expandedWorkspaceIDs.contains(item.id),
                                onToggleExpand: { toggleExpanded(item.id) },
                                onTapWorkspace: { jump(to: item) },
                                onTapAgent: { agent in jump(to: agent, in: item) }
                            )
                        }
                    }
                }
            }
        }
        .padding(.bottom, 4)
    }

    private func listContent(now: Date) -> some View {
        LazyVStack(spacing: 4) {
            ForEach(filteredItems) { item in
                NotchOrcaTaskRow(
                    item: item,
                    text: text,
                    now: now,
                    isExpanded: orca.expandedWorkspaceIDs.contains(item.id),
                    onToggleExpand: { toggleExpanded(item.id) },
                    onTapWorkspace: { jump(to: item) },
                    onTapAgent: { agent in jump(to: agent, in: item) }
                )
            }
        }
        .padding(.bottom, 4)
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
        case .running: return text.runningLabel
        case .attention: return text.attentionLabel
        case .recent: return text.recentGroupLabel
        }
    }

    private func groupDotColor(_ kind: NotchOrcaGroupKind) -> Color {
        switch kind {
        case .running: return .green
        case .attention: return .orange
        case .recent: return .secondary.opacity(0.55)
        }
    }

    private func toggleExpanded(_ id: String) {
        orca.toggleWorkspaceExpanded(id)
    }

    private func jump(to item: NotchOrcaWorkspaceItem) {
        if !preview { NotchService.shared.collapse() }
        orca.jump(to: item)
    }

    private func jump(to agent: NotchOrcaAgent, in item: NotchOrcaWorkspaceItem) {
        if !preview { NotchService.shared.collapse() }
        orca.jump(to: agent, in: item)
    }

    private func openOrcaApp() {
        if !preview { NotchService.shared.collapse() }
        orca.openOrcaApp()
    }
}

private struct NotchOrcaTaskCard: View {
    let item: NotchOrcaWorkspaceItem
    let text: NotchOrcaStrings
    let now: Date
    let isExpanded: Bool
    let onToggleExpand: () -> Void
    let onTapWorkspace: () -> Void
    let onTapAgent: (NotchOrcaAgent) -> Void

    @State private var hovering = false

    private var dotColor: Color {
        NotchOrcaUIStyle.dotColor(for: item.effectiveState)
    }

    private var timeLabel: String? {
        NotchOrcaUIStyle.timeLabel(for: item, now: now, text: text)
    }

    private var helpText: String {
        NotchOrcaUIStyle.tooltip(for: item, now: now, text: text)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            HStack(alignment: .top, spacing: 6) {
                Button(action: onTapWorkspace) {
                    VStack(alignment: .leading, spacing: 4) {
                        HStack(spacing: 5) {
                            Circle()
                                .fill(dotColor)
                                .frame(width: 6.5, height: 6.5)

                            Text(item.headlineTitle)
                                .font(.system(size: 11.5, weight: .semibold))
                                .foregroundStyle(.primary)
                                .lineLimit(1)
                                .truncationMode(.tail)

                            Spacer(minLength: 2)

                            if let timeLabel {
                                Text(timeLabel)
                                    .font(.system(size: 10, weight: .medium))
                                    .monospacedDigit()
                                    .foregroundStyle(item.effectiveState == .working ? Color.green.opacity(0.9) : Color.secondary)
                                    .lineLimit(1)
                            }
                        }

                        metadataRow

                        if !item.subtitleText.isEmpty {
                            Text(item.subtitleText)
                                .font(.system(size: 10.5))
                                .foregroundStyle(.secondary)
                                .lineLimit(2)
                                .truncationMode(.tail)
                                .multilineTextAlignment(.leading)
                                .frame(maxWidth: .infinity, alignment: .leading)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .help(helpText)

                if item.agents.count > 1 {
                    NotchOrcaSessionsToggle(
                        count: item.agents.count,
                        isExpanded: isExpanded,
                        text: text,
                        action: onToggleExpand
                    )
                }
            }

            if isExpanded && item.agents.count > 1 {
                Divider()
                    .overlay(Color.white.opacity(0.08))
                VStack(spacing: 3) {
                    ForEach(item.sortedAgents) { agent in
                        NotchOrcaSubsessionRow(agent: agent, item: item, text: text, now: now) {
                            onTapAgent(agent)
                        }
                    }
                }
            }
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 7)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .fill(Color.white.opacity(hovering ? 0.09 : 0.045))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .strokeBorder(Color.white.opacity(hovering ? 0.14 : 0.06), lineWidth: 0.5)
        )
        .onHover { hovering = $0 }
    }

    @ViewBuilder private var metadataRow: some View {
        let hasBranch = item.cleanBranch != nil
        let hasPR = item.linkedPR != nil
        let hasBadge = item.agentBadge != nil
        if hasBranch || hasPR || hasBadge {
            HStack(spacing: 4) {
                if let branch = item.cleanBranch {
                    HStack(spacing: 2.5) {
                        Image(systemName: "arrow.triangle.branch")
                            .font(.system(size: 8, weight: .medium))
                        Text(branch)
                            .lineLimit(1)
                            .truncationMode(.middle)
                    }
                    .font(.system(size: 9.5, weight: .medium))
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 5)
                    .padding(.vertical, 1.5)
                    .background(Color.white.opacity(0.07), in: Capsule())
                }

                if let pr = item.linkedPR {
                    Text(pr.badgeText)
                        .font(.system(size: 9.5, weight: .medium))
                        .monospacedDigit()
                        .foregroundStyle(.primary.opacity(0.8))
                        .padding(.horizontal, 5)
                        .padding(.vertical, 1.5)
                        .background(Color.white.opacity(0.10), in: Capsule())
                        .lineLimit(1)
                }

                if let badge = item.agentBadge {
                    Text(badge)
                        .font(.system(size: 9.5, weight: .medium))
                        .foregroundStyle(.secondary)
                        .padding(.horizontal, 5)
                        .padding(.vertical, 1.5)
                        .background(Color.white.opacity(0.06), in: Capsule())
                        .lineLimit(1)
                }

                Spacer(minLength: 0)
            }
        }
    }
}

private struct NotchOrcaTaskRow: View {
    let item: NotchOrcaWorkspaceItem
    let text: NotchOrcaStrings
    let now: Date
    let isExpanded: Bool
    let onToggleExpand: () -> Void
    let onTapWorkspace: () -> Void
    let onTapAgent: (NotchOrcaAgent) -> Void

    @State private var hovering = false

    private var dotColor: Color {
        NotchOrcaUIStyle.dotColor(for: item.effectiveState)
    }

    private var timeLabel: String? {
        NotchOrcaUIStyle.timeLabel(for: item, now: now, text: text)
    }

    private var helpText: String {
        NotchOrcaUIStyle.tooltip(for: item, now: now, text: text)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 6) {
                Button(action: onTapWorkspace) {
                    HStack(spacing: 7) {
                        Circle()
                            .fill(dotColor)
                            .frame(width: 6.5, height: 6.5)
                            .padding(.leading, 2)

                        VStack(alignment: .leading, spacing: 2) {
                            HStack(spacing: 5) {
                                Text(item.headlineTitle)
                                    .font(.system(size: 11.5, weight: .medium))
                                    .foregroundStyle(.primary)
                                    .lineLimit(1)
                                    .truncationMode(.tail)

                                if let branch = item.cleanBranch {
                                    Text(branch)
                                        .font(.system(size: 9.5, weight: .medium))
                                        .foregroundStyle(.secondary)
                                        .padding(.horizontal, 4.5)
                                        .padding(.vertical, 1)
                                        .background(Color.white.opacity(0.07), in: Capsule())
                                        .lineLimit(1)
                                        .truncationMode(.middle)
                                }

                                if let pr = item.linkedPR {
                                    Text(pr.badgeText)
                                        .font(.system(size: 9.5, weight: .medium))
                                        .monospacedDigit()
                                        .foregroundStyle(.primary.opacity(0.8))
                                        .padding(.horizontal, 4.5)
                                        .padding(.vertical, 1)
                                        .background(Color.white.opacity(0.10), in: Capsule())
                                        .lineLimit(1)
                                }

                                if let badge = item.agentBadge {
                                    Text(badge)
                                        .font(.system(size: 9.5, weight: .medium))
                                        .foregroundStyle(.secondary)
                                        .padding(.horizontal, 4.5)
                                        .padding(.vertical, 1)
                                        .background(Color.white.opacity(0.06), in: Capsule())
                                        .lineLimit(1)
                                }
                            }

                            if !item.subtitleText.isEmpty {
                                Text(item.subtitleText)
                                    .font(.system(size: 10.5))
                                    .foregroundStyle(.secondary)
                                    .lineLimit(1)
                                    .truncationMode(.tail)
                            }
                        }

                        Spacer(minLength: 4)

                        if let timeLabel {
                            Text(timeLabel)
                                .font(.system(size: 10, weight: .medium))
                                .monospacedDigit()
                                .foregroundStyle(item.effectiveState == .working ? Color.green.opacity(0.9) : Color.secondary)
                                .lineLimit(1)
                        }

                        Image(systemName: NotchOrcaSupport.jumpAction(for: item) == .openAppOnly ? "arrow.up.forward.app" : "arrow.up.forward")
                            .font(.system(size: 9.5, weight: .medium))
                            .foregroundStyle(.secondary.opacity(hovering ? 0.9 : 0.35))
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .help(helpText)

                if item.agents.count > 1 {
                    NotchOrcaSessionsToggle(
                        count: item.agents.count,
                        isExpanded: isExpanded,
                        text: text,
                        action: onToggleExpand
                    )
                }
            }

            if isExpanded && item.agents.count > 1 {
                Divider()
                    .overlay(Color.white.opacity(0.08))
                VStack(spacing: 3) {
                    ForEach(item.sortedAgents) { agent in
                        NotchOrcaSubsessionRow(agent: agent, item: item, text: text, now: now) {
                            onTapAgent(agent)
                        }
                    }
                }
                .padding(.leading, 12)
            }
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 6)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .fill(Color.white.opacity(hovering ? 0.09 : 0.04))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .strokeBorder(Color.white.opacity(hovering ? 0.14 : 0.05), lineWidth: 0.5)
        )
        .onHover { hovering = $0 }
    }
}

private struct NotchOrcaSessionsToggle: View {
    let count: Int
    let isExpanded: Bool
    let text: NotchOrcaStrings
    let action: () -> Void

    @State private var hovering = false

    var body: some View {
        Button(action: action) {
            HStack(spacing: 2.5) {
                Text("\(count)")
                    .font(.system(size: 9.5, weight: .semibold))
                    .monospacedDigit()
                Image(systemName: isExpanded ? "chevron.up" : "chevron.down")
                    .font(.system(size: 8, weight: .semibold))
            }
            .foregroundStyle(isExpanded || hovering ? .primary : .secondary)
            .padding(.horizontal, 5.5)
            .padding(.vertical, 3)
            .background(
                Capsule(style: .continuous)
                    .fill(Color.white.opacity(isExpanded || hovering ? 0.14 : 0.07))
            )
            .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .onHover { hovering = $0 }
        .help(isExpanded ? text.collapseSessions : text.expandSessions)
    }
}

private struct NotchOrcaSubsessionRow: View {
    let agent: NotchOrcaAgent
    let item: NotchOrcaWorkspaceItem
    let text: NotchOrcaStrings
    let now: Date
    let onTap: () -> Void

    @State private var hovering = false

    private var timeLabel: String? {
        NotchOrcaUIStyle.timeLabel(for: agent, now: now, text: text)
    }

    private var helpText: String {
        NotchOrcaUIStyle.tooltip(for: agent, in: item, now: now, text: text)
    }

    private var jumpSymbol: String {
        NotchOrcaSupport.jumpAction(for: agent, in: item) == .openAppOnly ? "arrow.up.forward.app" : "arrow.up.forward"
    }

    var body: some View {
        Button(action: onTap) {
            HStack(spacing: 6) {
                Circle()
                    .fill(NotchOrcaUIStyle.dotColor(for: agent.effectiveState))
                    .frame(width: 5.5, height: 5.5)

                VStack(alignment: .leading, spacing: 1.5) {
                    HStack(spacing: 4) {
                        Text(agent.sessionTitle)
                            .font(.system(size: 10.5, weight: .medium))
                            .foregroundStyle(.primary.opacity(0.92))
                            .lineLimit(1)
                            .truncationMode(.tail)

                        if let badge = agent.formattedAgentType, badge != agent.sessionTitle {
                            Text(badge)
                                .font(.system(size: 9, weight: .medium))
                                .foregroundStyle(.secondary)
                                .padding(.horizontal, 4)
                                .padding(.vertical, 0.5)
                                .background(Color.white.opacity(0.06), in: Capsule())
                                .lineLimit(1)
                        }
                    }

                    if !agent.sessionSubtitle.isEmpty {
                        Text(agent.sessionSubtitle)
                            .font(.system(size: 9.5))
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                            .truncationMode(.tail)
                    }
                }

                Spacer(minLength: 4)

                if let timeLabel {
                    Text(timeLabel)
                        .font(.system(size: 9.5))
                        .monospacedDigit()
                        .foregroundStyle(agent.effectiveState == .working ? Color.green.opacity(0.85) : Color.secondary)
                        .lineLimit(1)
                }

                Image(systemName: jumpSymbol)
                    .font(.system(size: 8.5, weight: .medium))
                    .foregroundStyle(.secondary.opacity(hovering ? 0.9 : 0.35))
            }
            .padding(.horizontal, 6)
            .padding(.vertical, 4)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 6, style: .continuous)
                    .fill(Color.white.opacity(hovering ? 0.10 : 0.03))
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onHover { hovering = $0 }
        .help(helpText)
    }
}

private enum NotchOrcaUIStyle {
    static func dotColor(for state: NotchOrcaTaskState) -> Color {
        switch state {
        case .working: return .green
        case .needsYou, .unread: return .orange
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

    static func timeLabel(for item: NotchOrcaWorkspaceItem, now: Date, text: NotchOrcaStrings) -> String? {
        if item.effectiveState == .working {
            return NotchOrcaSupport.formatWorkingDuration(since: item.workingStartedAt, now: now, text: text)
        }
        return NotchOrcaSupport.formatRelativeTime(for: item.effectiveActivityAt, now: now, text: text)
    }

    static func timeLabel(for agent: NotchOrcaAgent, now: Date, text: NotchOrcaStrings) -> String? {
        if agent.effectiveState == .working {
            return NotchOrcaSupport.formatWorkingDuration(since: agent.workingReferenceTime, now: now, text: text)
        }
        return NotchOrcaSupport.formatRelativeTime(for: agent.activityReferenceTime, now: now, text: text)
    }

    static func tooltip(for item: NotchOrcaWorkspaceItem, now: Date, text: NotchOrcaStrings) -> String {
        var parts: [String] = [statusText(for: item.effectiveState, text: text)]
        let exactTimestamp = item.effectiveState == .working ? item.workingStartedAt : item.effectiveActivityAt
        if let exact = NotchOrcaSupport.formatExactTime(exactTimestamp, now: now) {
            parts.append(exact)
        }
        if !item.tooltipDetail.isEmpty {
            parts.append(item.tooltipDetail)
        }
        if !item.subtitleText.isEmpty {
            parts.append(item.subtitleText)
        }
        let jumpHint = NotchOrcaSupport.jumpAction(for: item) == .openAppOnly
            ? text.folderJumpHint
            : text.jumpHint
        parts.append(jumpHint)
        return parts.joined(separator: " · ")
    }

    static func tooltip(
        for agent: NotchOrcaAgent,
        in item: NotchOrcaWorkspaceItem,
        now: Date,
        text: NotchOrcaStrings
    ) -> String {
        var parts: [String] = [statusText(for: agent.effectiveState, text: text)]
        let ts = agent.effectiveState == .working ? agent.workingReferenceTime : agent.activityReferenceTime
        if let exact = NotchOrcaSupport.formatExactTime(ts, now: now) {
            parts.append(exact)
        }
        if let badge = agent.formattedAgentType {
            parts.append(badge)
        }
        if let tool = NotchOrcaSupport.trimmed(agent.toolName), agent.effectiveState == .working {
            parts.append(tool)
        }
        if !agent.sessionSubtitle.isEmpty {
            parts.append(agent.sessionSubtitle)
        }
        let jumpHint = NotchOrcaSupport.jumpAction(for: agent, in: item) == .openAppOnly
            ? text.folderJumpHint
            : text.jumpSessionHint
        parts.append(jumpHint)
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

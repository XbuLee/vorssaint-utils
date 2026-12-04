// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Vorssaint

import CoreGraphics
import Foundation
import os

enum NotchOrcaViewMode: String, CaseIterable, Equatable {
    case board
    case list

    static func current(in defaults: UserDefaults = .standard) -> NotchOrcaViewMode {
        NotchOrcaViewMode(rawValue: defaults.string(forKey: DefaultsKey.notchOrcaViewMode) ?? "") ?? .board
    }

    static func save(_ mode: NotchOrcaViewMode, in defaults: UserDefaults = .standard) {
        defaults.set(mode.rawValue, forKey: DefaultsKey.notchOrcaViewMode)
    }
}

enum NotchOrcaTimeWindow: String, CaseIterable, Equatable, Identifiable {
    case oneHour = "1h"
    case twentyFourHours = "24h"
    case sevenDays = "7d"

    var id: String { rawValue }
    var label: String { rawValue }

    static func current(in defaults: UserDefaults = .standard) -> NotchOrcaTimeWindow {
        NotchOrcaTimeWindow(rawValue: defaults.string(forKey: DefaultsKey.notchOrcaTimeWindow) ?? "") ?? .twentyFourHours
    }

    static func save(_ window: NotchOrcaTimeWindow, in defaults: UserDefaults = .standard) {
        defaults.set(window.rawValue, forKey: DefaultsKey.notchOrcaTimeWindow)
    }
}

enum NotchOrcaFilter: String, CaseIterable, Equatable {
    case all
    case running
    case attention
}

enum NotchOrcaGroupKind: String, CaseIterable, Equatable, Identifiable {
    case running
    case attention
    case recent

    var id: String { rawValue }
}

struct NotchOrcaTaskGroup: Equatable, Identifiable {
    let kind: NotchOrcaGroupKind
    let items: [NotchOrcaWorkspaceItem]

    var id: NotchOrcaGroupKind { kind }
}

enum NotchOrcaTaskState: String, Equatable, Hashable, Comparable {
    case working
    case needsYou
    case unread
    case done
    case idle

    var priority: Int {
        switch self {
        case .working: return 0
        case .needsYou: return 1
        case .unread: return 2
        case .done: return 3
        case .idle: return 4
        }
    }

    static func < (lhs: NotchOrcaTaskState, rhs: NotchOrcaTaskState) -> Bool {
        lhs.priority < rhs.priority
    }
}

struct NotchOrcaLinkedPR: Equatable {
    let number: Int?
    let title: String?
    let state: String?
    let url: String?

    var badgeText: String {
        if let number {
            return "PR #\(number)"
        }
        return "PR"
    }
}

struct NotchOrcaAgent: Equatable, Identifiable {
    let id: String
    let state: String
    let agentType: String?
    let prompt: String?
    let taskTitle: String?
    let displayName: String?
    let conversationName: String?
    let toolName: String?
    let toolInput: String?
    let lastAssistantMessage: String?
    let address: String?
    let orcaSessionId: String?
    let paneKey: String?
    let activityStatus: String?
    let activityUnread: Bool
    let activityTitle: String?
    let stateStartedAt: TimeInterval?
    let updatedAt: TimeInterval?

    init(
        id: String,
        state: String,
        agentType: String?,
        prompt: String?,
        taskTitle: String?,
        displayName: String?,
        conversationName: String?,
        toolName: String?,
        toolInput: String? = nil,
        lastAssistantMessage: String?,
        address: String?,
        orcaSessionId: String?,
        paneKey: String? = nil,
        activityStatus: String?,
        activityUnread: Bool,
        activityTitle: String?,
        stateStartedAt: TimeInterval? = nil,
        updatedAt: TimeInterval?
    ) {
        self.id = id
        self.state = state
        self.agentType = agentType
        self.prompt = prompt
        self.taskTitle = taskTitle
        self.displayName = displayName
        self.conversationName = conversationName
        self.toolName = toolName
        self.toolInput = toolInput
        self.lastAssistantMessage = lastAssistantMessage
        self.address = address
        self.orcaSessionId = orcaSessionId
        self.paneKey = paneKey
        self.activityStatus = activityStatus
        self.activityUnread = activityUnread
        self.activityTitle = activityTitle
        self.stateStartedAt = stateStartedAt
        self.updatedAt = updatedAt
    }

    var effectiveState: NotchOrcaTaskState {
        NotchOrcaSupport.classifyState(
            primary: state,
            secondary: activityStatus,
            unread: activityUnread,
            needsYouCount: 0
        )
    }

    var jumpHandle: String? {
        if let address = NotchOrcaSupport.trimmed(address) {
            return address
        }
        if let sessionId = NotchOrcaSupport.trimmed(orcaSessionId) {
            return sessionId.hasPrefix("orca_session_id:") ? sessionId : "orca_session_id:\(sessionId)"
        }
        if let paneKey = NotchOrcaSupport.trimmed(paneKey) {
            return paneKey
        }
        return nil
    }

    var formattedAgentType: String? {
        guard let raw = NotchOrcaSupport.trimmed(agentType) else { return nil }
        switch raw.lowercased() {
        case "claude", "claude-code", "claudecode": return "Claude"
        case "codex": return "Codex"
        case "antigravity", "agy": return "Antigravity"
        case "gemini": return "Gemini"
        case "opencode": return "OpenCode"
        case "cursor": return "Cursor"
        default: return raw
        }
    }

    var sessionTitle: String {
        NotchOrcaSupport.condensed(displayName, limit: 64)
            ?? NotchOrcaSupport.condensed(taskTitle, limit: 64)
            ?? NotchOrcaSupport.condensed(conversationName, limit: 64)
            ?? NotchOrcaSupport.condensed(activityTitle, limit: 64)
            ?? formattedAgentType
            ?? id
    }

    var sessionSubtitle: String {
        let reply = NotchOrcaSupport.condensed(lastAssistantMessage, limit: 96)
        let input = NotchOrcaSupport.condensed(toolInput, limit: 72)
        let promptSummary = NotchOrcaSupport.condensed(prompt, limit: 96)
        if effectiveState == .working, let tool = NotchOrcaSupport.trimmed(toolName) {
            if let detail = reply ?? input, !detail.isEmpty {
                return "\(tool) · \(detail)"
            }
            return tool
        }
        if let reply, !reply.isEmpty {
            return reply
        }
        if let promptSummary, promptSummary != sessionTitle {
            return promptSummary
        }
        return ""
    }

    var workingReferenceTime: TimeInterval? {
        stateStartedAt ?? updatedAt
    }

    var activityReferenceTime: TimeInterval? {
        updatedAt ?? stateStartedAt
    }
}

struct NotchOrcaWorkspaceItem: Equatable, Identifiable {
    let id: String
    let worktreeId: String
    let workspaceKind: String
    let displayName: String
    let repo: String?
    let branch: String?
    let bot: String?
    let status: String
    let sidebarStatus: String?
    let unread: Bool
    let needsYouCount: Int
    let lastActivityAt: TimeInterval?
    let createdAt: TimeInterval?
    let lastOutputAt: TimeInterval?
    let linkedPR: NotchOrcaLinkedPR?
    let agents: [NotchOrcaAgent]

    init(
        id: String,
        worktreeId: String,
        workspaceKind: String,
        displayName: String,
        repo: String?,
        branch: String?,
        bot: String?,
        status: String,
        sidebarStatus: String?,
        unread: Bool,
        needsYouCount: Int,
        lastActivityAt: TimeInterval?,
        createdAt: TimeInterval? = nil,
        lastOutputAt: TimeInterval? = nil,
        linkedPR: NotchOrcaLinkedPR? = nil,
        agents: [NotchOrcaAgent]
    ) {
        self.id = id
        self.worktreeId = worktreeId
        self.workspaceKind = workspaceKind
        self.displayName = displayName
        self.repo = repo
        self.branch = branch
        self.bot = bot
        self.status = status
        self.sidebarStatus = sidebarStatus
        self.unread = unread
        self.needsYouCount = needsYouCount
        self.lastActivityAt = lastActivityAt
        self.createdAt = createdAt
        self.lastOutputAt = lastOutputAt
        self.linkedPR = linkedPR
        self.agents = agents
    }

    var isFolderWorkspace: Bool {
        workspaceKind.lowercased() == "folder-workspace"
    }

    var sortedAgents: [NotchOrcaAgent] {
        agents.sorted { lhs, rhs in
            if lhs.effectiveState != rhs.effectiveState {
                return lhs.effectiveState < rhs.effectiveState
            }
            let lTime = lhs.activityReferenceTime ?? -1
            let rTime = rhs.activityReferenceTime ?? -1
            if lTime != rTime { return lTime > rTime }
            return lhs.id < rhs.id
        }
    }

    var primaryAgent: NotchOrcaAgent? {
        sortedAgents.first
    }

    var workingAgentCount: Int {
        agents.filter { $0.effectiveState == .working }.count
    }

    var effectiveState: NotchOrcaTaskState {
        let workspaceState = NotchOrcaSupport.classifyState(
            primary: status,
            secondary: sidebarStatus,
            unread: unread,
            needsYouCount: needsYouCount
        )
        if let agentState = primaryAgent?.effectiveState {
            return min(workspaceState, agentState)
        }
        return workspaceState
    }

    var needsAttention: Bool {
        effectiveState == .needsYou
            || effectiveState == .unread
            || needsYouCount > 0
            || unread
            || agents.contains { $0.activityUnread || $0.effectiveState == .needsYou }
    }

    var headlineTitle: String {
        let baseTitle = NotchOrcaSupport.trimmed(displayName)
            ?? NotchOrcaSupport.trimmed(bot)
            ?? NotchOrcaSupport.trimmed(repo)
            ?? worktreeId
        guard !isFolderWorkspace,
              let cleanDisplay = NotchOrcaSupport.trimmed(displayName),
              let cleanRepo = NotchOrcaSupport.trimmed(repo),
              !cleanDisplay.localizedCaseInsensitiveContains(cleanRepo) else {
            return baseTitle
        }
        return "\(cleanRepo) · \(cleanDisplay)"
    }

    var agentBadge: String? {
        primaryAgent?.formattedAgentType
    }

    var jumpHandle: String? {
        if let handle = primaryAgent?.jumpHandle {
            return handle
        }
        return sortedAgents.compactMap(\.jumpHandle).first
    }

    var cleanBranch: String? {
        guard let raw = NotchOrcaSupport.trimmed(branch) else { return nil }
        if raw.hasPrefix("refs/heads/") {
            return String(raw.dropFirst("refs/heads/".count))
        }
        return raw
    }

    var workingStartedAt: TimeInterval? {
        let workingStarts = agents
            .filter { $0.effectiveState == .working }
            .compactMap(\.workingReferenceTime)
        if let earliest = workingStarts.min() {
            return earliest
        }
        return primaryAgent?.workingReferenceTime ?? lastActivityAt ?? lastOutputAt ?? createdAt
    }

    var effectiveActivityAt: TimeInterval? {
        lastActivityAt ?? lastOutputAt ?? primaryAgent?.activityReferenceTime ?? createdAt
    }

    var subtitleText: String {
        if let agent = primaryAgent {
            let summary = NotchOrcaSupport.condensed(agent.taskTitle)
                ?? NotchOrcaSupport.condensed(agent.activityTitle)
                ?? NotchOrcaSupport.condensed(agent.lastAssistantMessage)
                ?? NotchOrcaSupport.condensed(agent.prompt)
            if agent.effectiveState == .working, let tool = NotchOrcaSupport.trimmed(agent.toolName) {
                if let summary, !summary.isEmpty {
                    return "\(tool) · \(summary)"
                }
                return tool
            }
            if let summary, !summary.isEmpty {
                return summary
            }
        }
        if let branch = cleanBranch, let repo = NotchOrcaSupport.trimmed(repo), repo != headlineTitle {
            return "\(repo) · \(branch)"
        }
        return cleanBranch ?? NotchOrcaSupport.trimmed(repo) ?? ""
    }

    var tooltipDetail: String {
        var parts: [String] = []
        if let repo = NotchOrcaSupport.trimmed(repo), !repo.isEmpty {
            parts.append(repo)
        }
        if let branch = cleanBranch, !branch.isEmpty {
            parts.append(branch)
        }
        if let pr = linkedPR {
            parts.append(pr.badgeText)
        }
        if let badge = agentBadge {
            parts.append(badge)
        }
        if let tool = NotchOrcaSupport.trimmed(primaryAgent?.toolName), effectiveState == .working {
            parts.append(tool)
        }
        if workingAgentCount > 1 {
            parts.append("\(workingAgentCount) active")
        }
        return parts.joined(separator: " · ")
    }
}

struct NotchOrcaSummary: Equatable {
    let workingCount: Int
    let attentionCount: Int
    let totalActiveCount: Int
    let compactElapsedText: String?

    init(
        workingCount: Int,
        attentionCount: Int,
        totalActiveCount: Int,
        compactElapsedText: String? = nil
    ) {
        self.workingCount = workingCount
        self.attentionCount = attentionCount
        self.totalActiveCount = totalActiveCount
        self.compactElapsedText = compactElapsedText
    }

    static let empty = NotchOrcaSummary(
        workingCount: 0,
        attentionCount: 0,
        totalActiveCount: 0,
        compactElapsedText: nil
    )

    var showsCompactActivity: Bool {
        workingCount > 0 || attentionCount > 0
    }

    var compactReading: String {
        if workingCount > 0 {
            let base: String
            if let elapsed = compactElapsedText, !elapsed.isEmpty {
                base = "\(workingCount) · \(elapsed)"
            } else {
                base = "\(workingCount)"
            }
            if attentionCount > 0 {
                return "\(base) · \(attentionCount)"
            }
            return base
        }
        if attentionCount > 0 {
            return "\(attentionCount)"
        }
        return ""
    }
}

struct NotchOrcaSnapshot: Equatable {
    enum ConnectionState: Equatable {
        case loading
        case connected
        case cliUnavailable
        case failed(String)
    }

    let connection: ConnectionState
    let items: [NotchOrcaWorkspaceItem]
    let summary: NotchOrcaSummary
    let cliPath: String?
    let updatedAt: Date?

    static let initial = NotchOrcaSnapshot(
        connection: .loading,
        items: [],
        summary: .empty,
        cliPath: nil,
        updatedAt: nil
    )
}

struct NotchOrcaLayoutKey: Equatable {
    struct ItemSignature: Equatable {
        let id: String
        let effectiveState: NotchOrcaTaskState
        let needsAttention: Bool
        let hasMetadata: Bool
        let subtitle: String
        let subsessionSubtitles: [String]
    }

    let connection: NotchOrcaSnapshot.ConnectionState
    let viewMode: NotchOrcaViewMode
    let filter: NotchOrcaFilter
    let expandedWorkspaceIDs: Set<String>
    let items: [ItemSignature]

    init(
        snapshot: NotchOrcaSnapshot,
        filter: NotchOrcaFilter,
        viewMode: NotchOrcaViewMode,
        expandedWorkspaceIDs: Set<String>
    ) {
        self.connection = snapshot.connection
        self.viewMode = viewMode
        self.filter = filter
        let filtered = NotchOrcaSupport.filterItems(snapshot.items, by: filter)
        let visibleIDs = Set(filtered.map(\.id))
        let visibleExpanded = expandedWorkspaceIDs.intersection(visibleIDs)
        self.expandedWorkspaceIDs = visibleExpanded
        self.items = filtered.map { item in
            let isExpanded = visibleExpanded.contains(item.id) && item.agents.count > 1
            return ItemSignature(
                id: item.id,
                effectiveState: item.effectiveState,
                needsAttention: item.needsAttention,
                hasMetadata: item.cleanBranch != nil || item.linkedPR != nil || item.agentBadge != nil,
                subtitle: item.subtitleText,
                subsessionSubtitles: isExpanded ? item.sortedAgents.map(\.sessionSubtitle) : []
            )
        }
    }
}

enum NotchOrcaJumpAction: Equatable {
    case terminalSwitch(handle: String)
    case worktreeActivate(worktreeId: String)
    case openAppOnly
}

enum NotchOrcaParseError: Error, Equatable {
    case invalidJSON
    case commandError(String)
    case missingWorktrees
}

enum NotchOrcaSupport {
    private static let log = Logger(subsystem: Bundle.main.bundleIdentifier ?? "vorssaint",
                                    category: "NotchOrca")

    static let activePollingInterval: TimeInterval = 3
    static let idlePollingInterval: TimeInterval = 15
    static let stripWingRange: ClosedRange<CGFloat> = 44...136

    // Layout metrics matching NotchOrcaView for adaptive island height calculation.
    static let headerBarHeight: CGFloat = 26
    static let headerSpacing: CGFloat = 8
    static let failedEmptyHeight: CGFloat = 156
    static let groupHeaderHeight: CGFloat = 14
    static let groupHeaderSpacing: CGFloat = 5
    static let groupSpacing: CGFloat = 10
    static let boardRowSpacing: CGFloat = 6
    static let listRowSpacing: CGFloat = 4
    static let bottomPadding: CGFloat = 4

    static func contentHeight(
        snapshot: NotchOrcaSnapshot,
        filter: NotchOrcaFilter,
        viewMode: NotchOrcaViewMode,
        expandedWorkspaceIDs: Set<String>
    ) -> CGFloat {
        switch snapshot.connection {
        case .loading where snapshot.items.isEmpty:
            return 0
        case .cliUnavailable:
            return 0
        case .failed where snapshot.items.isEmpty:
            return failedEmptyHeight
        default:
            guard !snapshot.items.isEmpty else { return 0 }
            let filtered = filterItems(snapshot.items, by: filter)
            guard !filtered.isEmpty else { return 0 }
            let bodyHeight: CGFloat
            switch viewMode {
            case .board:
                bodyHeight = boardBodyHeight(items: filtered, expandedWorkspaceIDs: expandedWorkspaceIDs)
            case .list:
                bodyHeight = listBodyHeight(items: filtered, expandedWorkspaceIDs: expandedWorkspaceIDs)
            }
            return ceil(headerBarHeight + headerSpacing + bodyHeight)
        }
    }

    private static func boardBodyHeight(
        items: [NotchOrcaWorkspaceItem],
        expandedWorkspaceIDs: Set<String>
    ) -> CGFloat {
        let groups = groupItems(items)
        guard !groups.isEmpty else { return 0 }
        var total: CGFloat = 0
        for (groupIndex, group) in groups.enumerated() {
            if groupIndex > 0 { total += groupSpacing }
            total += groupHeaderHeight + groupHeaderSpacing
            var rowCount = 0
            var index = 0
            while index < group.items.count {
                let left = cardHeight(
                    for: group.items[index],
                    isExpanded: expandedWorkspaceIDs.contains(group.items[index].id)
                )
                let right: CGFloat
                if index + 1 < group.items.count {
                    right = cardHeight(
                        for: group.items[index + 1],
                        isExpanded: expandedWorkspaceIDs.contains(group.items[index + 1].id)
                    )
                } else {
                    right = 0
                }
                if rowCount > 0 { total += boardRowSpacing }
                total += max(left, right)
                rowCount += 1
                index += 2
            }
        }
        return total + bottomPadding
    }

    private static func listBodyHeight(
        items: [NotchOrcaWorkspaceItem],
        expandedWorkspaceIDs: Set<String>
    ) -> CGFloat {
        guard !items.isEmpty else { return 0 }
        var total: CGFloat = 0
        for (index, item) in items.enumerated() {
            if index > 0 { total += listRowSpacing }
            total += rowHeight(for: item, isExpanded: expandedWorkspaceIDs.contains(item.id))
        }
        return total + bottomPadding
    }

    private static func cardHeight(for item: NotchOrcaWorkspaceItem, isExpanded: Bool) -> CGFloat {
        // Vertical padding (7 * 2) + title line (~15).
        var height: CGFloat = 14 + 15
        let hasMetadata = item.cleanBranch != nil || item.linkedPR != nil || item.agentBadge != nil
        if hasMetadata {
            height += 4 + 15
        }
        if !item.subtitleText.isEmpty {
            let estimatedLines: CGFloat = item.subtitleText.count > 28 ? 2 : 1
            height += 4 + (estimatedLines * 13.5)
        }
        if isExpanded && item.agents.count > 1 {
            height += expandedSubsessionsHeight(for: item, outerSpacing: 5)
        }
        return height
    }

    private static func rowHeight(for item: NotchOrcaWorkspaceItem, isExpanded: Bool) -> CGFloat {
        // Vertical padding (6 * 2) + title/chips line (~16).
        var height: CGFloat = 12 + 16
        if !item.subtitleText.isEmpty {
            height += 2 + 13.5
        }
        if isExpanded && item.agents.count > 1 {
            height += expandedSubsessionsHeight(for: item, outerSpacing: 4)
        }
        return height
    }

    private static func expandedSubsessionsHeight(
        for item: NotchOrcaWorkspaceItem,
        outerSpacing: CGFloat
    ) -> CGFloat {
        let agents = item.sortedAgents
        guard agents.count > 1 else { return 0 }
        // outerSpacing + Divider (1) + outerSpacing
        var height: CGFloat = outerSpacing * 2 + 1
        for (index, agent) in agents.enumerated() {
            if index > 0 { height += 3 }
            // padding(.vertical, 4) * 2 + title (13) + optional subtitle (1.5 + 12)
            height += agent.sessionSubtitle.isEmpty ? 21 : 34.5
        }
        return height
    }

    static func isEnabled(in defaults: UserDefaults = .standard) -> Bool {
        NotchSupport.isEnabled(in: defaults)
            && defaults.bool(forKey: DefaultsKey.notchOrcaEnabled)
            && NotchSupport.modules(in: defaults).contains(.orca)
    }

    static func pollingInterval(enabled: Bool, expanded: Bool, hasWorkingTasks: Bool) -> TimeInterval? {
        guard enabled else { return nil }
        return (expanded || hasWorkingTasks) ? activePollingInterval : idlePollingInterval
    }

    static func psArguments(for window: NotchOrcaTimeWindow) -> [String] {
        ["worktree", "ps", "--since", window.rawValue, "--json"]
    }

    static func candidateCLIPaths(environment: [String: String] = ProcessInfo.processInfo.environment) -> [String] {
        var candidates: [String] = []
        if let configured = trimmed(environment["ORCA_CLI_COMMAND"]) {
            candidates.append(configured)
        }
        candidates.append(contentsOf: [
            "/Applications/Orca.app/Contents/Resources/bin/orca",
            "/opt/homebrew/bin/orca",
            "/usr/local/bin/orca"
        ])
        if let pathValue = environment["PATH"] {
            for entry in pathValue.split(separator: ":") {
                let dir = String(entry).trimmingCharacters(in: .whitespacesAndNewlines)
                guard !dir.isEmpty else { continue }
                let normalized = dir.hasSuffix("/") ? String(dir.dropLast()) : dir
                candidates.append("\(normalized)/orca")
            }
        }
        var seen = Set<String>()
        return candidates.filter { seen.insert($0).inserted }
    }

    static func isTerminalHandle(_ handle: String?) -> Bool {
        guard let clean = trimmed(handle) else { return false }
        return !clean.lowercased().hasPrefix("orca_session_id:")
    }

    static func fallbackWorktreeId(for item: NotchOrcaWorkspaceItem) -> String? {
        guard !item.isFolderWorkspace, let worktreeId = trimmed(item.worktreeId) else { return nil }
        return worktreeId
    }

    static func jumpAction(for item: NotchOrcaWorkspaceItem) -> NotchOrcaJumpAction {
        if let handle = item.jumpHandle, isTerminalHandle(handle) {
            return .terminalSwitch(handle: handle)
        }
        if let worktreeId = fallbackWorktreeId(for: item) {
            return .worktreeActivate(worktreeId: worktreeId)
        }
        return .openAppOnly
    }

    static func jumpAction(for agent: NotchOrcaAgent, in item: NotchOrcaWorkspaceItem) -> NotchOrcaJumpAction {
        if let handle = agent.jumpHandle, isTerminalHandle(handle) {
            return .terminalSwitch(handle: handle)
        }
        if let worktreeId = fallbackWorktreeId(for: item) {
            return .worktreeActivate(worktreeId: worktreeId)
        }
        return .openAppOnly
    }

    static func cliArguments(for action: NotchOrcaJumpAction) -> [String] {
        switch action {
        case .terminalSwitch(let handle):
            return ["terminal", "switch", "--terminal", handle]
        case .worktreeActivate(let worktreeId):
            return ["worktree", "activate", "--worktree", "id:\(worktreeId)"]
        case .openAppOnly:
            return []
        }
    }

    static func summarize(_ items: [NotchOrcaWorkspaceItem], now: Date = Date()) -> NotchOrcaSummary {
        let workingItems = items.filter { $0.effectiveState == .working }
        let attention = items.filter { $0.needsAttention }.count
        let earliestWorkingStart = workingItems.compactMap(\.workingStartedAt).min()
        let compactElapsed = workingItems.isEmpty
            ? nil
            : formatCompactElapsed(since: earliestWorkingStart, now: now)
        return NotchOrcaSummary(
            workingCount: workingItems.count,
            attentionCount: attention,
            totalActiveCount: items.count,
            compactElapsedText: compactElapsed
        )
    }

    static func filterItems(_ items: [NotchOrcaWorkspaceItem], by filter: NotchOrcaFilter) -> [NotchOrcaWorkspaceItem] {
        switch filter {
        case .all:
            return items
        case .running:
            return items.filter { $0.effectiveState == .working }
        case .attention:
            return items.filter { $0.needsAttention }
        }
    }

    static func groupItems(_ items: [NotchOrcaWorkspaceItem]) -> [NotchOrcaTaskGroup] {
        let sorted = sortItems(items)
        let running = sorted.filter { $0.effectiveState == .working }
        let attention = sorted.filter { $0.effectiveState != .working && $0.needsAttention }
        let recent = sorted.filter { $0.effectiveState != .working && !$0.needsAttention }

        var groups: [NotchOrcaTaskGroup] = []
        if !running.isEmpty {
            groups.append(NotchOrcaTaskGroup(kind: .running, items: running))
        }
        if !attention.isEmpty {
            groups.append(NotchOrcaTaskGroup(kind: .attention, items: attention))
        }
        if !recent.isEmpty {
            groups.append(NotchOrcaTaskGroup(kind: .recent, items: recent))
        }
        return groups
    }

    static func sortItems(_ items: [NotchOrcaWorkspaceItem]) -> [NotchOrcaWorkspaceItem] {
        items.sorted { lhs, rhs in
            if lhs.effectiveState != rhs.effectiveState {
                return lhs.effectiveState < rhs.effectiveState
            }
            if lhs.needsAttention != rhs.needsAttention {
                return lhs.needsAttention && !rhs.needsAttention
            }
            let lTime = lhs.effectiveActivityAt ?? -1
            let rTime = rhs.effectiveActivityAt ?? -1
            if lTime != rTime { return lTime > rTime }
            let nameOrder = lhs.headlineTitle.localizedCaseInsensitiveCompare(rhs.headlineTitle)
            if nameOrder != .orderedSame { return nameOrder == .orderedAscending }
            return lhs.id < rhs.id
        }
    }

    static func normalizeTimestampSeconds(_ raw: Double) -> TimeInterval? {
        guard raw.isFinite, raw > 0 else { return nil }
        // Orca emits millisecond Unix timestamps (e.g. 1796371869014).
        if raw >= 100_000_000_000 {
            return raw / 1000.0
        }
        return raw
    }

    static func parseTimestamp(_ value: Any?, field: String? = nil) -> TimeInterval? {
        guard let value, !(value is NSNull) else { return nil }
        if let number = value as? NSNumber {
            // Reject booleans bridged as NSNumber.
            if CFGetTypeID(number) == CFBooleanGetTypeID() {
                logInvalidTimestamp(value, field: field)
                return nil
            }
            if let seconds = normalizeTimestampSeconds(number.doubleValue) {
                return seconds
            }
            logInvalidTimestamp(value, field: field)
            return nil
        }
        if let text = value as? String {
            let clean = text.trimmingCharacters(in: .whitespacesAndNewlines)
            if clean.isEmpty { return nil }
            if let d = Double(clean), let seconds = normalizeTimestampSeconds(d) {
                return seconds
            }
            logInvalidTimestamp(value, field: field)
            return nil
        }
        logInvalidTimestamp(value, field: field)
        return nil
    }

    static func formatWorkingDuration(
        since start: TimeInterval?,
        now: Date = Date(),
        text: NotchOrcaStrings
    ) -> String? {
        guard let start else { return nil }
        let elapsed = max(0, now.timeIntervalSince1970 - start)
        if elapsed < 60 {
            return text.justNow
        }
        let totalMinutes = Int(elapsed / 60)
        if totalMinutes < 60 {
            return "\(totalMinutes)m"
        }
        let totalHours = totalMinutes / 60
        let remainingMinutes = totalMinutes % 60
        if totalHours < 24 {
            return remainingMinutes > 0 ? "\(totalHours)h \(remainingMinutes)m" : "\(totalHours)h"
        }
        let days = totalHours / 24
        let remainingHours = totalHours % 24
        return remainingHours > 0 ? "\(days)d \(remainingHours)h" : "\(days)d"
    }

    static func formatCompactElapsed(since start: TimeInterval?, now: Date = Date()) -> String? {
        guard let start else { return nil }
        let elapsed = max(0, now.timeIntervalSince1970 - start)
        if elapsed < 60 {
            return "<1m"
        }
        let totalMinutes = Int(elapsed / 60)
        if totalMinutes < 60 {
            return "\(totalMinutes)m"
        }
        let totalHours = totalMinutes / 60
        let remainingMinutes = totalMinutes % 60
        if totalHours < 24 {
            return remainingMinutes > 0 ? "\(totalHours)h \(remainingMinutes)m" : "\(totalHours)h"
        }
        let days = totalHours / 24
        return "\(days)d"
    }

    static func formatRelativeTime(
        for timestamp: TimeInterval?,
        now: Date = Date(),
        text: NotchOrcaStrings,
        calendar: Calendar = .current
    ) -> String? {
        guard let timestamp else { return nil }
        let elapsed = max(0, now.timeIntervalSince1970 - timestamp)
        if elapsed < 60 {
            return text.justNow
        }
        let minutes = Int(elapsed / 60)
        if minutes < 60 {
            return String(format: text.minutesAgoFormat, minutes)
        }
        let hours = minutes / 60
        if hours < 24 {
            return String(format: text.hoursAgoFormat, hours)
        }
        let date = Date(timeIntervalSince1970: timestamp)
        if let yesterday = calendar.date(byAdding: .day, value: -1, to: now),
           calendar.isDate(date, inSameDayAs: yesterday) || hours < 48 {
            return text.yesterday
        }
        let days = max(2, hours / 24)
        return String(format: text.daysAgoFormat, days)
    }

    static func formatExactTime(
        _ timestamp: TimeInterval?,
        now: Date = Date(),
        calendar: Calendar = .current,
        timeZone: TimeZone = .current
    ) -> String? {
        guard let timestamp else { return nil }
        let date = Date(timeIntervalSince1970: timestamp)
        var cal = calendar
        cal.timeZone = timeZone
        let formatter = DateFormatter()
        formatter.calendar = cal
        formatter.timeZone = timeZone
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = cal.isDate(date, inSameDayAs: now) ? "HH:mm" : "MM-dd HH:mm"
        return formatter.string(from: date)
    }

    static func parseWorktreesJSON(_ data: Data) -> Result<[NotchOrcaWorkspaceItem], NotchOrcaParseError> {
        guard let root = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any] else {
            return .failure(.invalidJSON)
        }
        if let ok = root["ok"] as? Bool, !ok {
            let errorDict = root["error"] as? [String: Any]
            let message = trimmed(errorDict?["message"] as? String) ?? "Orca command failed"
            return .failure(.commandError(message))
        }
        guard let result = root["result"] as? [String: Any],
              let rawWorktrees = result["worktrees"] as? [[String: Any]] else {
            return .failure(.missingWorktrees)
        }

        var items: [NotchOrcaWorkspaceItem] = []
        items.reserveCapacity(rawWorktrees.count)

        for raw in rawWorktrees {
            guard let worktreeId = trimmed(raw["worktreeId"] as? String) else { continue }
            let isArchived = (raw["isArchived"] as? Bool) ?? false
            let workspaceKind = trimmed(raw["workspaceKind"] as? String) ?? "git"
            let displayName = trimmed(raw["displayName"] as? String)
                ?? trimmed(raw["bot"] as? String)
                ?? trimmed(raw["repo"] as? String)
                ?? worktreeId
            let repo = trimmed(raw["repo"] as? String)
            let branch = trimmed(raw["branch"] as? String)
            let bot = trimmed(raw["bot"] as? String)
            let status = trimmed(raw["status"] as? String) ?? "inactive"
            let sidebarStatus = trimmed(raw["sidebarStatus"] as? String)
            let unread = (raw["unread"] as? Bool) ?? false
            let lastActivityAt = parseTimestamp(raw["lastActivityAt"], field: "worktree.lastActivityAt")
            let createdAt = parseTimestamp(raw["createdAt"], field: "worktree.createdAt")
            let lastOutputAt = parseTimestamp(raw["lastOutputAt"], field: "worktree.lastOutputAt")
            let linkedPR = parseLinkedPR(raw["linkedPR"])
            let needsYouCount = countNeedsYou(in: raw["linkedItems"] as? [[String: Any]] ?? [])
            let rawAgents = raw["agents"] as? [[String: Any]] ?? []
            let agents = rawAgents.enumerated().map { index, agentRaw in
                parseAgent(agentRaw, fallbackID: "\(worktreeId)#\(index)")
            }

            let item = NotchOrcaWorkspaceItem(
                id: worktreeId,
                worktreeId: worktreeId,
                workspaceKind: workspaceKind,
                displayName: displayName,
                repo: repo,
                branch: branch,
                bot: bot,
                status: status,
                sidebarStatus: sidebarStatus,
                unread: unread,
                needsYouCount: needsYouCount,
                lastActivityAt: lastActivityAt,
                createdAt: createdAt,
                lastOutputAt: lastOutputAt,
                linkedPR: linkedPR,
                agents: agents
            )
            if isArchived && item.effectiveState != .working && !item.needsAttention {
                continue
            }
            items.append(item)
        }

        return .success(sortItems(items))
    }

    static func classifyState(
        primary: String?,
        secondary: String?,
        unread: Bool,
        needsYouCount: Int
    ) -> NotchOrcaTaskState {
        let states = [primary, secondary].compactMap { trimmed($0)?.lowercased() }
        if states.contains(where: isWorkingKeyword) {
            return .working
        }
        if needsYouCount > 0 || states.contains(where: isNeedsYouKeyword) {
            return .needsYou
        }
        if unread {
            return .unread
        }
        if states.contains(where: isDoneKeyword) {
            return .done
        }
        return .idle
    }

    static func trimmed(_ value: String?) -> String? {
        guard let value else { return nil }
        let clean = value.trimmingCharacters(in: .whitespacesAndNewlines)
        return clean.isEmpty ? nil : clean
    }

    static func condensed(_ value: String?, limit: Int = 96) -> String? {
        guard let raw = trimmed(value) else { return nil }
        let singleLine = raw
            .components(separatedBy: .whitespacesAndNewlines)
            .filter { !$0.isEmpty }
            .joined(separator: " ")
        guard !singleLine.isEmpty else { return nil }
        if singleLine.count <= limit { return singleLine }
        return String(singleLine.prefix(max(1, limit - 1))) + "…"
    }

    private static func parseLinkedPR(_ value: Any?) -> NotchOrcaLinkedPR? {
        guard let dict = value as? [String: Any] else { return nil }
        let number: Int?
        if let n = dict["number"] as? NSNumber, CFGetTypeID(n) != CFBooleanGetTypeID() {
            number = n.intValue
        } else if let s = dict["number"] as? String, let n = Int(s.trimmingCharacters(in: .whitespacesAndNewlines)) {
            number = n
        } else {
            number = nil
        }
        let title = trimmed(dict["title"] as? String)
        let state = trimmed(dict["state"] as? String)
        let url = trimmed(dict["url"] as? String)
        if number == nil && title == nil && state == nil && url == nil {
            return nil
        }
        return NotchOrcaLinkedPR(number: number, title: title, state: state, url: url)
    }

    private static func parseAgent(_ raw: [String: Any], fallbackID: String) -> NotchOrcaAgent {
        let activity = raw["activity"] as? [String: Any]
        let mainAgent = raw["mainAgent"] as? [String: Any]
        let address = trimmed(raw["address"] as? String)
        let orcaSessionId = trimmed(raw["orcaSessionId"] as? String)
        let paneKey = trimmed(raw["paneKey"] as? String)
        let id = address ?? orcaSessionId ?? paneKey ?? fallbackID
        let state = trimmed(raw["state"] as? String)
            ?? trimmed(mainAgent?["state"] as? String)
            ?? "inactive"
        let stateStartedAt = parseTimestamp(raw["stateStartedAt"], field: "agent.stateStartedAt")
            ?? parseTimestamp(mainAgent?["stateStartedAt"], field: "agent.mainAgent.stateStartedAt")
        let updatedAt = parseTimestamp(raw["updatedAt"], field: "agent.updatedAt")
            ?? parseTimestamp(activity?["sortAt"], field: "agent.activity.sortAt")

        return NotchOrcaAgent(
            id: id,
            state: state,
            agentType: trimmed(raw["agentType"] as? String),
            prompt: trimmed(raw["prompt"] as? String),
            taskTitle: trimmed(raw["taskTitle"] as? String),
            displayName: trimmed(raw["displayName"] as? String),
            conversationName: trimmed(raw["conversationName"] as? String),
            toolName: trimmed(raw["toolName"] as? String),
            toolInput: trimmed(raw["toolInput"] as? String),
            lastAssistantMessage: trimmed(raw["lastAssistantMessage"] as? String),
            address: address,
            orcaSessionId: orcaSessionId,
            paneKey: paneKey,
            activityStatus: trimmed(activity?["status"] as? String),
            activityUnread: (activity?["unread"] as? Bool) ?? false,
            activityTitle: trimmed(activity?["title"] as? String),
            stateStartedAt: stateStartedAt,
            updatedAt: updatedAt
        )
    }

    private static func logInvalidTimestamp(_ value: Any, field: String?) {
        let label = field ?? "timestamp"
        log.warning("Ignored invalid Orca \(label, privacy: .public): \(String(describing: value), privacy: .public)")
    }

    private static func countNeedsYou(in linkedItems: [[String: Any]]) -> Int {
        linkedItems.reduce(into: 0) { count, item in
            if (item["needsYou"] as? Bool) == true || (item["needs_you"] as? Bool) == true {
                count += 1
                return
            }
            let status = trimmed(item["status"] as? String)?.lowercased()
            let state = trimmed(item["state"] as? String)?.lowercased()
            if let s = status, isNeedsYouKeyword(s) {
                count += 1
            } else if let s = state, isNeedsYouKeyword(s) {
                count += 1
            }
        }
    }

    private static func isWorkingKeyword(_ value: String) -> Bool {
        switch value {
        case "working", "running", "in_progress", "in-progress", "active", "thinking", "streaming":
            return true
        default:
            return false
        }
    }

    private static func isNeedsYouKeyword(_ value: String) -> Bool {
        switch value {
        case "needs-you", "needs_you", "needsyou", "waiting", "waiting_for_input",
             "waiting-for-input", "approval", "permission", "blocked", "attention", "question":
            return true
        default:
            return false
        }
    }

    private static func isDoneKeyword(_ value: String) -> Bool {
        switch value {
        case "done", "completed", "complete", "finished", "success", "succeeded":
            return true
        default:
            return false
        }
    }
}

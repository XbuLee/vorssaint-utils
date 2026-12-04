// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Vorssaint

import CoreGraphics
import Foundation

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

struct NotchOrcaAgent: Equatable, Identifiable {
    let id: String
    let state: String
    let agentType: String?
    let prompt: String?
    let taskTitle: String?
    let displayName: String?
    let conversationName: String?
    let toolName: String?
    let lastAssistantMessage: String?
    let address: String?
    let orcaSessionId: String?
    let activityStatus: String?
    let activityUnread: Bool
    let activityTitle: String?
    let updatedAt: TimeInterval?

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
    let agents: [NotchOrcaAgent]

    var isFolderWorkspace: Bool {
        workspaceKind.lowercased() == "folder-workspace"
    }

    var primaryAgent: NotchOrcaAgent? {
        agents.sorted { lhs, rhs in
            if lhs.effectiveState != rhs.effectiveState {
                return lhs.effectiveState < rhs.effectiveState
            }
            let lTime = lhs.updatedAt ?? -1
            let rTime = rhs.updatedAt ?? -1
            if lTime != rTime { return lTime > rTime }
            return lhs.id < rhs.id
        }.first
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
        NotchOrcaSupport.trimmed(displayName)
            ?? NotchOrcaSupport.trimmed(bot)
            ?? NotchOrcaSupport.trimmed(repo)
            ?? worktreeId
    }

    var agentBadge: String? {
        primaryAgent?.formattedAgentType
    }

    var jumpHandle: String? {
        if let handle = primaryAgent?.jumpHandle {
            return handle
        }
        return agents.compactMap(\.jumpHandle).first
    }

    var cleanBranch: String? {
        guard let raw = NotchOrcaSupport.trimmed(branch) else { return nil }
        if raw.hasPrefix("refs/heads/") {
            return String(raw.dropFirst("refs/heads/".count))
        }
        return raw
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
        if let badge = agentBadge {
            parts.append(badge)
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

    static let empty = NotchOrcaSummary(workingCount: 0, attentionCount: 0, totalActiveCount: 0)

    var showsCompactActivity: Bool {
        workingCount > 0 || attentionCount > 0
    }

    var compactReading: String {
        if workingCount > 0 && attentionCount > 0 {
            return "\(workingCount)·\(attentionCount)"
        }
        if workingCount > 0 {
            return "\(workingCount)"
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
    static let activePollingInterval: TimeInterval = 3
    static let idlePollingInterval: TimeInterval = 15
    static let stripWingRange: ClosedRange<CGFloat> = 44...108

    static func isEnabled(in defaults: UserDefaults = .standard) -> Bool {
        NotchSupport.isEnabled(in: defaults)
            && defaults.bool(forKey: DefaultsKey.notchOrcaEnabled)
            && NotchSupport.modules(in: defaults).contains(.orca)
    }

    static func pollingInterval(enabled: Bool, expanded: Bool, hasWorkingTasks: Bool) -> TimeInterval? {
        guard enabled else { return nil }
        return (expanded || hasWorkingTasks) ? activePollingInterval : idlePollingInterval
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

    static func jumpAction(for item: NotchOrcaWorkspaceItem) -> NotchOrcaJumpAction {
        if let handle = item.jumpHandle, !handle.isEmpty {
            return .terminalSwitch(handle: handle)
        }
        if !item.isFolderWorkspace, !item.worktreeId.isEmpty {
            return .worktreeActivate(worktreeId: item.worktreeId)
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

    static func summarize(_ items: [NotchOrcaWorkspaceItem]) -> NotchOrcaSummary {
        let working = items.filter { $0.effectiveState == .working }.count
        let attention = items.filter { $0.needsAttention }.count
        return NotchOrcaSummary(
            workingCount: working,
            attentionCount: attention,
            totalActiveCount: items.count
        )
    }

    static func sortItems(_ items: [NotchOrcaWorkspaceItem]) -> [NotchOrcaWorkspaceItem] {
        items.sorted { lhs, rhs in
            if lhs.effectiveState != rhs.effectiveState {
                return lhs.effectiveState < rhs.effectiveState
            }
            if lhs.needsAttention != rhs.needsAttention {
                return lhs.needsAttention && !rhs.needsAttention
            }
            let lTime = lhs.lastActivityAt ?? -1
            let rTime = rhs.lastActivityAt ?? -1
            if lTime != rTime { return lTime > rTime }
            let nameOrder = lhs.headlineTitle.localizedCaseInsensitiveCompare(rhs.headlineTitle)
            if nameOrder != .orderedSame { return nameOrder == .orderedAscending }
            return lhs.id < rhs.id
        }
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
            let lastActivityAt = numericTimestamp(raw["lastActivityAt"])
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

    private static func parseAgent(_ raw: [String: Any], fallbackID: String) -> NotchOrcaAgent {
        let activity = raw["activity"] as? [String: Any]
        let address = trimmed(raw["address"] as? String)
        let orcaSessionId = trimmed(raw["orcaSessionId"] as? String)
        let paneKey = trimmed(raw["paneKey"] as? String)
        let id = address ?? orcaSessionId ?? paneKey ?? fallbackID
        let state = trimmed(raw["state"] as? String)
            ?? trimmed((raw["mainAgent"] as? [String: Any])?["state"] as? String)
            ?? "inactive"

        return NotchOrcaAgent(
            id: id,
            state: state,
            agentType: trimmed(raw["agentType"] as? String),
            prompt: trimmed(raw["prompt"] as? String),
            taskTitle: trimmed(raw["taskTitle"] as? String),
            displayName: trimmed(raw["displayName"] as? String),
            conversationName: trimmed(raw["conversationName"] as? String),
            toolName: trimmed(raw["toolName"] as? String),
            lastAssistantMessage: trimmed(raw["lastAssistantMessage"] as? String),
            address: address,
            orcaSessionId: orcaSessionId,
            activityStatus: trimmed(activity?["status"] as? String),
            activityUnread: (activity?["unread"] as? Bool) ?? false,
            activityTitle: trimmed(activity?["title"] as? String),
            updatedAt: numericTimestamp(raw["updatedAt"]) ?? numericTimestamp(activity?["sortAt"])
        )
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

    private static func numericTimestamp(_ value: Any?) -> TimeInterval? {
        if let number = value as? NSNumber {
            let d = number.doubleValue
            return d.isFinite ? d : nil
        }
        if let text = value as? String, let d = Double(text), d.isFinite {
            return d
        }
        return nil
    }
}

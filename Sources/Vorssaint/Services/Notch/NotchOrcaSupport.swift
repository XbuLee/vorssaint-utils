// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Vorssaint

import CoreGraphics
import Foundation
import os

enum NotchOrcaViewMode: String, CaseIterable, Equatable {
    case stream
    case grid

    static func current(in defaults: UserDefaults = .standard) -> NotchOrcaViewMode {
        NotchOrcaViewMode(rawValue: defaults.string(forKey: DefaultsKey.notchOrcaViewMode) ?? "") ?? .grid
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

    var seconds: TimeInterval {
        switch self {
        case .oneHour: return 3_600
        case .twentyFourHours: return 86_400
        case .sevenDays: return 604_800
        }
    }

    static func current(in defaults: UserDefaults = .standard) -> NotchOrcaTimeWindow {
        NotchOrcaTimeWindow(rawValue: defaults.string(forKey: DefaultsKey.notchOrcaTimeWindow) ?? "") ?? .twentyFourHours
    }

    static func save(_ window: NotchOrcaTimeWindow, in defaults: UserDefaults = .standard) {
        defaults.set(window.rawValue, forKey: DefaultsKey.notchOrcaTimeWindow)
    }
}

enum NotchOrcaFilter: String, CaseIterable, Equatable {
    case all
    case attention
    case running
}

enum NotchOrcaGroupKind: String, CaseIterable, Equatable, Identifiable {
    case attention
    case running
    case recent

    var id: String { rawValue }
}

struct NotchOrcaTaskGroup: Equatable, Identifiable {
    let kind: NotchOrcaGroupKind
    let items: [NotchOrcaTask]

    var id: NotchOrcaGroupKind { kind }
}

enum NotchOrcaTaskState: String, Equatable, Hashable, Comparable {
    case needsYou
    case working
    case done
    case idle

    var priority: Int {
        switch self {
        case .needsYou: return 0
        case .working: return 1
        case .done: return 2
        case .idle: return 3
        }
    }

    var groupKind: NotchOrcaGroupKind {
        switch self {
        case .needsYou: return .attention
        case .working: return .running
        case .done, .idle: return .recent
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

enum NotchOrcaJumpAction: Equatable {
    case terminalSwitch(handle: String)
    case worktreeActivate(worktreeId: String)
    case openAppOnly

    var isPrecise: Bool {
        switch self {
        case .terminalSwitch, .worktreeActivate:
            return true
        case .openAppOnly:
            return false
        }
    }
}

/// Flat task entry shown in the Orca notch dashboard (no nested sub-sessions).
struct NotchOrcaTask: Equatable, Identifiable {
    let id: String
    let worktreeId: String
    let workspaceKind: String
    let title: String
    let subtitle: String
    let sourceLabel: String?
    let repo: String?
    let branch: String?
    let linkedPR: NotchOrcaLinkedPR?
    let agentType: String?
    let toolName: String?
    let state: NotchOrcaTaskState
    let isUnread: Bool
    let workingStartedAt: TimeInterval?
    let lastActivityAt: TimeInterval?
    let jumpAction: NotchOrcaJumpAction
    let fallbackWorktreeId: String?

    init(
        id: String,
        worktreeId: String,
        workspaceKind: String = "git",
        title: String,
        subtitle: String = "",
        sourceLabel: String? = nil,
        repo: String? = nil,
        branch: String? = nil,
        linkedPR: NotchOrcaLinkedPR? = nil,
        agentType: String? = nil,
        toolName: String? = nil,
        state: NotchOrcaTaskState,
        isUnread: Bool = false,
        workingStartedAt: TimeInterval? = nil,
        lastActivityAt: TimeInterval? = nil,
        jumpAction: NotchOrcaJumpAction = .openAppOnly,
        fallbackWorktreeId: String? = nil
    ) {
        self.id = id
        self.worktreeId = worktreeId
        self.workspaceKind = workspaceKind
        self.title = title
        self.subtitle = subtitle
        self.sourceLabel = sourceLabel
        self.repo = repo
        self.branch = branch
        self.linkedPR = linkedPR
        self.agentType = agentType
        self.toolName = toolName
        self.state = state
        self.isUnread = isUnread
        self.workingStartedAt = workingStartedAt
        self.lastActivityAt = lastActivityAt
        self.jumpAction = jumpAction
        self.fallbackWorktreeId = fallbackWorktreeId
    }

    var isFolderWorkspace: Bool {
        workspaceKind.lowercased() == "folder-workspace"
    }

    var groupKind: NotchOrcaGroupKind {
        state.groupKind
    }

    var isPreciseJump: Bool {
        jumpAction.isPrecise
    }

    var hasMetadata: Bool {
        sourceLabel != nil || branch != nil || linkedPR != nil || agentType != nil
    }

    /// Compact tag shown on the second row of minimal grid cards (bot name, repo, or branch).
    var compactTag: String? {
        if let sourceLabel = NotchOrcaSupport.trimmed(sourceLabel) {
            return sourceLabel
        }
        if let repo = NotchOrcaSupport.trimmed(repo) {
            return repo
        }
        if let branch = NotchOrcaSupport.trimmed(branch) {
            return branch
        }
        return nil
    }

    /// Shortened headline for compact grid cards, avoiding redundant "repo · " prefixes when repo is already shown as the tag.
    var shortTitle: String {
        if let repo = NotchOrcaSupport.trimmed(repo) {
            let prefix = "\(repo) · "
            if title.hasPrefix(prefix) {
                let stripped = String(title.dropFirst(prefix.count)).trimmingCharacters(in: .whitespacesAndNewlines)
                if !stripped.isEmpty {
                    return stripped
                }
            }
        }
        return title
    }

    var tooltipDetail: String {
        var parts: [String] = []
        if let sourceLabel, !sourceLabel.isEmpty {
            parts.append(sourceLabel)
        } else if let repo = NotchOrcaSupport.trimmed(repo), !repo.isEmpty {
            parts.append(repo)
        }
        if let branch, !branch.isEmpty {
            parts.append(branch)
        }
        if let linkedPR {
            parts.append(linkedPR.badgeText)
        }
        if let agentType, !agentType.isEmpty {
            parts.append(agentType)
        }
        if state == .working, let tool = NotchOrcaSupport.trimmed(toolName) {
            parts.append(tool)
        }
        return parts.joined(separator: " · ")
    }
}

struct NotchOrcaSummary: Equatable {
    let attentionCount: Int
    let workingCount: Int
    let recentCount: Int
    let totalActiveCount: Int
    let compactElapsedText: String?

    init(
        attentionCount: Int,
        workingCount: Int,
        recentCount: Int = 0,
        totalActiveCount: Int? = nil,
        compactElapsedText: String? = nil
    ) {
        self.attentionCount = attentionCount
        self.workingCount = workingCount
        self.recentCount = recentCount
        self.totalActiveCount = totalActiveCount ?? (attentionCount + workingCount + recentCount)
        self.compactElapsedText = compactElapsedText
    }

    static let empty = NotchOrcaSummary(
        attentionCount: 0,
        workingCount: 0,
        recentCount: 0,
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
    let items: [NotchOrcaTask]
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
        let groupKind: NotchOrcaGroupKind
        let hasSubtitle: Bool
        let hasMetadata: Bool
    }

    let connection: NotchOrcaSnapshot.ConnectionState
    let viewMode: NotchOrcaViewMode
    let filter: NotchOrcaFilter
    let gridColumns: Int
    let items: [ItemSignature]

    init(
        snapshot: NotchOrcaSnapshot,
        filter: NotchOrcaFilter,
        viewMode: NotchOrcaViewMode,
        availableWidth: CGFloat = NotchOrcaSupport.defaultGridWidth
    ) {
        self.connection = snapshot.connection
        self.viewMode = viewMode
        self.filter = filter
        self.gridColumns = viewMode == .grid
            ? NotchOrcaSupport.gridColumnCount(for: availableWidth)
            : 1
        let filtered = NotchOrcaSupport.filterItems(snapshot.items, by: filter)
        self.items = filtered.map { item in
            ItemSignature(
                id: item.id,
                groupKind: item.groupKind,
                hasSubtitle: !item.subtitle.isEmpty,
                hasMetadata: item.hasMetadata
            )
        }
    }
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

    /// A `working` agent with no activity update for longer than this is treated as stale `.idle`.
    static let workingFreshnessThreshold: TimeInterval = 30 * 60
    /// Maximum number of recent done/idle sessions kept per bot folder-workspace within a time window.
    static let maxRecentBotSessions: Int = 2

    // Layout metrics matching NotchOrcaView for adaptive island height calculation.
    static let headerBarHeight: CGFloat = 26
    static let headerSpacing: CGFloat = 8
    static let failedEmptyHeight: CGFloat = 156
    static let groupHeaderHeight: CGFloat = 14
    static let groupHeaderSpacing: CGFloat = 5
    static let groupSpacing: CGFloat = 9
    static let streamRowSpacing: CGFloat = 5
    static let gridColumnSpacing: CGFloat = 6
    static let gridRowSpacing: CGFloat = 6
    static let gridCardHeight: CGFloat = 46
    static let gridThreeColumnMinWidth: CGFloat = 460
    static let defaultGridWidth: CGFloat = 504
    static let bottomPadding: CGFloat = 4

    static func gridColumnCount(for availableWidth: CGFloat) -> Int {
        availableWidth >= gridThreeColumnMinWidth ? 3 : 2
    }

    static func estimatedContentHeight(
        snapshot: NotchOrcaSnapshot,
        filter: NotchOrcaFilter,
        viewMode: NotchOrcaViewMode,
        availableWidth: CGFloat = defaultGridWidth
    ) -> CGFloat {
        contentHeight(
            snapshot: snapshot,
            filter: filter,
            viewMode: viewMode,
            availableWidth: availableWidth
        )
    }

    static func contentHeight(
        snapshot: NotchOrcaSnapshot,
        filter: NotchOrcaFilter,
        viewMode: NotchOrcaViewMode,
        availableWidth: CGFloat = defaultGridWidth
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
            case .stream:
                bodyHeight = streamBodyHeight(items: filtered)
            case .grid:
                bodyHeight = gridBodyHeight(items: filtered, columns: gridColumnCount(for: availableWidth))
            }
            return ceil(headerBarHeight + headerSpacing + bodyHeight)
        }
    }

    private static func streamBodyHeight(items: [NotchOrcaTask]) -> CGFloat {
        let groups = groupItems(items)
        guard !groups.isEmpty else { return 0 }
        var total: CGFloat = 0
        for (groupIndex, group) in groups.enumerated() {
            if groupIndex > 0 { total += groupSpacing }
            total += groupHeaderHeight + groupHeaderSpacing
            for (index, item) in group.items.enumerated() {
                if index > 0 { total += streamRowSpacing }
                total += streamRowHeight(for: item)
            }
        }
        return total + bottomPadding
    }

    private static func gridBodyHeight(items: [NotchOrcaTask], columns: Int) -> CGFloat {
        let groups = groupItems(items)
        guard !groups.isEmpty else { return 0 }
        let cols = max(1, columns)
        var total: CGFloat = 0
        for (groupIndex, group) in groups.enumerated() {
            if groupIndex > 0 { total += groupSpacing }
            total += groupHeaderHeight + groupHeaderSpacing
            let rows = (group.items.count + cols - 1) / cols
            if rows > 0 {
                total += CGFloat(rows) * gridCardHeight + CGFloat(rows - 1) * gridRowSpacing
            }
        }
        return total + bottomPadding
    }

    private static func streamRowHeight(for item: NotchOrcaTask) -> CGFloat {
        // Vertical padding (7 * 2) + title line (~16).
        var height: CGFloat = 14 + 16
        if !item.subtitle.isEmpty {
            height += 2.5 + 14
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

    static func cliEnvironment(
        base: [String: String] = ProcessInfo.processInfo.environment,
        homeDirectory: String = NSHomeDirectory()
    ) -> [String: String] {
        var env = base
        if trimmed(env["HOME"]) == nil, !homeDirectory.isEmpty {
            env["HOME"] = homeDirectory
        }
        let standardPaths = [
            "/Applications/Orca.app/Contents/Resources/bin",
            "/opt/homebrew/bin",
            "/usr/local/bin",
            "/usr/bin",
            "/bin",
            "/usr/sbin",
            "/sbin"
        ]
        var mergedPaths: [String] = []
        if let existing = env["PATH"] {
            for entry in existing.split(separator: ":") {
                let dir = String(entry).trimmingCharacters(in: .whitespacesAndNewlines)
                if !dir.isEmpty { mergedPaths.append(dir) }
            }
        }
        mergedPaths.append(contentsOf: standardPaths)
        var seen = Set<String>()
        env["PATH"] = mergedPaths.filter { seen.insert($0).inserted }.joined(separator: ":")
        return env
    }

    static func isTerminalHandle(_ handle: String?) -> Bool {
        guard let clean = trimmed(handle) else { return false }
        return !clean.lowercased().hasPrefix("orca_session_id:")
    }

    static func resolveJumpAction(
        handle: String?,
        worktreeId: String,
        isFolderWorkspace: Bool
    ) -> (action: NotchOrcaJumpAction, fallbackWorktreeId: String?) {
        let fallback = isFolderWorkspace ? nil : trimmed(worktreeId)
        if let handle = trimmed(handle), isTerminalHandle(handle) {
            return (.terminalSwitch(handle: handle), fallback)
        }
        if let fallback {
            return (.worktreeActivate(worktreeId: fallback), fallback)
        }
        return (.openAppOnly, nil)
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

    static func summarize(_ items: [NotchOrcaTask], now: Date = Date()) -> NotchOrcaSummary {
        var attentionCount = 0
        var workingItems: [NotchOrcaTask] = []
        var recentCount = 0

        for item in items {
            switch item.groupKind {
            case .attention:
                attentionCount += 1
            case .running:
                workingItems.append(item)
            case .recent:
                recentCount += 1
            }
        }

        let earliestWorkingStart = workingItems.compactMap(\.workingStartedAt).min()
        let compactElapsed = workingItems.isEmpty
            ? nil
            : formatCompactElapsed(since: earliestWorkingStart, now: now)

        return NotchOrcaSummary(
            attentionCount: attentionCount,
            workingCount: workingItems.count,
            recentCount: recentCount,
            totalActiveCount: items.count,
            compactElapsedText: compactElapsed
        )
    }

    static func filterItems(_ items: [NotchOrcaTask], by filter: NotchOrcaFilter) -> [NotchOrcaTask] {
        switch filter {
        case .all:
            return items
        case .attention:
            return items.filter { $0.groupKind == .attention }
        case .running:
            return items.filter { $0.groupKind == .running }
        }
    }

    static func groupItems(_ items: [NotchOrcaTask]) -> [NotchOrcaTaskGroup] {
        let sorted = sortItems(items)
        let attention = sorted.filter { $0.groupKind == .attention }
        let running = sorted.filter { $0.groupKind == .running }
        let recent = sorted.filter { $0.groupKind == .recent }

        var groups: [NotchOrcaTaskGroup] = []
        if !attention.isEmpty {
            groups.append(NotchOrcaTaskGroup(kind: .attention, items: attention))
        }
        if !running.isEmpty {
            groups.append(NotchOrcaTaskGroup(kind: .running, items: running))
        }
        if !recent.isEmpty {
            groups.append(NotchOrcaTaskGroup(kind: .recent, items: recent))
        }
        return groups
    }

    static func sortItems(_ items: [NotchOrcaTask]) -> [NotchOrcaTask] {
        items.sorted { lhs, rhs in
            if lhs.state != rhs.state {
                return lhs.state < rhs.state
            }
            let lTime = lhs.lastActivityAt ?? -1
            let rTime = rhs.lastActivityAt ?? -1
            if lTime != rTime { return lTime > rTime }
            let titleOrder = lhs.title.localizedCaseInsensitiveCompare(rhs.title)
            if titleOrder != .orderedSame { return titleOrder == .orderedAscending }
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

    // MARK: - Text Sanitization

    private static let markdownLinkRegex = try? NSRegularExpression(pattern: #"\[([^\]]+)\]\([^)]+\)"#)
    private static let headingPrefixRegex = try? NSRegularExpression(pattern: #"(?m)^\s{0,3}#{1,6}\s+"#)
    private static let listOrQuotePrefixRegex = try? NSRegularExpression(pattern: #"(?m)^\s*(?:[-*+]\s+|>\s+)"#)
    private static let toolPrefixRegex = try? NSRegularExpression(
        pattern: #"^(?:shell|execute|bash|zsh|sh|read_file|edit_file|write_file|run_command|grep|grep_search|find_by_name|list_dir|glob|search|web_search|search_web|apply_patch|view_file|multi_replace_file_content|replace_file_content|terminal|command)\s*[·•:]\s+"#,
        options: [.caseInsensitive]
    )

    static func sanitizeText(_ value: String?, limit: Int = 96) -> String? {
        guard var text = trimmed(value) else { return nil }

        // Strip Orca worker preamble if raw prompt text is passed in.
        if let taskRange = text.range(of: "=== TASK ===") {
            let after = text[taskRange.upperBound...].trimmingCharacters(in: .whitespacesAndNewlines)
            if !after.isEmpty {
                text = after
            }
        }

        // Convert markdown links [label](target) -> label.
        if let regex = markdownLinkRegex {
            let nsRange = NSRange(text.startIndex..., in: text)
            text = regex.stringByReplacingMatches(in: text, range: nsRange, withTemplate: "$1")
        }

        // Remove markdown headings / list bullets / blockquote markers at line starts.
        if let regex = headingPrefixRegex {
            let nsRange = NSRange(text.startIndex..., in: text)
            text = regex.stringByReplacingMatches(in: text, range: nsRange, withTemplate: "")
        }
        if let regex = listOrQuotePrefixRegex {
            let nsRange = NSRange(text.startIndex..., in: text)
            text = regex.stringByReplacingMatches(in: text, range: nsRange, withTemplate: "")
        }

        // Remove inline markdown noise.
        text = text
            .replacingOccurrences(of: "**", with: "")
            .replacingOccurrences(of: "__", with: "")
            .replacingOccurrences(of: "~~", with: "")
            .replacingOccurrences(of: "`", with: "")

        // Collapse whitespace/newlines into a clean single line.
        text = text
            .components(separatedBy: .whitespacesAndNewlines)
            .filter { !$0.isEmpty }
            .joined(separator: " ")

        // Strip internal tool-call prefix noise (e.g. "shell · ", "execute · ", "read_file · ").
        if let regex = toolPrefixRegex {
            let nsRange = NSRange(text.startIndex..., in: text)
            text = regex.stringByReplacingMatches(in: text, range: nsRange, withTemplate: "")
                .trimmingCharacters(in: .whitespacesAndNewlines)
        }

        // Strip leading scattered emoji / decorative pictographs.
        text = stripLeadingEmojiNoise(text)
        guard !text.isEmpty else { return nil }

        if text.count <= limit {
            return text
        }
        return String(text.prefix(max(1, limit - 1))) + "…"
    }

    static func extractTopic(from value: String?, limit: Int = 56) -> String? {
        guard var raw = trimmed(value) else { return nil }
        if let taskRange = raw.range(of: "=== TASK ===") {
            let after = raw[taskRange.upperBound...].trimmingCharacters(in: .whitespacesAndNewlines)
            if !after.isEmpty {
                raw = after
            }
        }
        let firstNonEmptyLine = raw
            .components(separatedBy: .newlines)
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .first(where: { !$0.isEmpty }) ?? raw

        guard let clean = sanitizeText(firstNonEmptyLine, limit: 200) else { return nil }

        // If the first sentence ends cleanly within a reasonable length, prefer it as the headline.
        let terminators: Set<Character> = ["。", "！", "？"]
        if let idx = clean.firstIndex(where: { terminators.contains($0) }) {
            let candidate = String(clean[..<idx]).trimmingCharacters(in: .whitespacesAndNewlines)
            if candidate.count >= 4 {
                if candidate.count <= limit { return candidate }
                return String(candidate.prefix(max(1, limit - 1))) + "…"
            }
        }
        if clean.count <= limit { return clean }
        return String(clean.prefix(max(1, limit - 1))) + "…"
    }

    private static func stripLeadingEmojiNoise(_ text: String) -> String {
        var scalars = text.unicodeScalars[...]
        while let first = scalars.first {
            if isLeadingDecorativeScalar(first) {
                scalars = scalars.dropFirst()
            } else {
                break
            }
        }
        return String(String.UnicodeScalarView(scalars)).trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private static func isLeadingDecorativeScalar(_ scalar: Unicode.Scalar) -> Bool {
        if CharacterSet.whitespacesAndNewlines.contains(scalar) {
            return true
        }
        // Variation selectors & zero-width joiner used in emoji sequences.
        if scalar.value == 0xFE0E || scalar.value == 0xFE0F || scalar.value == 0x200D {
            return true
        }
        // Never strip ASCII digits/symbols (0-9, #, *) even though Unicode marks them isEmoji.
        if scalar.isASCII {
            return false
        }
        if scalar.properties.isEmojiPresentation || scalar.properties.isEmoji {
            return true
        }
        return false
    }

    // MARK: - Flat Task Parsing

    private struct RawAgent {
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
        let handle: String?
        let activityStatus: String?
        let activityUnread: Bool
        let activityTitle: String?
        let stateStartedAt: TimeInterval?
        let updatedAt: TimeInterval?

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

    private struct RawWorktree {
        let worktreeId: String
        let workspaceKind: String
        let isArchived: Bool
        let displayName: String
        let repo: String?
        let branch: String?
        let bot: String?
        let status: String
        let sidebarStatus: String?
        let unread: Bool
        let needsYouCount: Int
        let lastActivityAt: TimeInterval?
        let lastOutputAt: TimeInterval?
        let linkedPR: NotchOrcaLinkedPR?
        let agents: [RawAgent]

        var isFolderWorkspace: Bool {
            workspaceKind.lowercased() == "folder-workspace"
        }

        var cleanBranch: String? {
            guard let raw = NotchOrcaSupport.trimmed(branch) else { return nil }
            if raw.hasPrefix("refs/heads/") {
                return String(raw.dropFirst("refs/heads/".count))
            }
            return raw
        }
    }

    static func parseWorktreesJSON(
        _ data: Data,
        window: NotchOrcaTimeWindow? = nil,
        now: Date = Date()
    ) -> Result<[NotchOrcaTask], NotchOrcaParseError> {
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

        var tasks: [NotchOrcaTask] = []
        tasks.reserveCapacity(rawWorktrees.count)

        for raw in rawWorktrees {
            guard let worktree = parseRawWorktree(raw) else { continue }
            let extracted = flattenWorktree(worktree, window: window, now: now)
            tasks.append(contentsOf: extracted)
        }

        return .success(sortItems(tasks))
    }

    private static func parseRawWorktree(_ raw: [String: Any]) -> RawWorktree? {
        guard let worktreeId = trimmed(raw["worktreeId"] as? String) else { return nil }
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
        let lastOutputAt = parseTimestamp(raw["lastOutputAt"], field: "worktree.lastOutputAt")
        let linkedPR = parseLinkedPR(raw["linkedPR"])
        let needsYouCount = countNeedsYou(in: raw["linkedItems"] as? [[String: Any]] ?? [])
        let rawAgents = raw["agents"] as? [[String: Any]] ?? []
        let agents = rawAgents.enumerated().map { index, agentRaw in
            parseRawAgent(agentRaw, fallbackID: "\(worktreeId)#\(index)")
        }

        return RawWorktree(
            worktreeId: worktreeId,
            workspaceKind: workspaceKind,
            isArchived: isArchived,
            displayName: displayName,
            repo: repo,
            branch: branch,
            bot: bot,
            status: status,
            sidebarStatus: sidebarStatus,
            unread: unread,
            needsYouCount: needsYouCount,
            lastActivityAt: lastActivityAt,
            lastOutputAt: lastOutputAt,
            linkedPR: linkedPR,
            agents: agents
        )
    }

    private static func flattenWorktree(
        _ worktree: RawWorktree,
        window: NotchOrcaTimeWindow?,
        now: Date
    ) -> [NotchOrcaTask] {
        if worktree.isFolderWorkspace {
            return flattenBotWorkspace(worktree, window: window, now: now)
        }
        return flattenGitWorktree(worktree, window: window, now: now)
    }

    private static func flattenGitWorktree(
        _ worktree: RawWorktree,
        window: NotchOrcaTimeWindow?,
        now: Date
    ) -> [NotchOrcaTask] {
        // Build candidate tasks from agents, each filtered strictly by the time window.
        let agentTasks: [NotchOrcaTask] = worktree.agents.compactMap { agent in
            let activityTime = agent.updatedAt ?? agent.stateStartedAt ?? worktree.lastOutputAt ?? worktree.lastActivityAt
            guard isWithinWindow(activityTime, window: window, now: now) else { return nil }

            let state = resolveAgentState(
                agent: agent,
                workspaceNeedsYouCount: worktree.needsYouCount,
                worktreeLastOutputAt: worktree.lastOutputAt,
                worktreeLastActivityAt: worktree.lastActivityAt,
                now: now
            )
            if worktree.isArchived && state != .working && state.groupKind != .attention {
                return nil
            }

            let isUnread = state.groupKind == .recent && (agent.activityUnread || worktree.unread)
            let title = gitTaskTitle(worktree: worktree, agent: agent)
            let subtitle = taskSubtitle(agent: agent, title: title, worktree: worktree)
            let jump = resolveJumpAction(
                handle: agent.handle,
                worktreeId: worktree.worktreeId,
                isFolderWorkspace: false
            )
            let workingStart: TimeInterval? = state == .working
                ? (agent.stateStartedAt ?? agent.updatedAt ?? worktree.lastOutputAt ?? worktree.lastActivityAt)
                : nil

            return NotchOrcaTask(
                id: "\(worktree.worktreeId)::\(agent.id)",
                worktreeId: worktree.worktreeId,
                workspaceKind: worktree.workspaceKind,
                title: title,
                subtitle: subtitle,
                sourceLabel: nil,
                repo: worktree.repo,
                branch: worktree.cleanBranch,
                linkedPR: worktree.linkedPR,
                agentType: agent.formattedAgentType,
                toolName: agent.toolName,
                state: state,
                isUnread: isUnread,
                workingStartedAt: workingStart,
                lastActivityAt: activityTime,
                jumpAction: jump.action,
                fallbackWorktreeId: jump.fallbackWorktreeId
            )
        }

        if !agentTasks.isEmpty {
            let sorted = sortItems(agentTasks)
            // Keep all genuinely working or attention-needing tasks; otherwise keep the single freshest task for this git worktree.
            let actionable = sorted.filter { $0.state == .working || $0.groupKind == .attention }
            if !actionable.isEmpty {
                return actionable
            }
            return Array(sorted.prefix(1))
        }

        // If the worktree had agents in JSON but all of them were outside the time window,
        // only fall back to the worktree itself if the worktree's own recent activity is in window
        // and there are no agents (or workspace-level needsYou/unread is active in window).
        let workspaceActivity = worktree.lastOutputAt ?? worktree.lastActivityAt
        guard isWithinWindow(workspaceActivity, window: window, now: now) else {
            return []
        }

        let state = resolveWorktreeOnlyState(worktree)
        if worktree.isArchived && state.groupKind != .attention {
            return []
        }
        if !worktree.agents.isEmpty && state.groupKind != .attention {
            // Every agent in this worktree is older than the selected time window; avoid phantom stale cards.
            return []
        }

        let title = gitTaskTitle(worktree: worktree, agent: nil)
        let jump = resolveJumpAction(
            handle: nil,
            worktreeId: worktree.worktreeId,
            isFolderWorkspace: false
        )
        return [
            NotchOrcaTask(
                id: worktree.worktreeId,
                worktreeId: worktree.worktreeId,
                workspaceKind: worktree.workspaceKind,
                title: title,
                subtitle: "",
                sourceLabel: nil,
                repo: worktree.repo,
                branch: worktree.cleanBranch,
                linkedPR: worktree.linkedPR,
                agentType: nil,
                toolName: nil,
                state: state,
                isUnread: state.groupKind == .recent && worktree.unread,
                workingStartedAt: nil,
                lastActivityAt: workspaceActivity,
                jumpAction: jump.action,
                fallbackWorktreeId: jump.fallbackWorktreeId
            )
        ]
    }

    private static func flattenBotWorkspace(
        _ worktree: RawWorktree,
        window: NotchOrcaTimeWindow?,
        now: Date
    ) -> [NotchOrcaTask] {
        let botName = trimmed(worktree.bot) ?? trimmed(worktree.displayName) ?? worktree.worktreeId
        let singleAgentFallbackActivity = worktree.agents.count == 1
            ? (worktree.lastOutputAt ?? worktree.lastActivityAt)
            : nil

        // Only attach workspace-level needsYou/unread to the newest in-window agent, not every historical chat.
        let inWindowAgents: [(agent: RawAgent, activityTime: TimeInterval)] = worktree.agents.compactMap { agent in
            let ts = agent.updatedAt ?? agent.stateStartedAt ?? singleAgentFallbackActivity
            guard let ts, isWithinWindow(ts, window: window, now: now) else { return nil }
            return (agent, ts)
        }.sorted { lhs, rhs in
            if lhs.activityTime != rhs.activityTime { return lhs.activityTime > rhs.activityTime }
            return lhs.agent.id < rhs.agent.id
        }

        if !inWindowAgents.isEmpty {
            let newestID = inWindowAgents.first?.agent.id
            let candidates: [NotchOrcaTask] = inWindowAgents.compactMap { entry in
                let agent = entry.agent
                let isNewest = agent.id == newestID
                let state = resolveAgentState(
                    agent: agent,
                    workspaceNeedsYouCount: isNewest ? worktree.needsYouCount : 0,
                    worktreeLastOutputAt: isNewest ? worktree.lastOutputAt : nil,
                    worktreeLastActivityAt: isNewest ? worktree.lastActivityAt : nil,
                    now: now
                )
                if worktree.isArchived && state != .working && state.groupKind != .attention {
                    return nil
                }

                let isUnread = state.groupKind == .recent
                    && (agent.activityUnread || (isNewest && worktree.unread))
                let title = botTaskTitle(botName: botName, agent: agent)
                let subtitle = botTaskSubtitle(botName: botName, agent: agent, title: title)
                let jump = resolveJumpAction(
                    handle: agent.handle,
                    worktreeId: worktree.worktreeId,
                    isFolderWorkspace: true
                )
                let workingStart: TimeInterval? = state == .working
                    ? (agent.stateStartedAt ?? agent.updatedAt)
                    : nil

                return NotchOrcaTask(
                    id: "\(worktree.worktreeId)::\(agent.id)",
                    worktreeId: worktree.worktreeId,
                    workspaceKind: worktree.workspaceKind,
                    title: title,
                    subtitle: subtitle,
                    sourceLabel: botName,
                    repo: worktree.repo,
                    branch: nil,
                    linkedPR: nil,
                    agentType: agent.formattedAgentType,
                    toolName: agent.toolName,
                    state: state,
                    isUnread: isUnread,
                    workingStartedAt: workingStart,
                    lastActivityAt: entry.activityTime,
                    jumpAction: jump.action,
                    fallbackWorktreeId: nil
                )
            }

            let sorted = sortItems(candidates)
            let priorityTasks = sorted.filter { $0.state == .working || $0.groupKind == .attention }
            let recentTasks = sorted.filter { $0.groupKind == .recent }
            let recentLimit = priorityTasks.isEmpty ? maxRecentBotSessions : max(0, maxRecentBotSessions - priorityTasks.count)
            return priorityTasks + Array(recentTasks.prefix(recentLimit))
        }

        // No in-window agents. Only emit a workspace-level task if there were no agents at all
        // and the workspace itself had activity within the window.
        let workspaceActivity = worktree.lastOutputAt ?? worktree.lastActivityAt
        guard isWithinWindow(workspaceActivity, window: window, now: now) else {
            return []
        }
        let state = resolveWorktreeOnlyState(worktree)
        if worktree.isArchived && state.groupKind != .attention {
            return []
        }
        if !worktree.agents.isEmpty && state.groupKind != .attention {
            return []
        }

        return [
            NotchOrcaTask(
                id: worktree.worktreeId,
                worktreeId: worktree.worktreeId,
                workspaceKind: worktree.workspaceKind,
                title: botName,
                subtitle: "",
                sourceLabel: botName,
                repo: worktree.repo,
                branch: nil,
                linkedPR: nil,
                agentType: nil,
                toolName: nil,
                state: state,
                isUnread: state.groupKind == .recent && worktree.unread,
                workingStartedAt: nil,
                lastActivityAt: workspaceActivity,
                jumpAction: .openAppOnly,
                fallbackWorktreeId: nil
            )
        ]
    }

    static func isWithinWindow(
        _ timestamp: TimeInterval?,
        window: NotchOrcaTimeWindow?,
        now: Date = Date()
    ) -> Bool {
        guard let window else { return true }
        guard let timestamp else { return false }
        return timestamp >= now.timeIntervalSince1970 - window.seconds
    }

    private static func resolveAgentState(
        agent: RawAgent,
        workspaceNeedsYouCount: Int,
        worktreeLastOutputAt: TimeInterval?,
        worktreeLastActivityAt: TimeInterval?,
        now: Date
    ) -> NotchOrcaTaskState {
        let primary = trimmed(agent.state)?.lowercased()
        let secondary = trimmed(agent.activityStatus)?.lowercased()

        // 1. Explicit needs-you / waiting-for-human / blocked always takes top priority.
        // Note: unread finished tasks are NEVER promoted to .needsYou.
        if workspaceNeedsYouCount > 0
            || primary.map(isNeedsYouKeyword) == true
            || secondary.map(isNeedsYouKeyword) == true {
            return .needsYou
        }

        // 2. Genuine working requires concrete agent state == working AND fresh activity within threshold.
        if primary.map(isWorkingKeyword) == true {
            let freshnessTime = agent.updatedAt ?? worktreeLastOutputAt ?? agent.stateStartedAt ?? worktreeLastActivityAt
            if let freshnessTime, now.timeIntervalSince1970 - freshnessTime <= workingFreshnessThreshold {
                return .working
            }
            // Stale working session with no recent update degrades to .idle (never fake "7h 58m").
            return .idle
        }

        // 3. Done vs Idle (unread is preserved orthogonally via task.isUnread, never disguising done as needsYou).
        if primary.map(isDoneKeyword) == true || secondary.map(isDoneKeyword) == true {
            return .done
        }
        return .idle
    }

    private static func resolveWorktreeOnlyState(_ worktree: RawWorktree) -> NotchOrcaTaskState {
        let primary = trimmed(worktree.status)?.lowercased()
        let secondary = trimmed(worktree.sidebarStatus)?.lowercased()

        // Outer worktree.status == "working" without any concrete working agent is NEVER .working.
        // Unread without an explicit needs-you / blocked status is NEVER .needsYou.
        if worktree.needsYouCount > 0
            || primary.map(isNeedsYouKeyword) == true
            || secondary.map(isNeedsYouKeyword) == true {
            return .needsYou
        }
        if primary.map(isDoneKeyword) == true || secondary.map(isDoneKeyword) == true {
            return .done
        }
        return .idle
    }

    private static func gitTaskTitle(worktree: RawWorktree, agent: RawAgent?) -> String {
        let rawBase: String
        if let agent {
            rawBase = sanitizeText(agent.taskTitle, limit: 60)
                ?? sanitizeText(agent.conversationName, limit: 60)
                ?? sanitizeText(agent.displayName, limit: 60)
                ?? sanitizeText(agent.activityTitle, limit: 60)
                ?? sanitizeText(worktree.displayName, limit: 60)
                ?? trimmed(worktree.repo)
                ?? worktree.worktreeId
        } else {
            rawBase = sanitizeText(worktree.displayName, limit: 60)
                ?? trimmed(worktree.repo)
                ?? worktree.worktreeId
        }

        guard let cleanRepo = trimmed(worktree.repo),
              !rawBase.localizedCaseInsensitiveContains(cleanRepo) else {
            return rawBase
        }
        return "\(cleanRepo) · \(rawBase)"
    }

    private static func botTaskTitle(botName: String, agent: RawAgent) -> String {
        let candidates = [
            agent.taskTitle,
            agent.conversationName,
            agent.displayName,
            agent.activityTitle
        ]
        for candidate in candidates {
            if let clean = sanitizeText(candidate, limit: 56),
               clean.caseInsensitiveCompare(botName) != .orderedSame {
                return clean
            }
        }
        if let fromPrompt = extractTopic(from: agent.prompt, limit: 56),
           fromPrompt.caseInsensitiveCompare(botName) != .orderedSame {
            return fromPrompt
        }
        if let fromReply = extractTopic(from: agent.lastAssistantMessage, limit: 56),
           fromReply.caseInsensitiveCompare(botName) != .orderedSame {
            return fromReply
        }
        return botName
    }

    private static func taskSubtitle(agent: RawAgent, title: String, worktree: RawWorktree) -> String {
        if let reply = sanitizeText(agent.lastAssistantMessage, limit: 96),
           !isRedundantSubtitle(reply, against: title) {
            return reply
        }
        if let prompt = sanitizeText(agent.prompt, limit: 96),
           !isRedundantSubtitle(prompt, against: title) {
            return prompt
        }
        if let input = sanitizeText(agent.toolInput, limit: 80),
           !isRedundantSubtitle(input, against: title) {
            return input
        }
        return ""
    }

    private static func botTaskSubtitle(botName: String, agent: RawAgent, title: String) -> String {
        if let reply = sanitizeText(agent.lastAssistantMessage, limit: 96),
           reply.caseInsensitiveCompare(botName) != .orderedSame,
           !isRedundantSubtitle(reply, against: title) {
            return reply
        }
        if let prompt = sanitizeText(agent.prompt, limit: 96),
           prompt.caseInsensitiveCompare(botName) != .orderedSame,
           !isRedundantSubtitle(prompt, against: title) {
            return prompt
        }
        return ""
    }

    private static func isRedundantSubtitle(_ subtitle: String, against title: String) -> Bool {
        let cleanSub = subtitle.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        if cleanSub.isEmpty { return true }
        if cleanSub.caseInsensitiveCompare(cleanTitle) == .orderedSame { return true }
        let titleNoEllipsis = cleanTitle.hasSuffix("…") ? String(cleanTitle.dropLast()) : cleanTitle
        if titleNoEllipsis.count >= 8 && cleanSub.hasPrefix(titleNoEllipsis) && cleanSub.count <= titleNoEllipsis.count + 4 {
            return true
        }
        return false
    }

    static func trimmed(_ value: String?) -> String? {
        guard let value else { return nil }
        let clean = value.trimmingCharacters(in: .whitespacesAndNewlines)
        return clean.isEmpty ? nil : clean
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

    private static func parseRawAgent(_ raw: [String: Any], fallbackID: String) -> RawAgent {
        let activity = raw["activity"] as? [String: Any]
        let mainAgent = raw["mainAgent"] as? [String: Any]
        let address = trimmed(raw["address"] as? String)
        let orcaSessionId = trimmed(raw["orcaSessionId"] as? String)
        let paneKey = trimmed(raw["paneKey"] as? String)
        let id = address ?? orcaSessionId ?? paneKey ?? fallbackID

        let handle: String?
        if let address {
            handle = address
        } else if let orcaSessionId {
            handle = orcaSessionId.hasPrefix("orca_session_id:") ? orcaSessionId : "orca_session_id:\(orcaSessionId)"
        } else {
            handle = paneKey
        }

        let state = trimmed(raw["state"] as? String)
            ?? trimmed(mainAgent?["state"] as? String)
            ?? "inactive"
        let stateStartedAt = parseTimestamp(raw["stateStartedAt"], field: "agent.stateStartedAt")
            ?? parseTimestamp(mainAgent?["stateStartedAt"], field: "agent.mainAgent.stateStartedAt")
        let updatedAt = parseTimestamp(raw["updatedAt"], field: "agent.updatedAt")
            ?? parseTimestamp(activity?["sortAt"], field: "agent.activity.sortAt")

        return RawAgent(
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
            handle: handle,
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
        case "needs-you", "needs_you", "needsyou",
             "waiting", "waiting_input", "waiting-input",
             "waiting_for_input", "waiting-for-input",
             "waiting_for_user", "waiting-for-user",
             "waitingonhuman", "waiting_on_human", "waiting-on-human",
             "approval", "permission", "blocked", "attention", "question":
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

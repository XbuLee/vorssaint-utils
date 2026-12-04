// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Vorssaint

import CoreGraphics
import Foundation

enum NotchOrcaTests {
    static func run(_ suite: TestSuite) {
        parsingContracts(suite)
        headlineTitleFormattingContracts(suite)
        timestampAndFormattingContracts(suite)
        timeWindowAndViewModeContracts(suite)
        sortingFilterAndGroupingContracts(suite)
        adaptiveHeightContracts(suite)
        pollingContracts(suite)
        jumpActionAndMultiSessionContracts(suite)
        compactStripAndWidthContracts(suite)
        cliPathContracts(suite)
        gateAndLocalizationContracts(suite)
    }

    private static func parsingContracts(_ suite: TestSuite) {
        let payload = """
        {
          "id": "req-1",
          "ok": true,
          "result": {
            "worktrees": [
              {
                "workspaceKind": "git",
                "worktreeId": "repo-1::/tmp/feat-notch-orca",
                "repo": "vorssaint-utils",
                "branch": "refs/heads/XbuLee/feat-notch-orca",
                "displayName": "feat-notch-orca",
                "status": "working",
                "sidebarStatus": "working",
                "unread": false,
                "isArchived": false,
                "createdAt": 1796371000000,
                "lastActivityAt": 1796372191291,
                "lastOutputAt": 1796372195000,
                "linkedPR": {
                  "number": 42,
                  "title": "Upgrade Orca dashboard",
                  "state": "OPEN",
                  "url": "https://github.com/example/repo/pull/42"
                },
                "linkedItems": [],
                "agents": [
                  {
                    "paneKey": "pane-1",
                    "address": "orca_session_id:886fa0a0-9d14-4921-919d-fa9d879030cd",
                    "orcaSessionId": "886fa0a0-9d14-4921-919d-fa9d879030cd",
                    "state": "working",
                    "agentType": "antigravity",
                    "taskTitle": "Build Orca Notch tab",
                    "toolName": "edit_file",
                    "toolInput": "NotchOrcaView.swift",
                    "lastAssistantMessage": "Applying changes",
                    "stateStartedAt": 1796372000000,
                    "updatedAt": 1796372200000,
                    "activity": {
                      "status": "working",
                      "unread": false,
                      "title": "Build Orca Notch tab"
                    }
                  }
                ]
              },
              {
                "workspaceKind": "folder-workspace",
                "worktreeId": "folder:b4c58aad-64b8-4a66-9860-d938f3d4bfd2",
                "repo": "Bots",
                "branch": "",
                "bot": "AiSpace管家",
                "displayName": "AiSpace管家",
                "status": "inactive",
                "sidebarStatus": "done",
                "unread": true,
                "isArchived": false,
                "lastActivityAt": 1796372200052,
                "linkedItems": [
                  { "id": "item-1", "status": "needs-you" }
                ],
                "agents": [
                  {
                    "paneKey": "pane-2a",
                    "address": "orca_session_id:2241d2c1-cbb7-42c8-b809-f21dac105972",
                    "orcaSessionId": "2241d2c1-cbb7-42c8-b809-f21dac105972",
                    "state": "done",
                    "agentType": "claude",
                    "prompt": "Check deployment",
                    "lastAssistantMessage": "Deployment complete",
                    "updatedAt": 1796270405770,
                    "activity": {
                      "status": "done",
                      "unread": true,
                      "title": "Deploy check"
                    }
                  }
                ]
              },
              {
                "workspaceKind": "git",
                "worktreeId": "repo-1::/tmp/archived",
                "displayName": "archived-old",
                "status": "inactive",
                "unread": false,
                "isArchived": true,
                "lastActivityAt": 1796000000000,
                "agents": []
              }
            ]
          }
        }
        """

        let parsed = NotchOrcaSupport.parseWorktreesJSON(Data(payload.utf8))
        switch parsed {
        case .success(let items):
            suite.expect(items.count == 2, "archived inactive worktrees are excluded while active ones remain")
            let first = items[0]
            suite.expect(first.displayName == "feat-notch-orca"
                         && !first.isFolderWorkspace
                         && first.cleanBranch == "XbuLee/feat-notch-orca"
                         && first.effectiveState == .working
                         && first.agentBadge == "Antigravity"
                         && first.linkedPR?.badgeText == "PR #42"
                         && first.createdAt == 1796371000.0
                         && first.lastOutputAt == 1796372195.0
                         && first.primaryAgent?.stateStartedAt == 1796372000.0
                         && first.subtitleText.contains("edit_file"),
                         "git worktree fields, linkedPR, millisecond timestamps, and working tool subtitle parse cleanly")
            let second = items[1]
            suite.expect(second.displayName == "AiSpace管家"
                         && second.isFolderWorkspace
                         && second.bot == "AiSpace管家"
                         && second.needsYouCount == 1
                         && second.effectiveState == .needsYou
                         && second.needsAttention
                         && second.agentBadge == "Claude",
                         "folder-workspace, bot metadata, linkedItems needs-you count, and unread flags parse cleanly")
        case .failure(let error):
            suite.expect(false, "expected valid payload to parse, got \(error)")
        }

        // Empty list
        let empty = NotchOrcaSupport.parseWorktreesJSON(Data(#"{"ok":true,"result":{"worktrees":[]}}"#.utf8))
        suite.expect(empty == .success([]), "empty worktrees array parses to empty list")

        // Command error envelope
        let cmdErr = NotchOrcaSupport.parseWorktreesJSON(
            Data(#"{"ok":false,"error":{"code":"unavailable","message":"Orca not running"}}"#.utf8)
        )
        suite.expect(cmdErr == .failure(.commandError("Orca not running")),
                     "ok:false JSON surfaces error message")

        // Malformed / missing fields
        suite.expect(NotchOrcaSupport.parseWorktreesJSON(Data("not json".utf8)) == .failure(.invalidJSON),
                     "malformed JSON fails gracefully with invalidJSON")
        suite.expect(NotchOrcaSupport.parseWorktreesJSON(Data(#"{"ok":true,"result":{}}"#.utf8)) == .failure(.missingWorktrees),
                     "missing worktrees key fails gracefully")
    }

    private static func headlineTitleFormattingContracts(_ suite: TestSuite) {
        let vorssaint = NotchOrcaWorkspaceItem(
            id: "v1", worktreeId: "v1", workspaceKind: "git", displayName: "custom-main",
            repo: "vorssaint-utils", branch: "XbuLee/custom-main", bot: nil,
            status: "working", sidebarStatus: "working", unread: false, needsYouCount: 0,
            lastActivityAt: 100, agents: []
        )
        let projectGraph = NotchOrcaWorkspaceItem(
            id: "p1", worktreeId: "p1", workspaceKind: "git", displayName: "custom-main",
            repo: "project-graph", branch: "XbuLee/custom-main", bot: nil,
            status: "working", sidebarStatus: "working", unread: false, needsYouCount: 0,
            lastActivityAt: 100, agents: []
        )
        let sameName = NotchOrcaWorkspaceItem(
            id: "s1", worktreeId: "s1", workspaceKind: "git", displayName: "vorssaint-utils",
            repo: "vorssaint-utils", branch: "main", bot: nil,
            status: "inactive", sidebarStatus: nil, unread: false, needsYouCount: 0,
            lastActivityAt: 100, agents: []
        )
        let containsRepo = NotchOrcaWorkspaceItem(
            id: "c1", worktreeId: "c1", workspaceKind: "git", displayName: "Vorssaint-Utils / main",
            repo: "vorssaint-utils", branch: "main", bot: nil,
            status: "inactive", sidebarStatus: nil, unread: false, needsYouCount: 0,
            lastActivityAt: 100, agents: []
        )
        let noRepo = NotchOrcaWorkspaceItem(
            id: "n1", worktreeId: "n1", workspaceKind: "git", displayName: "scratch-branch",
            repo: nil, branch: "scratch-branch", bot: nil,
            status: "inactive", sidebarStatus: nil, unread: false, needsYouCount: 0,
            lastActivityAt: 100, agents: []
        )
        let aiSpaceBot = NotchOrcaWorkspaceItem(
            id: "b1", worktreeId: "folder:1", workspaceKind: "folder-workspace", displayName: "AiSpace管家",
            repo: "Bots", branch: nil, bot: "AiSpace管家",
            status: "inactive", sidebarStatus: "done", unread: false, needsYouCount: 0,
            lastActivityAt: 100, agents: []
        )
        let pqcBot = NotchOrcaWorkspaceItem(
            id: "b2", worktreeId: "folder:2", workspaceKind: "folder-workspace", displayName: "PQC诊断专家",
            repo: "Bots", branch: nil, bot: "PQC诊断专家",
            status: "inactive", sidebarStatus: "done", unread: false, needsYouCount: 0,
            lastActivityAt: 100, agents: []
        )

        suite.expect(vorssaint.headlineTitle == "vorssaint-utils · custom-main"
                     && projectGraph.headlineTitle == "project-graph · custom-main",
                     "git worktrees prepend repo name when distinct from displayName to distinguish same-named branches")
        suite.expect(sameName.headlineTitle == "vorssaint-utils"
                     && containsRepo.headlineTitle == "Vorssaint-Utils / main"
                     && noRepo.headlineTitle == "scratch-branch",
                     "git worktrees avoid duplicating repo name when displayName matches or already contains it")
        suite.expect(aiSpaceBot.headlineTitle == "AiSpace管家"
                     && pqcBot.headlineTitle == "PQC诊断专家",
                     "folder-workspace bots keep concise names without prepending Bots repo prefix")
    }

    private static func timestampAndFormattingContracts(_ suite: TestSuite) {
        // Millisecond vs second normalization
        suite.expect(NotchOrcaSupport.parseTimestamp(1796371869014) == 1796371869.014,
                     "millisecond Unix timestamp normalizes to seconds")
        suite.expect(NotchOrcaSupport.parseTimestamp("1796371869000") == 1796371869.0,
                     "numeric string millisecond timestamp normalizes to seconds")
        suite.expect(NotchOrcaSupport.parseTimestamp(1796371869) == 1796371869.0,
                     "second-scale Unix timestamp stays in seconds")
        suite.expect(NotchOrcaSupport.parseTimestamp(NSNull()) == nil
                     && NotchOrcaSupport.parseTimestamp("invalid") == nil
                     && NotchOrcaSupport.parseTimestamp(-5) == nil
                     && NotchOrcaSupport.parseTimestamp(true) == nil,
                     "null, negative, boolean, and malformed timestamps fail safely to nil")

        let en = FeatureStrings.notchOrca(.enUS)
        let zh = FeatureStrings.notchOrca(.zhHans)
        var utc = Calendar(identifier: .gregorian)
        utc.timeZone = TimeZone(identifier: "UTC")!
        let now = utc.date(from: DateComponents(year: 2026, month: 12, day: 4, hour: 15, minute: 30))!
        let nowSec = now.timeIntervalSince1970

        // Working duration formatting
        suite.expect(NotchOrcaSupport.formatWorkingDuration(since: nowSec - 25, now: now, text: zh) == "刚刚",
                     "sub-minute working duration shows justNow")
        suite.expect(NotchOrcaSupport.formatWorkingDuration(since: nowSec - 180, now: now, text: en) == "3m",
                     "minute-range working duration shows Nm")
        suite.expect(NotchOrcaSupport.formatWorkingDuration(since: nowSec - (72 * 60), now: now, text: en) == "1h 12m",
                     "hour-range working duration shows Nh Nm")

        // Relative time formatting
        suite.expect(NotchOrcaSupport.formatRelativeTime(for: nowSec - 20, now: now, text: zh, calendar: utc) == "刚刚",
                     "sub-minute relative time shows justNow")
        suite.expect(NotchOrcaSupport.formatRelativeTime(for: nowSec - 12 * 60, now: now, text: zh, calendar: utc) == "12m 前",
                     "minute-range relative time uses minutesAgoFormat")
        suite.expect(NotchOrcaSupport.formatRelativeTime(for: nowSec - 2 * 3600, now: now, text: en, calendar: utc) == "2h ago",
                     "hour-range relative time uses hoursAgoFormat")
        suite.expect(NotchOrcaSupport.formatRelativeTime(for: nowSec - 26 * 3600, now: now, text: zh, calendar: utc) == "昨天",
                     "previous-day relative time shows yesterday")
        suite.expect(NotchOrcaSupport.formatRelativeTime(for: nowSec - 75 * 3600, now: now, text: en, calendar: utc) == "3d ago",
                     "multi-day relative time uses daysAgoFormat")

        // Exact tooltip time formatting
        suite.expect(NotchOrcaSupport.formatExactTime(nowSec - 30 * 60, now: now, calendar: utc, timeZone: utc.timeZone) == "15:00",
                     "same-day exact time formats as HH:mm")
        suite.expect(NotchOrcaSupport.formatExactTime(nowSec - 30 * 3600, now: now, calendar: utc, timeZone: utc.timeZone) == "12-03 09:30",
                     "earlier-day exact time formats as MM-dd HH:mm")
    }

    private static func timeWindowAndViewModeContracts(_ suite: TestSuite) {
        suite.expect(NotchOrcaSupport.psArguments(for: .oneHour) == ["worktree", "ps", "--since", "1h", "--json"]
                     && NotchOrcaSupport.psArguments(for: .twentyFourHours) == ["worktree", "ps", "--since", "24h", "--json"]
                     && NotchOrcaSupport.psArguments(for: .sevenDays) == ["worktree", "ps", "--since", "7d", "--json"],
                     "time windows map to exact orca worktree ps --since arguments")

        let domain = "com.vorssaint.tests.notch-orca-prefs"
        let defaults = UserDefaults(suiteName: domain)!
        defaults.removePersistentDomain(forName: domain)
        defer { defaults.removePersistentDomain(forName: domain) }

        suite.expect(NotchOrcaViewMode.current(in: defaults) == .board
                     && NotchOrcaTimeWindow.current(in: defaults) == .twentyFourHours,
                     "defaults fall back to board view and 24h window")

        NotchOrcaViewMode.save(.list, in: defaults)
        NotchOrcaTimeWindow.save(.sevenDays, in: defaults)
        suite.expect(NotchOrcaViewMode.current(in: defaults) == .list
                     && NotchOrcaTimeWindow.current(in: defaults) == .sevenDays,
                     "view mode and time window persist via UserDefaults")
    }

    private static func sortingFilterAndGroupingContracts(_ suite: TestSuite) {
        let now = Date(timeIntervalSince1970: 1_700_001_000)
        let idle = NotchOrcaWorkspaceItem(
            id: "idle", worktreeId: "idle", workspaceKind: "git", displayName: "Idle",
            repo: "r", branch: "main", bot: nil, status: "inactive", sidebarStatus: "inactive",
            unread: false, needsYouCount: 0, lastActivityAt: 1_700_000_500, agents: []
        )
        let unread = NotchOrcaWorkspaceItem(
            id: "unread", worktreeId: "unread", workspaceKind: "git", displayName: "Unread",
            repo: "r", branch: "b", bot: nil, status: "inactive", sidebarStatus: "done",
            unread: true, needsYouCount: 0, lastActivityAt: 1_700_000_100, agents: []
        )
        let needsYou = NotchOrcaWorkspaceItem(
            id: "needs", worktreeId: "needs", workspaceKind: "folder-workspace", displayName: "NeedsYou",
            repo: "Bots", branch: nil, bot: "Helper", status: "inactive", sidebarStatus: nil,
            unread: false, needsYouCount: 1, lastActivityAt: 1_700_000_050, agents: []
        )
        let workingOld = NotchOrcaWorkspaceItem(
            id: "w1", worktreeId: "w1", workspaceKind: "git", displayName: "WorkOld",
            repo: "r", branch: "w1", bot: nil, status: "working", sidebarStatus: "working",
            unread: false, needsYouCount: 0, lastActivityAt: 1_700_000_760, agents: []
        )
        let workingNew = NotchOrcaWorkspaceItem(
            id: "w2", worktreeId: "w2", workspaceKind: "git", displayName: "WorkNew",
            repo: "r", branch: "w2", bot: nil, status: "working", sidebarStatus: "working",
            unread: false, needsYouCount: 0, lastActivityAt: 1_700_000_900, agents: []
        )

        let sorted = NotchOrcaSupport.sortItems([idle, unread, workingOld, needsYou, workingNew])
        suite.expect(sorted.map(\.id) == ["w2", "w1", "needs", "unread", "idle"],
                     "items sort by working > needsYou > unread > done/idle, then newest activity first")

        let runningOnly = NotchOrcaSupport.filterItems(sorted, by: .running)
        let attentionOnly = NotchOrcaSupport.filterItems(sorted, by: .attention)
        let allItems = NotchOrcaSupport.filterItems(sorted, by: .all)
        suite.expect(runningOnly.map(\.id) == ["w2", "w1"]
                     && attentionOnly.map(\.id) == ["needs", "unread"]
                     && allItems.count == 5,
                     "status filter chips filter into all, running, and attention sets")

        let groups = NotchOrcaSupport.groupItems([idle, unread, workingOld, needsYou, workingNew])
        suite.expect(groups.map(\.kind) == [.running, .attention, .recent]
                     && groups[0].items.map(\.id) == ["w2", "w1"]
                     && groups[1].items.map(\.id) == ["needs", "unread"]
                     && groups[2].items.map(\.id) == ["idle"],
                     "board view groups items into running, attention, and recent in priority order")

        let summary = NotchOrcaSupport.summarize(sorted, now: now)
        suite.expect(summary.workingCount == 2
                     && summary.attentionCount == 2
                     && summary.totalActiveCount == 5
                     && summary.showsCompactActivity
                     && summary.compactElapsedText == "4m"
                     && summary.compactReading == "2 · 4m · 2",
                     "summary computes counts, earliest working duration, and compact reading")

        let idleSummary = NotchOrcaSupport.summarize([idle], now: now)
        suite.expect(!idleSummary.showsCompactActivity && idleSummary.compactReading.isEmpty,
                     "all-idle summary hides compact activity")
    }

    private static func adaptiveHeightContracts(_ suite: TestSuite) {
        let geometry = NotchGeometry(
            screen: CGRect(x: 0, y: 0, width: 1512, height: 982),
            safeAreaTop: 32,
            cameraWidth: 185,
            layout: .spacious,
            compactSideRoom: 200
        )
        let chrome = geometry.headerTopInset + geometry.headerChromeHeight
        suite.expect(geometry.expandedSize(module: .orca, orcaHeight: 112).height == chrome + 112
                     && geometry.expandedSize(module: .orca, orcaHeight: 900).height == chrome + geometry.contentBudget
                     && geometry.expandedSize(module: .orca, orcaHeight: 0).height == chrome + NotchLayout.emptyHeight
                     && geometry.expandedSize(module: .orca).height == chrome + geometry.contentBudget,
                     "orca expandedSize fits short content, uses emptyHeight for 0, and caps tall content at contentBudget")

        let loadingSnap = NotchOrcaSnapshot.initial
        let unavailableSnap = NotchOrcaSnapshot(connection: .cliUnavailable, items: [], summary: .empty, cliPath: nil, updatedAt: nil)
        let failedSnap = NotchOrcaSnapshot(connection: .failed("offline"), items: [], summary: .empty, cliPath: nil, updatedAt: nil)
        let emptySnap = NotchOrcaSnapshot(connection: .connected, items: [], summary: .empty, cliPath: "/bin/orca", updatedAt: nil)

        suite.expect(NotchOrcaSupport.contentHeight(snapshot: loadingSnap, filter: .all, viewMode: .board, expandedWorkspaceIDs: []) == 0
                     && NotchOrcaSupport.contentHeight(snapshot: unavailableSnap, filter: .all, viewMode: .board, expandedWorkspaceIDs: []) == 0
                     && NotchOrcaSupport.contentHeight(snapshot: emptySnap, filter: .all, viewMode: .board, expandedWorkspaceIDs: []) == 0
                     && NotchOrcaSupport.contentHeight(snapshot: failedSnap, filter: .all, viewMode: .board, expandedWorkspaceIDs: []) == NotchOrcaSupport.failedEmptyHeight,
                     "empty/loading/unavailable Orca states collapse to emptyHeight while failed state leaves room for retry")

        let agent1 = NotchOrcaAgent(
            id: "a1", state: "working", agentType: "codex", prompt: nil, taskTitle: "Fix layout",
            displayName: "Worker 1", conversationName: nil, toolName: "edit_file", toolInput: nil,
            lastAssistantMessage: "Editing NotchOrcaView", address: "term_1", orcaSessionId: nil,
            activityStatus: "working", activityUnread: false, activityTitle: nil, updatedAt: 200
        )
        let agent2 = NotchOrcaAgent(
            id: "a2", state: "done", agentType: "claude", prompt: nil, taskTitle: "Review",
            displayName: "Worker 2", conversationName: nil, toolName: nil, toolInput: nil,
            lastAssistantMessage: "Approved", address: "term_2", orcaSessionId: nil,
            activityStatus: "done", activityUnread: false, activityTitle: nil, updatedAt: 150
        )
        let workingMulti = NotchOrcaWorkspaceItem(
            id: "w1", worktreeId: "repo::/w1", workspaceKind: "git", displayName: "custom-main",
            repo: "vorssaint-utils", branch: "custom-main", bot: nil, status: "working", sidebarStatus: "working",
            unread: false, needsYouCount: 0, lastActivityAt: 200, agents: [agent1, agent2]
        )
        let workingSecond = NotchOrcaWorkspaceItem(
            id: "w2", worktreeId: "repo::/w2", workspaceKind: "git", displayName: "custom-main",
            repo: "project-graph", branch: "custom-main", bot: nil, status: "working", sidebarStatus: "working",
            unread: false, needsYouCount: 0, lastActivityAt: 190, agents: [agent1]
        )
        let attentionItem = NotchOrcaWorkspaceItem(
            id: "att1", worktreeId: "folder:1", workspaceKind: "folder-workspace", displayName: "AiSpace管家",
            repo: "Bots", branch: nil, bot: "AiSpace管家", status: "inactive", sidebarStatus: "done",
            unread: true, needsYouCount: 1, lastActivityAt: 180, agents: []
        )

        let oneItemSnap = NotchOrcaSnapshot(connection: .connected, items: [workingMulti], summary: NotchOrcaSupport.summarize([workingMulti]), cliPath: "/bin/orca", updatedAt: nil)
        let twoSameGroupSnap = NotchOrcaSnapshot(connection: .connected, items: [workingMulti, workingSecond], summary: NotchOrcaSupport.summarize([workingMulti, workingSecond]), cliPath: "/bin/orca", updatedAt: nil)
        let multiGroupSnap = NotchOrcaSnapshot(connection: .connected, items: [workingMulti, workingSecond, attentionItem], summary: NotchOrcaSupport.summarize([workingMulti, workingSecond, attentionItem]), cliPath: "/bin/orca", updatedAt: nil)

        let oneBoard = NotchOrcaSupport.contentHeight(snapshot: oneItemSnap, filter: .all, viewMode: .board, expandedWorkspaceIDs: [])
        let twoBoard = NotchOrcaSupport.contentHeight(snapshot: twoSameGroupSnap, filter: .all, viewMode: .board, expandedWorkspaceIDs: [])
        let multiBoardAll = NotchOrcaSupport.contentHeight(snapshot: multiGroupSnap, filter: .all, viewMode: .board, expandedWorkspaceIDs: [])
        let multiBoardRunning = NotchOrcaSupport.contentHeight(snapshot: multiGroupSnap, filter: .running, viewMode: .board, expandedWorkspaceIDs: [])
        let multiBoardExpanded = NotchOrcaSupport.contentHeight(snapshot: multiGroupSnap, filter: .running, viewMode: .board, expandedWorkspaceIDs: ["w1"])
        let filterEmpty = NotchOrcaSupport.contentHeight(snapshot: oneItemSnap, filter: .attention, viewMode: .board, expandedWorkspaceIDs: [])

        suite.expect(oneBoard > 0 && oneBoard < geometry.contentBudget
                     && twoBoard == oneBoard
                     && multiBoardAll > multiBoardRunning
                     && multiBoardExpanded > multiBoardRunning
                     && filterEmpty == 0,
                     "board contentHeight fits compactly, pairs two items per row, shrinks on filter, grows on expanded sub-sessions, and returns 0 when filtered empty")

        let listCollapsed = NotchOrcaSupport.contentHeight(snapshot: multiGroupSnap, filter: .all, viewMode: .list, expandedWorkspaceIDs: [])
        let listExpanded = NotchOrcaSupport.contentHeight(snapshot: multiGroupSnap, filter: .all, viewMode: .list, expandedWorkspaceIDs: ["w1"])
        let listRunning = NotchOrcaSupport.contentHeight(snapshot: multiGroupSnap, filter: .running, viewMode: .list, expandedWorkspaceIDs: [])
        suite.expect(listCollapsed > 0 && listExpanded > listCollapsed && listRunning < listCollapsed,
                     "list contentHeight adapts to filter selection and expanded sub-sessions")

        let manyItems = (0..<12).map { idx in
            NotchOrcaWorkspaceItem(
                id: "m\(idx)", worktreeId: "repo::/m\(idx)", workspaceKind: "git", displayName: "branch-\(idx)",
                repo: "repo", branch: "branch-\(idx)", bot: nil, status: "working", sidebarStatus: "working",
                unread: false, needsYouCount: 0, lastActivityAt: TimeInterval(1000 - idx), agents: [agent1]
            )
        }
        let manySnap = NotchOrcaSnapshot(connection: .connected, items: manyItems, summary: NotchOrcaSupport.summarize(manyItems), cliPath: "/bin/orca", updatedAt: nil)
        let manyHeight = NotchOrcaSupport.contentHeight(snapshot: manySnap, filter: .all, viewMode: .board, expandedWorkspaceIDs: [])
        suite.expect(manyHeight > geometry.contentBudget
                     && geometry.expandedSize(module: .orca, orcaHeight: manyHeight).height == chrome + geometry.contentBudget,
                     "tall Orca lists exceed budget and clamp to contentBudget for internal scrolling")

        let updatedTimestamps = NotchOrcaWorkspaceItem(
            id: "w1", worktreeId: "repo::/w1", workspaceKind: "git", displayName: "custom-main",
            repo: "vorssaint-utils", branch: "custom-main", bot: nil, status: "working", sidebarStatus: "working",
            unread: false, needsYouCount: 0, lastActivityAt: 999, lastOutputAt: 1005, agents: [agent1, agent2]
        )
        let polledSnap = NotchOrcaSnapshot(connection: .connected, items: [updatedTimestamps], summary: NotchOrcaSupport.summarize([updatedTimestamps]), cliPath: "/bin/orca", updatedAt: Date())
        let keyBefore = NotchOrcaLayoutKey(snapshot: oneItemSnap, filter: .all, viewMode: .board, expandedWorkspaceIDs: [])
        let keyAfterPoll = NotchOrcaLayoutKey(snapshot: polledSnap, filter: .all, viewMode: .board, expandedWorkspaceIDs: [])
        let keyAfterExpand = NotchOrcaLayoutKey(snapshot: polledSnap, filter: .all, viewMode: .board, expandedWorkspaceIDs: ["w1"])
        let keyAfterMode = NotchOrcaLayoutKey(snapshot: polledSnap, filter: .all, viewMode: .list, expandedWorkspaceIDs: [])
        suite.expect(keyBefore == keyAfterPoll
                     && keyBefore != keyAfterExpand
                     && keyBefore != keyAfterMode,
                     "NotchOrcaLayoutKey ignores volatile timestamp ticks while detecting expansion and view mode changes")
    }

    private static func pollingContracts(_ suite: TestSuite) {
        suite.expect(NotchOrcaSupport.pollingInterval(enabled: false, expanded: true, hasWorkingTasks: true) == nil,
                     "disabled module stops polling completely")
        suite.expect(NotchOrcaSupport.pollingInterval(enabled: true, expanded: true, hasWorkingTasks: false)
                        == NotchOrcaSupport.activePollingInterval,
                     "expanded notch polls at active frequency even when idle")
        suite.expect(NotchOrcaSupport.pollingInterval(enabled: true, expanded: false, hasWorkingTasks: true)
                        == NotchOrcaSupport.activePollingInterval,
                     "collapsed notch with working tasks polls at active frequency")
        suite.expect(NotchOrcaSupport.pollingInterval(enabled: true, expanded: false, hasWorkingTasks: false)
                        == NotchOrcaSupport.idlePollingInterval,
                     "collapsed idle notch backs off to idle polling frequency")
    }

    private static func jumpActionAndMultiSessionContracts(_ suite: TestSuite) {
        suite.expect(NotchOrcaSupport.isTerminalHandle("term_12345")
                     && NotchOrcaSupport.isTerminalHandle("pane-terminal-1")
                     && !NotchOrcaSupport.isTerminalHandle("orca_session_id:abc-123")
                     && !NotchOrcaSupport.isTerminalHandle("ORCA_SESSION_ID:abc-123")
                     && !NotchOrcaSupport.isTerminalHandle("   ")
                     && !NotchOrcaSupport.isTerminalHandle(nil),
                     "isTerminalHandle distinguishes real terminal handles from orca_session_id handles")

        let agentWithSessionAddress = NotchOrcaAgent(
            id: "a1", state: "working", agentType: "codex", prompt: nil, taskTitle: "Refactor API",
            displayName: nil, conversationName: nil, toolName: "execute", toolInput: "swift test",
            lastAssistantMessage: nil, address: "orca_session_id:abc-123", orcaSessionId: "abc-123",
            paneKey: "pane-a1", activityStatus: "working", activityUnread: false, activityTitle: nil,
            stateStartedAt: 1_700_000_000, updatedAt: 1_700_000_100
        )
        let agentWithTerminalHandle = NotchOrcaAgent(
            id: "a2", state: "done", agentType: "claude", prompt: "Summarize PR", taskTitle: nil,
            displayName: "PR Review", conversationName: nil, toolName: nil,
            lastAssistantMessage: "Looks good", address: "term_98765", orcaSessionId: nil,
            paneKey: "pane-a2", activityStatus: "done", activityUnread: true,
            activityTitle: nil, stateStartedAt: 1_699_999_000, updatedAt: 1_699_999_500
        )
        let multiAgentWorkspace = NotchOrcaWorkspaceItem(
            id: "wt1", worktreeId: "repo::/path", workspaceKind: "git", displayName: "wt1",
            repo: "r", branch: "main", bot: nil, status: "working", sidebarStatus: nil,
            unread: false, needsYouCount: 0, lastActivityAt: 1_700_000_100,
            agents: [agentWithTerminalHandle, agentWithSessionAddress]
        )

        suite.expect(multiAgentWorkspace.sortedAgents.map(\.id) == ["a1", "a2"],
                     "multi-agent workspace sorts working sub-sessions ahead of done sub-sessions")

        let workspaceAction = NotchOrcaSupport.jumpAction(for: multiAgentWorkspace)
        suite.expect(workspaceAction == .worktreeActivate(worktreeId: "repo::/path")
                     && NotchOrcaSupport.cliArguments(for: workspaceAction) == ["worktree", "activate", "--worktree", "id:repo::/path"],
                     "git workspace whose primary agent is orca_session_id routes to worktree activate")

        let sessionAgentAction = NotchOrcaSupport.jumpAction(for: agentWithSessionAddress, in: multiAgentWorkspace)
        suite.expect(sessionAgentAction == .worktreeActivate(worktreeId: "repo::/path"),
                     "chat session sub-row in git worktree routes to worktree activate instead of terminal switch")

        let terminalAgentAction = NotchOrcaSupport.jumpAction(for: agentWithTerminalHandle, in: multiAgentWorkspace)
        suite.expect(terminalAgentAction == .terminalSwitch(handle: "term_98765")
                     && NotchOrcaSupport.cliArguments(for: terminalAgentAction) == ["terminal", "switch", "--terminal", "term_98765"],
                     "sub-session with real term_ handle routes to terminal switch")

        let terminalPrimaryWorkspace = NotchOrcaWorkspaceItem(
            id: "wt-term", worktreeId: "repo::/path-term", workspaceKind: "git", displayName: "wt-term",
            repo: "r", branch: "main", bot: nil, status: "done", sidebarStatus: nil,
            unread: false, needsYouCount: 0, lastActivityAt: 1_700_000_000,
            agents: [agentWithTerminalHandle]
        )
        suite.expect(NotchOrcaSupport.jumpAction(for: terminalPrimaryWorkspace) == .terminalSwitch(handle: "term_98765")
                     && NotchOrcaSupport.fallbackWorktreeId(for: terminalPrimaryWorkspace) == "repo::/path-term",
                     "workspace with real term_ primary handle routes to terminal switch and keeps git worktree fallback")

        let agentSessionOnly = NotchOrcaAgent(
            id: "a3", state: "done", agentType: "claude", prompt: nil, taskTitle: nil,
            displayName: nil, conversationName: nil, toolName: nil, lastAssistantMessage: nil,
            address: nil, orcaSessionId: "def-456",
            activityStatus: nil, activityUnread: false, activityTitle: nil, updatedAt: 10
        )
        let folderWithSession = NotchOrcaWorkspaceItem(
            id: "wt2", worktreeId: "folder:1", workspaceKind: "folder-workspace", displayName: "Bot",
            repo: "Bots", branch: nil, bot: "Bot", status: "done", sidebarStatus: nil,
            unread: false, needsYouCount: 0, lastActivityAt: 10, agents: [agentSessionOnly]
        )
        suite.expect(NotchOrcaSupport.jumpAction(for: folderWithSession) == .openAppOnly
                     && NotchOrcaSupport.jumpAction(for: agentSessionOnly, in: folderWithSession) == .openAppOnly
                     && NotchOrcaSupport.fallbackWorktreeId(for: folderWithSession) == nil,
                     "folder-workspace with orca_session_id routes to openAppOnly with no worktree fallback")

        let folderWithTerminal = NotchOrcaWorkspaceItem(
            id: "wt2-term", worktreeId: "folder:2", workspaceKind: "folder-workspace", displayName: "BotTerm",
            repo: "Bots", branch: nil, bot: "BotTerm", status: "done", sidebarStatus: nil,
            unread: false, needsYouCount: 0, lastActivityAt: 10, agents: [agentWithTerminalHandle]
        )
        suite.expect(NotchOrcaSupport.jumpAction(for: folderWithTerminal) == .terminalSwitch(handle: "term_98765")
                     && NotchOrcaSupport.fallbackWorktreeId(for: folderWithTerminal) == nil,
                     "folder-workspace with real term_ handle still uses terminal switch without git fallback")

        let gitNoAgents = NotchOrcaWorkspaceItem(
            id: "wt3", worktreeId: "repo::/path3", workspaceKind: "git", displayName: "wt3",
            repo: "r", branch: "main", bot: nil, status: "inactive", sidebarStatus: nil,
            unread: false, needsYouCount: 0, lastActivityAt: 10, agents: []
        )
        let activateAction = NotchOrcaSupport.jumpAction(for: gitNoAgents)
        suite.expect(activateAction == .worktreeActivate(worktreeId: "repo::/path3")
                     && NotchOrcaSupport.cliArguments(for: activateAction) == ["worktree", "activate", "--worktree", "id:repo::/path3"],
                     "git worktree without agent handle falls back to worktree activate")

        let folderNoAgents = NotchOrcaWorkspaceItem(
            id: "f1", worktreeId: "folder:9", workspaceKind: "folder-workspace", displayName: "Folder",
            repo: "Bots", branch: nil, bot: "Helper", status: "inactive", sidebarStatus: nil,
            unread: false, needsYouCount: 0, lastActivityAt: 10, agents: []
        )
        let folderAction = NotchOrcaSupport.jumpAction(for: folderNoAgents)
        suite.expect(folderAction == .openAppOnly && NotchOrcaSupport.cliArguments(for: folderAction).isEmpty,
                     "folder-workspace without agent handle only activates Orca app")
    }

    private static func compactStripAndWidthContracts(_ suite: TestSuite) {
        let now = Date(timeIntervalSince1970: 1_700_005_000)
        suite.expect(NotchOrcaSupport.formatCompactElapsed(since: now.timeIntervalSince1970 - 30, now: now) == "<1m"
                     && NotchOrcaSupport.formatCompactElapsed(since: now.timeIntervalSince1970 - 240, now: now) == "4m"
                     && NotchOrcaSupport.formatCompactElapsed(since: now.timeIntervalSince1970 - 4320, now: now) == "1h 12m",
                     "compact strip elapsed text formats cleanly for seconds, minutes, and hours")

        let capsuleGeometry = NotchGeometry(
            screen: CGRect(x: 0, y: 0, width: 1512, height: 982),
            safeAreaTop: 0,
            cameraWidth: 0,
            layout: .compact,
            menuBarHeight: 24,
            compactSideRoom: 180,
            silhouette: .capsule
        )
        let shortSurface = NotchCapsuleLayout.orcaSurface(reading: "2", geometry: capsuleGeometry)
        let timedSurface = NotchCapsuleLayout.orcaSurface(reading: "2 · 1h 12m", geometry: capsuleGeometry)
        suite.expect(timedSurface.width > shortSurface.width,
                     "orcaSurface expands width to fit compact working duration without truncation")

        let notchedGeometry = NotchGeometry(
            screen: CGRect(x: 0, y: 0, width: 1512, height: 982),
            safeAreaTop: 38,
            cameraWidth: 200,
            layout: .compact,
            menuBarHeight: 38,
            compactSideRoom: 180
        )
        let compactGeom = notchedGeometry.compactOrcaGeometry(wing: 120)
        suite.expect(compactGeom.compactActivityWingWidth >= 110
                     && NotchOrcaSupport.stripWingRange.upperBound >= 120,
                     "compactOrcaGeometry accommodates wider timed strip wings")
    }

    private static func cliPathContracts(_ suite: TestSuite) {
        let paths = NotchOrcaSupport.candidateCLIPaths(environment: [
            "ORCA_CLI_COMMAND": "/custom/bin/orca",
            "PATH": "/opt/homebrew/bin:/usr/bin:/Applications/Orca.app/Contents/Resources/bin"
        ])
        suite.expect(paths.first == "/custom/bin/orca",
                     "ORCA_CLI_COMMAND takes top priority")
        suite.expect(paths.contains("/Applications/Orca.app/Contents/Resources/bin/orca")
                     && paths.contains("/opt/homebrew/bin/orca")
                     && paths.contains("/usr/local/bin/orca"),
                     "standard Orca app and Homebrew paths are included")
        suite.expect(Set(paths).count == paths.count,
                     "candidate CLI paths are deduplicated")
    }

    private static func gateAndLocalizationContracts(_ suite: TestSuite) {
        let domain = "com.vorssaint.tests.notch-orca"
        let defaults = UserDefaults(suiteName: domain)!
        defaults.removePersistentDomain(forName: domain)
        defer { defaults.removePersistentDomain(forName: domain) }
        defaults.set(true, forKey: AppFeature.notch.availabilityKey)
        defaults.set(true, forKey: DefaultsKey.notchEnabled)
        defaults.set(true, forKey: DefaultsKey.notchOrcaEnabled)
        suite.expect(NotchOrcaSupport.isEnabled(in: defaults)
                     && NotchSupport.modules(in: defaults).contains(.orca),
                     "Orca module is enabled and listed when both notch and orca toggles are on")

        defaults.set(false, forKey: DefaultsKey.notchOrcaEnabled)
        suite.expect(!NotchOrcaSupport.isEnabled(in: defaults)
                     && !NotchSupport.modules(in: defaults).contains(.orca),
                     "turning off notchOrcaEnabled disables the module and removes it from Notch modules")

        let english = FeatureStrings.notchOrca(.enUS)
        for language in AppLanguage.allCases {
            LocalizationTests.check(FeatureStrings.notchOrca(language), against: english,
                                    name: "notchOrca(\(language.rawValue))", suite: suite)
        }
    }
}

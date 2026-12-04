// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Vorssaint

import Foundation

enum NotchOrcaTests {
    static func run(_ suite: TestSuite) {
        parsingContracts(suite)
        sortingAndSummaryContracts(suite)
        pollingContracts(suite)
        jumpActionContracts(suite)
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
                "lastActivityAt": 1796372191291,
                "linkedItems": [],
                "agents": [
                  {
                    "address": "orca_session_id:886fa0a0-9d14-4921-919d-fa9d879030cd",
                    "orcaSessionId": "886fa0a0-9d14-4921-919d-fa9d879030cd",
                    "state": "working",
                    "agentType": "antigravity",
                    "taskTitle": "Build Orca Notch tab",
                    "toolName": "edit_file",
                    "lastAssistantMessage": "Applying changes",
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
                         && first.subtitleText.contains("edit_file"),
                         "git worktree fields, branch prefix stripping, and working tool subtitle parse cleanly")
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

    private static func sortingAndSummaryContracts(_ suite: TestSuite) {
        let idle = NotchOrcaWorkspaceItem(
            id: "idle", worktreeId: "idle", workspaceKind: "git", displayName: "Idle",
            repo: "r", branch: "main", bot: nil, status: "inactive", sidebarStatus: "inactive",
            unread: false, needsYouCount: 0, lastActivityAt: 500, agents: []
        )
        let unread = NotchOrcaWorkspaceItem(
            id: "unread", worktreeId: "unread", workspaceKind: "git", displayName: "Unread",
            repo: "r", branch: "b", bot: nil, status: "inactive", sidebarStatus: "done",
            unread: true, needsYouCount: 0, lastActivityAt: 100, agents: []
        )
        let needsYou = NotchOrcaWorkspaceItem(
            id: "needs", worktreeId: "needs", workspaceKind: "folder-workspace", displayName: "NeedsYou",
            repo: "Bots", branch: nil, bot: "Helper", status: "inactive", sidebarStatus: nil,
            unread: false, needsYouCount: 1, lastActivityAt: 50, agents: []
        )
        let workingOld = NotchOrcaWorkspaceItem(
            id: "w1", worktreeId: "w1", workspaceKind: "git", displayName: "WorkOld",
            repo: "r", branch: "w1", bot: nil, status: "working", sidebarStatus: "working",
            unread: false, needsYouCount: 0, lastActivityAt: 200, agents: []
        )
        let workingNew = NotchOrcaWorkspaceItem(
            id: "w2", worktreeId: "w2", workspaceKind: "git", displayName: "WorkNew",
            repo: "r", branch: "w2", bot: nil, status: "working", sidebarStatus: "working",
            unread: false, needsYouCount: 0, lastActivityAt: 900, agents: []
        )

        let sorted = NotchOrcaSupport.sortItems([idle, unread, workingOld, needsYou, workingNew])
        suite.expect(sorted.map(\.id) == ["w2", "w1", "needs", "unread", "idle"],
                     "items sort by working > needsYou > unread > done/idle, then newest activity first")

        let summary = NotchOrcaSupport.summarize(sorted)
        suite.expect(summary.workingCount == 2
                     && summary.attentionCount == 2
                     && summary.totalActiveCount == 5
                     && summary.showsCompactActivity
                     && summary.compactReading == "2·2",
                     "summary counts working, attention, total active, and compact reading")

        let idleSummary = NotchOrcaSupport.summarize([idle])
        suite.expect(!idleSummary.showsCompactActivity && idleSummary.compactReading.isEmpty,
                     "all-idle summary hides compact activity")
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

    private static func jumpActionContracts(_ suite: TestSuite) {
        let agentWithAddress = NotchOrcaAgent(
            id: "a1", state: "working", agentType: "codex", prompt: nil, taskTitle: nil,
            displayName: nil, conversationName: nil, toolName: nil, lastAssistantMessage: nil,
            address: "orca_session_id:abc-123", orcaSessionId: "abc-123",
            activityStatus: nil, activityUnread: false, activityTitle: nil, updatedAt: 10
        )
        let withTerminal = NotchOrcaWorkspaceItem(
            id: "wt1", worktreeId: "repo::/path", workspaceKind: "git", displayName: "wt1",
            repo: "r", branch: "main", bot: nil, status: "working", sidebarStatus: nil,
            unread: false, needsYouCount: 0, lastActivityAt: 10, agents: [agentWithAddress]
        )
        let termAction = NotchOrcaSupport.jumpAction(for: withTerminal)
        suite.expect(termAction == .terminalSwitch(handle: "orca_session_id:abc-123")
                     && NotchOrcaSupport.cliArguments(for: termAction) == ["terminal", "switch", "--terminal", "orca_session_id:abc-123"],
                     "session address prefers terminal switch")

        let agentSessionOnly = NotchOrcaAgent(
            id: "a2", state: "done", agentType: "claude", prompt: nil, taskTitle: nil,
            displayName: nil, conversationName: nil, toolName: nil, lastAssistantMessage: nil,
            address: nil, orcaSessionId: "def-456",
            activityStatus: nil, activityUnread: false, activityTitle: nil, updatedAt: 10
        )
        let withSessionOnly = NotchOrcaWorkspaceItem(
            id: "wt2", worktreeId: "folder:1", workspaceKind: "folder-workspace", displayName: "Bot",
            repo: "Bots", branch: nil, bot: "Bot", status: "done", sidebarStatus: nil,
            unread: false, needsYouCount: 0, lastActivityAt: 10, agents: [agentSessionOnly]
        )
        let sessionAction = NotchOrcaSupport.jumpAction(for: withSessionOnly)
        suite.expect(sessionAction == .terminalSwitch(handle: "orca_session_id:def-456"),
                     "bare orcaSessionId is normalized with orca_session_id: prefix")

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

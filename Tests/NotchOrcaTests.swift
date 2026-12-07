// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Vorssaint

import CoreGraphics
import Foundation

enum NotchOrcaTests {
    static func run(_ suite: TestSuite) {
        flatTaskExtractionContracts(suite)
        strictTimeWindowFilteringContracts(suite)
        staleWorkingDegradationContracts(suite)
        textSanitizerContracts(suite)
        timestampAndFormattingContracts(suite)
        timeWindowAndViewModeContracts(suite)
        mutuallyExclusiveBucketsAndCountsContracts(suite)
        adaptiveHeightContracts(suite)
        pollingContracts(suite)
        jumpActionContracts(suite)
        compactStripAndWidthContracts(suite)
        cliPathContracts(suite)
        gateAndLocalizationContracts(suite)
    }

    private static func flatTaskExtractionContracts(_ suite: TestSuite) {
        let now = Date(timeIntervalSince1970: 1_796_637_000)
        let nowMs = Int64(now.timeIntervalSince1970 * 1000)

        let payload = """
        {
          "id": "req-1",
          "ok": true,
          "result": {
            "worktrees": [
              {
                "workspaceKind": "git",
                "worktreeId": "repo-1::/tmp/custom-main",
                "repo": "vorssaint-utils",
                "branch": "refs/heads/XbuLee/custom-main",
                "displayName": "custom-main",
                "status": "working",
                "sidebarStatus": "working",
                "unread": false,
                "isArchived": false,
                "createdAt": \(nowMs - 8 * 3600 * 1000),
                "lastActivityAt": \(nowMs - 60 * 1000),
                "lastOutputAt": \(nowMs - 30 * 1000),
                "linkedPR": {
                  "number": 42,
                  "title": "Upgrade Orca dashboard",
                  "state": "OPEN",
                  "url": "https://github.com/example/repo/pull/42"
                },
                "linkedItems": [],
                "agents": [
                  {
                    "paneKey": "pane-old",
                    "address": "orca_session_id:old-1",
                    "orcaSessionId": "old-1",
                    "state": "done",
                    "agentType": "antigravity",
                    "conversationName": "旧的已完成任务",
                    "lastAssistantMessage": "Done earlier",
                    "updatedAt": \(nowMs - 48 * 3600 * 1000),
                    "activity": { "status": "done", "unread": false }
                  },
                  {
                    "paneKey": "pane-live",
                    "address": "orca_session_id:live-1",
                    "orcaSessionId": "live-1",
                    "state": "working",
                    "agentType": "antigravity",
                    "taskTitle": "重构刘海 Orca 面板",
                    "toolName": "edit_file",
                    "toolInput": "NotchOrcaView.swift",
                    "lastAssistantMessage": "正在写入 **NotchOrcaView.swift**",
                    "stateStartedAt": \(nowMs - 3 * 60 * 1000),
                    "updatedAt": \(nowMs - 20 * 1000),
                    "activity": {
                      "status": "working",
                      "unread": true,
                      "title": "重构刘海 Orca 面板"
                    }
                  }
                ]
              },
              {
                "workspaceKind": "git",
                "worktreeId": "repo-2::/tmp/bare-main",
                "repo": "project-graph",
                "branch": "refs/heads/custom-main",
                "displayName": "custom-main",
                "status": "inactive",
                "sidebarStatus": "done",
                "unread": false,
                "isArchived": false,
                "lastActivityAt": \(nowMs - 10 * 60 * 1000),
                "agents": []
              },
              {
                "workspaceKind": "folder-workspace",
                "worktreeId": "folder:aispace",
                "repo": "Bots",
                "branch": "",
                "bot": "AiSpace管家",
                "displayName": "AiSpace管家",
                "status": "inactive",
                "sidebarStatus": "done",
                "unread": true,
                "isArchived": false,
                "lastActivityAt": \(nowMs - 60 * 1000),
                "linkedItems": [],
                "agents": [
                  {
                    "paneKey": "bot-1",
                    "address": "orca_session_id:bot-old",
                    "orcaSessionId": "bot-old",
                    "state": "done",
                    "agentType": "claude",
                    "displayName": "AiSpace管家",
                    "conversationName": "AiSpace管家",
                    "prompt": "三天前的旧聊天",
                    "updatedAt": \(nowMs - 72 * 3600 * 1000),
                    "activity": { "status": "done", "unread": false, "title": "AiSpace管家" }
                  },
                  {
                    "paneKey": "bot-2",
                    "address": "orca_session_id:bot-recent-1",
                    "orcaSessionId": "bot-recent-1",
                    "state": "done",
                    "agentType": "claude",
                    "displayName": "AiSpace管家",
                    "conversationName": "AiSpace管家",
                    "prompt": "🚀 帮我检查 [部署流水线](item:31) 的镜像状态。顺便看看磁盘空间。",
                    "lastAssistantMessage": "### 巡检结论\\n**镜像正常**，磁盘剩余 `42%`",
                    "updatedAt": \(nowMs - 5 * 60 * 1000),
                    "activity": { "status": "done", "unread": false, "title": "AiSpace管家" }
                  },
                  {
                    "paneKey": "bot-3",
                    "address": "orca_session_id:bot-recent-2",
                    "orcaSessionId": "bot-recent-2",
                    "state": "done",
                    "agentType": "claude",
                    "displayName": "AiSpace管家",
                    "conversationName": "AiSpace管家",
                    "prompt": "整理今天的需求清单",
                    "lastAssistantMessage": "已整理 3 条待办",
                    "updatedAt": \(nowMs - 2 * 60 * 1000),
                    "activity": { "status": "done", "unread": false, "title": "AiSpace管家" }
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
                "lastActivityAt": \(nowMs - 10 * 60 * 1000),
                "agents": []
              }
            ]
          }
        }
        """

        let parsed = NotchOrcaSupport.parseWorktreesJSON(Data(payload.utf8), window: .oneHour, now: now)
        switch parsed {
        case .success(let tasks):
            // Expected:
            // 1. vorssaint-utils live working task (.running, NOT double-counted as attention even though activity.unread == true)
            // 2. bot-recent-2 (done with unread workspace -> .recent with isUnread == true, NOT .attention)
            // 3. bot-recent-1 (done within 1h -> .recent, isUnread == false)
            // 4. project-graph · custom-main (idle within 1h -> .recent)
            suite.expect(tasks.count == 4, "flattens git and bot workspaces into 4 clean in-window tasks, excluding archived and stale sessions")

            let botUnreadDone = tasks.first { $0.id.contains("bot-recent-2") }
            suite.expect(botUnreadDone?.sourceLabel == "AiSpace管家"
                         && botUnreadDone?.title == "整理今天的需求清单"
                         && botUnreadDone?.shortTitle == "整理今天的需求清单"
                         && botUnreadDone?.compactTag == "AiSpace管家"
                         && botUnreadDone?.state == .done
                         && botUnreadDone?.groupKind == .recent
                         && botUnreadDone?.isUnread == true
                         && botUnreadDone?.jumpAction == .openAppOnly,
                         "finished unread bot task stays in recent with isUnread=true instead of masquerading as needsYou")

            let botRecent = tasks.first { $0.id.contains("bot-recent-1") }
            suite.expect(botRecent?.sourceLabel == "AiSpace管家"
                         && botRecent?.title == "帮我检查 部署流水线 的镜像状态"
                         && botRecent?.subtitle == "巡检结论 镜像正常，磁盘剩余 42%"
                         && botRecent?.state == .done
                         && botRecent?.isUnread == false,
                         "bot task sanitizes emoji, markdown links, headings, bold, and backticks in both title and subtitle")

            let liveGit = tasks.first { $0.id.contains("live-1") }
            suite.expect(liveGit?.title == "vorssaint-utils · 重构刘海 Orca 面板"
                         && liveGit?.shortTitle == "重构刘海 Orca 面板"
                         && liveGit?.compactTag == "vorssaint-utils"
                         && liveGit?.state == .working
                         && liveGit?.isUnread == false
                         && liveGit?.subtitle == "正在写入 NotchOrcaView.swift"
                         && !(liveGit?.subtitle.contains("edit_file") ?? true)
                         && liveGit?.toolName == "edit_file"
                         && liveGit?.linkedPR?.badgeText == "PR #42"
                         && liveGit?.workingStartedAt == Double(nowMs - 3 * 60 * 1000) / 1000.0
                         && liveGit?.isPreciseJump == true,
                         "git task strips redundant repo prefix for compact shortTitle while preserving repo compactTag and full tooltip details")

            let bareGit = tasks.first { $0.worktreeId == "repo-2::/tmp/bare-main" }
            suite.expect(bareGit?.title == "project-graph · custom-main"
                         && bareGit?.shortTitle == "custom-main"
                         && bareGit?.compactTag == "project-graph",
                         "git worktree without agents keeps repo in full title and compactTag")

            let summary = NotchOrcaSupport.summarize(tasks, now: now)
            suite.expect(summary.attentionCount == 0 && summary.workingCount == 1 && summary.recentCount == 3,
                         "unread done tasks do not inflate attentionCount")

        case .failure(let error):
            suite.expect(false, "expected valid payload to parse, got \(error)")
        }

        // Empty / error envelopes
        let empty = NotchOrcaSupport.parseWorktreesJSON(Data(#"{"ok":true,"result":{"worktrees":[]}}"#.utf8))
        suite.expect(empty == .success([]), "empty worktrees array parses to empty list")

        let cmdErr = NotchOrcaSupport.parseWorktreesJSON(
            Data(#"{"ok":false,"error":{"code":"unavailable","message":"Orca not running"}}"#.utf8)
        )
        suite.expect(cmdErr == .failure(.commandError("Orca not running")),
                     "ok:false JSON surfaces error message")

        suite.expect(NotchOrcaSupport.parseWorktreesJSON(Data("not json".utf8)) == .failure(.invalidJSON),
                     "malformed JSON fails gracefully with invalidJSON")
        suite.expect(NotchOrcaSupport.parseWorktreesJSON(Data(#"{"ok":true,"result":{}}"#.utf8)) == .failure(.missingWorktrees),
                     "missing worktrees key fails gracefully")
    }

    private static func strictTimeWindowFilteringContracts(_ suite: TestSuite) {
        let now = Date(timeIntervalSince1970: 1_796_637_000)
        let nowMs = Int64(now.timeIntervalSince1970 * 1000)

        let payload = """
        {
          "ok": true,
          "result": {
            "worktrees": [
              {
                "workspaceKind": "git",
                "worktreeId": "wt-recent",
                "repo": "app",
                "displayName": "fix-bug",
                "status": "inactive",
                "lastActivityAt": \(nowMs - 20 * 60 * 1000),
                "agents": [
                  {
                    "address": "orca_session_id:a-20m",
                    "state": "done",
                    "taskTitle": "20分钟前任务",
                    "updatedAt": \(nowMs - 20 * 60 * 1000)
                  }
                ]
              },
              {
                "workspaceKind": "folder-workspace",
                "worktreeId": "folder:bot-old",
                "repo": "Bots",
                "bot": "AiSpace管家",
                "displayName": "AiSpace管家",
                "status": "inactive",
                "lastActivityAt": \(nowMs - 7 * 3600 * 1000),
                "agents": [
                  {
                    "address": "orca_session_id:a-7h",
                    "state": "done",
                    "displayName": "AiSpace管家",
                    "prompt": "7小时前的聊天",
                    "updatedAt": \(nowMs - 7 * 3600 * 1000)
                  },
                  {
                    "address": "orca_session_id:a-2d",
                    "state": "done",
                    "displayName": "AiSpace管家",
                    "prompt": "2天前的聊天",
                    "updatedAt": \(nowMs - 48 * 3600 * 1000)
                  }
                ]
              }
            ]
          }
        }
        """

        let oneHour = try? NotchOrcaSupport.parseWorktreesJSON(Data(payload.utf8), window: .oneHour, now: now).get()
        let day = try? NotchOrcaSupport.parseWorktreesJSON(Data(payload.utf8), window: .twentyFourHours, now: now).get()
        let week = try? NotchOrcaSupport.parseWorktreesJSON(Data(payload.utf8), window: .sevenDays, now: now).get()

        suite.expect(oneHour?.count == 1 && oneHour?.first?.title.contains("20分钟前任务") == true,
                     "1h window strictly excludes 7h-ago and 2d-ago items")
        suite.expect(day?.count == 2 && day?.contains(where: { $0.title.contains("7小时前的聊天") }) == true
                     && !(day?.contains(where: { $0.title.contains("2天前的聊天") }) ?? true),
                     "24h window includes 7h-ago item while excluding 2d-ago item")
        suite.expect(week?.count == 3,
                     "7d window includes 20m, 7h, and 2d items")
    }

    private static func staleWorkingDegradationContracts(_ suite: TestSuite) {
        let now = Date(timeIntervalSince1970: 1_796_637_000)
        let nowMs = Int64(now.timeIntervalSince1970 * 1000)

        let payload = """
        {
          "ok": true,
          "result": {
            "worktrees": [
              {
                "workspaceKind": "git",
                "worktreeId": "wt-outer-working-only",
                "repo": "vorssaint-utils",
                "displayName": "custom-main",
                "status": "working",
                "sidebarStatus": "working",
                "createdAt": \(nowMs - 8 * 3600 * 1000),
                "lastActivityAt": \(nowMs - 5 * 60 * 1000),
                "agents": [
                  {
                    "address": "orca_session_id:done-agent",
                    "state": "done",
                    "taskTitle": "已完成但外层仍标 working",
                    "updatedAt": \(nowMs - 5 * 60 * 1000),
                    "activity": { "status": "done", "unread": false }
                  }
                ]
              },
              {
                "workspaceKind": "git",
                "worktreeId": "wt-stale-working",
                "repo": "vorssaint-utils",
                "displayName": "stale-worker",
                "status": "working",
                "createdAt": \(nowMs - 10 * 3600 * 1000),
                "lastActivityAt": \(nowMs - 8 * 3600 * 1000),
                "agents": [
                  {
                    "address": "orca_session_id:stale-agent",
                    "state": "working",
                    "taskTitle": "卡住 8 小时的假运行任务",
                    "stateStartedAt": \(nowMs - 8 * 3600 * 1000),
                    "updatedAt": \(nowMs - 8 * 3600 * 1000),
                    "activity": { "status": "working", "unread": false }
                  }
                ]
              },
              {
                "workspaceKind": "git",
                "worktreeId": "wt-no-agents-working",
                "repo": "vorssaint-utils",
                "displayName": "ghost-working",
                "status": "working",
                "lastActivityAt": \(nowMs - 2 * 60 * 1000),
                "agents": []
              }
            ]
          }
        }
        """

        let tasks = (try? NotchOrcaSupport.parseWorktreesJSON(Data(payload.utf8), window: .twentyFourHours, now: now).get()) ?? []
        suite.expect(tasks.count == 3, "all 3 test tasks parse within 24h window")

        let outerOnly = tasks.first { $0.worktreeId == "wt-outer-working-only" }
        let staleWorking = tasks.first { $0.worktreeId == "wt-stale-working" }
        let noAgents = tasks.first { $0.worktreeId == "wt-no-agents-working" }

        suite.expect(outerOnly?.state == .done && outerOnly?.workingStartedAt == nil,
                     "outer worktree.status=working with done agent is NOT treated as working")
        suite.expect(staleWorking?.state == .idle && staleWorking?.workingStartedAt == nil,
                     "agent stuck in working past freshness threshold degrades to idle instead of showing 8h working")
        suite.expect(noAgents?.state == .idle && noAgents?.workingStartedAt == nil,
                     "worktree.status=working without any concrete working agent degrades to idle")
        suite.expect(NotchOrcaSupport.summarize(tasks, now: now).workingCount == 0,
                     "none of the fake/stale working items inflate workingCount")
    }

    private static func textSanitizerContracts(_ suite: TestSuite) {
        suite.expect(NotchOrcaSupport.sanitizeText("shell · git status") == "git status"
                     && NotchOrcaSupport.sanitizeText("execute · swift test") == "swift test"
                     && NotchOrcaSupport.sanitizeText("read_file · NotchOrcaView.swift") == "NotchOrcaView.swift",
                     "sanitizer strips internal tool prefixes like shell ·, execute ·, and read_file ·")

        suite.expect(NotchOrcaSupport.sanitizeText("### **重构** `NotchOrcaView` 与 [标题](item:31)") == "重构 NotchOrcaView 与 标题",
                     "sanitizer removes markdown headings, bold, backticks, and unwraps [title](item:n) links")

        suite.expect(NotchOrcaSupport.sanitizeText("🔥✅ 修复构建失败") == "修复构建失败"
                     && NotchOrcaSupport.sanitizeText("2026 年度总结") == "2026 年度总结",
                     "sanitizer strips leading scattered emoji noise while preserving leading ASCII digits")

        let preamblePrompt = "You are working inside Orca, a multi-agent IDE. === TASK === 清理旧日志并重启服务。补充说明如下。"
        suite.expect(NotchOrcaSupport.extractTopic(from: preamblePrompt) == "清理旧日志并重启服务",
                     "extractTopic strips Orca dispatch preamble and extracts clean first sentence")
    }

    private static func timestampAndFormattingContracts(_ suite: TestSuite) {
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

        suite.expect(NotchOrcaSupport.formatWorkingDuration(since: nowSec - 25, now: now, text: zh) == "刚刚",
                     "sub-minute working duration shows justNow")
        suite.expect(NotchOrcaSupport.formatWorkingDuration(since: nowSec - 180, now: now, text: en) == "3m",
                     "minute-range working duration shows Nm")
        suite.expect(NotchOrcaSupport.formatWorkingDuration(since: nowSec - (72 * 60), now: now, text: en) == "1h 12m",
                     "hour-range working duration shows Nh Nm")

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

        suite.expect(NotchOrcaTimeWindow.oneHour.seconds == 3_600
                     && NotchOrcaTimeWindow.twentyFourHours.seconds == 86_400
                     && NotchOrcaTimeWindow.sevenDays.seconds == 604_800,
                     "time window durations match 1h, 24h, and 7d in seconds")

        let domain = "com.vorssaint.tests.notch-orca-prefs"
        let defaults = UserDefaults(suiteName: domain)!
        defaults.removePersistentDomain(forName: domain)
        defer { defaults.removePersistentDomain(forName: domain) }

        suite.expect(NotchOrcaViewMode.current(in: defaults) == .grid
                     && NotchOrcaTimeWindow.current(in: defaults) == .twentyFourHours,
                     "defaults fall back to multi-column grid view and 24h window")

        NotchOrcaViewMode.save(.stream, in: defaults)
        NotchOrcaTimeWindow.save(.sevenDays, in: defaults)
        suite.expect(NotchOrcaViewMode.current(in: defaults) == .stream
                     && NotchOrcaTimeWindow.current(in: defaults) == .sevenDays,
                     "view mode and time window persist via UserDefaults")
    }

    private static func mutuallyExclusiveBucketsAndCountsContracts(_ suite: TestSuite) {
        let now = Date(timeIntervalSince1970: 1_700_001_000)
        let nowMs = Int64(now.timeIntervalSince1970 * 1000)
        let idle = NotchOrcaTask(id: "idle", worktreeId: "idle", title: "Idle", state: .idle, lastActivityAt: 1_700_000_500)
        let doneUnread = NotchOrcaTask(id: "done-unread", worktreeId: "done-unread", title: "DoneUnread", state: .done, isUnread: true, lastActivityAt: 1_700_000_700)
        let done = NotchOrcaTask(id: "done", worktreeId: "done", title: "Done", state: .done, lastActivityAt: 1_700_000_600)
        let needsYou = NotchOrcaTask(id: "needs", worktreeId: "needs", title: "NeedsYou", state: .needsYou, lastActivityAt: 1_700_000_050)
        let workingOld = NotchOrcaTask(id: "w1", worktreeId: "w1", title: "WorkOld", state: .working, workingStartedAt: 1_700_000_760, lastActivityAt: 1_700_000_920)
        let workingNew = NotchOrcaTask(id: "w2", worktreeId: "w2", title: "WorkNew", state: .working, workingStartedAt: 1_700_000_900, lastActivityAt: 1_700_000_960)

        let all = [idle, doneUnread, workingOld, needsYou, workingNew, done]
        let sorted = NotchOrcaSupport.sortItems(all)
        suite.expect(sorted.map(\.id) == ["needs", "w2", "w1", "done-unread", "done", "idle"],
                     "tasks sort by needsYou > working > done > idle, then newest activity first")

        let groups = NotchOrcaSupport.groupItems(all)
        suite.expect(groups.map(\.kind) == [.attention, .running, .recent]
                     && groups[0].items.map(\.id) == ["needs"]
                     && groups[1].items.map(\.id) == ["w2", "w1"]
                     && groups[2].items.map(\.id) == ["done-unread", "done", "idle"],
                     "groups partition into attention (needsYou only) -> running -> recent (including unread done)")

        let summary = NotchOrcaSupport.summarize(sorted, now: now)
        let attentionFiltered = NotchOrcaSupport.filterItems(sorted, by: .attention)
        let runningFiltered = NotchOrcaSupport.filterItems(sorted, by: .running)
        let allFiltered = NotchOrcaSupport.filterItems(sorted, by: .all)

        suite.expect(summary.attentionCount == groups[0].items.count
                     && summary.workingCount == groups[1].items.count
                     && summary.recentCount == groups[2].items.count
                     && summary.attentionCount == attentionFiltered.count
                     && summary.workingCount == runningFiltered.count
                     && summary.totalActiveCount == allFiltered.count
                     && summary.attentionCount + summary.workingCount + summary.recentCount == summary.totalActiveCount,
                     "top chip counts, filter results, and group counts are 100% mutually exclusive and consistent")

        suite.expect(summary.showsCompactActivity
                     && summary.compactElapsedText == "4m"
                     && summary.compactReading == "2 · 4m · 1",
                     "summary computes earliest working duration and compact reading")

        let idleSummary = NotchOrcaSupport.summarize([idle, done, doneUnread], now: now)
        suite.expect(!idleSummary.showsCompactActivity && idleSummary.compactReading.isEmpty,
                     "all-recent summary (even with unread done items) hides compact activity")

        // Verify JSON parsing for genuine needsYou statuses vs done+unread.
        let statusPayload = """
        {
          "ok": true,
          "result": {
            "worktrees": [
              {
                "workspaceKind": "git",
                "worktreeId": "wt-done-unread",
                "repo": "app",
                "displayName": "done-unread",
                "status": "inactive",
                "unread": true,
                "lastActivityAt": \(nowMs - 60 * 1000),
                "agents": [
                  {
                    "address": "orca_session_id:du-1",
                    "state": "done",
                    "taskTitle": "已结束未点进",
                    "updatedAt": \(nowMs - 60 * 1000),
                    "activity": { "status": "done", "unread": true }
                  }
                ]
              },
              {
                "workspaceKind": "git",
                "worktreeId": "wt-waiting-human",
                "repo": "app",
                "displayName": "waiting-human",
                "status": "inactive",
                "unread": false,
                "lastActivityAt": \(nowMs - 120 * 1000),
                "agents": [
                  {
                    "address": "orca_session_id:wh-1",
                    "state": "waitingOnHuman",
                    "taskTitle": "等你拍板发布方案",
                    "updatedAt": \(nowMs - 120 * 1000),
                    "activity": { "status": "waiting_for_user", "unread": false }
                  }
                ]
              },
              {
                "workspaceKind": "git",
                "worktreeId": "wt-blocked",
                "repo": "app",
                "displayName": "blocked-task",
                "status": "inactive",
                "unread": false,
                "lastActivityAt": \(nowMs - 180 * 1000),
                "agents": [
                  {
                    "address": "orca_session_id:bl-1",
                    "state": "blocked",
                    "taskTitle": "等待权限确认",
                    "updatedAt": \(nowMs - 180 * 1000),
                    "activity": { "status": "waiting_input", "unread": false }
                  }
                ]
              }
            ]
          }
        }
        """
        let statusTasks = (try? NotchOrcaSupport.parseWorktreesJSON(Data(statusPayload.utf8), window: .oneHour, now: now).get()) ?? []
        let doneUnreadParsed = statusTasks.first { $0.worktreeId == "wt-done-unread" }
        let waitingHumanParsed = statusTasks.first { $0.worktreeId == "wt-waiting-human" }
        let blockedParsed = statusTasks.first { $0.worktreeId == "wt-blocked" }
        suite.expect(doneUnreadParsed?.state == .done && doneUnreadParsed?.groupKind == .recent && doneUnreadParsed?.isUnread == true,
                     "JSON done+unread task is classified as .recent (.done) with isUnread=true")
        suite.expect(waitingHumanParsed?.state == .needsYou && waitingHumanParsed?.groupKind == .attention
                     && blockedParsed?.state == .needsYou && blockedParsed?.groupKind == .attention,
                     "JSON waitingOnHuman/waiting_for_user/blocked/waiting_input tasks are classified as .attention (.needsYou)")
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

        suite.expect(NotchOrcaSupport.contentHeight(snapshot: loadingSnap, filter: .all, viewMode: .stream) == 0
                     && NotchOrcaSupport.contentHeight(snapshot: unavailableSnap, filter: .all, viewMode: .stream) == 0
                     && NotchOrcaSupport.contentHeight(snapshot: emptySnap, filter: .all, viewMode: .stream) == 0
                     && NotchOrcaSupport.contentHeight(snapshot: failedSnap, filter: .all, viewMode: .stream) == NotchOrcaSupport.failedEmptyHeight,
                     "empty/loading/unavailable Orca states collapse to 0 while failed state leaves room for retry")

        let working1 = NotchOrcaTask(id: "w1", worktreeId: "repo::/w1", title: "vorssaint-utils · Fix layout", subtitle: "Editing view", state: .working, workingStartedAt: 190, lastActivityAt: 200)
        let working2 = NotchOrcaTask(id: "w2", worktreeId: "repo::/w2", title: "project-graph · Custom main", subtitle: "Running tests", state: .working, workingStartedAt: 185, lastActivityAt: 195)
        let working3 = NotchOrcaTask(id: "w3", worktreeId: "repo::/w3", title: "orca · Jump fix", subtitle: "Testing", state: .working, workingStartedAt: 180, lastActivityAt: 190)
        let attention = NotchOrcaTask(id: "att1", worktreeId: "folder:1", workspaceKind: "folder-workspace", title: "检查部署状态", sourceLabel: "AiSpace管家", state: .needsYou, lastActivityAt: 180)

        let oneSnap = NotchOrcaSnapshot(connection: .connected, items: [working1], summary: NotchOrcaSupport.summarize([working1]), cliPath: "/bin/orca", updatedAt: nil)
        let threeSameGroupSnap = NotchOrcaSnapshot(connection: .connected, items: [working1, working2, working3], summary: NotchOrcaSupport.summarize([working1, working2, working3]), cliPath: "/bin/orca", updatedAt: nil)
        let multiGroupSnap = NotchOrcaSnapshot(connection: .connected, items: [working1, working2, attention], summary: NotchOrcaSupport.summarize([working1, working2, attention]), cliPath: "/bin/orca", updatedAt: nil)

        suite.expect(NotchOrcaSupport.gridColumnCount(for: 504) == 3
                     && NotchOrcaSupport.gridColumnCount(for: 424) == 2,
                     "grid uses 3 columns on standard/wide notch and 2 columns on narrow notch")

        let oneStream = NotchOrcaSupport.estimatedContentHeight(snapshot: oneSnap, filter: .all, viewMode: .stream)
        let threeStream = NotchOrcaSupport.estimatedContentHeight(snapshot: threeSameGroupSnap, filter: .all, viewMode: .stream)
        let oneGridWide = NotchOrcaSupport.estimatedContentHeight(snapshot: oneSnap, filter: .all, viewMode: .grid, availableWidth: 504)
        let threeGridWide = NotchOrcaSupport.estimatedContentHeight(snapshot: threeSameGroupSnap, filter: .all, viewMode: .grid, availableWidth: 504)
        let threeGridNarrow = NotchOrcaSupport.estimatedContentHeight(snapshot: threeSameGroupSnap, filter: .all, viewMode: .grid, availableWidth: 424)
        let multiStreamAll = NotchOrcaSupport.estimatedContentHeight(snapshot: multiGroupSnap, filter: .all, viewMode: .stream)
        let multiStreamRunning = NotchOrcaSupport.estimatedContentHeight(snapshot: multiGroupSnap, filter: .running, viewMode: .stream)
        let filterEmpty = NotchOrcaSupport.estimatedContentHeight(snapshot: oneSnap, filter: .attention, viewMode: .grid)

        suite.expect(oneStream > 0 && oneStream < geometry.contentBudget
                     && threeStream > oneStream
                     && threeGridWide == oneGridWide
                     && threeGridNarrow > threeGridWide
                     && multiStreamAll > multiStreamRunning
                     && filterEmpty == 0,
                     "3-column wide grid fits 3 items on one row, 2-column narrow grid wraps 3rd item to row 2, filter shrinks height, and empty filter returns 0")

        let manyTasks = (0..<12).map { idx in
            NotchOrcaTask(id: "m\(idx)", worktreeId: "repo::/m\(idx)", title: "repo · branch-\(idx)", subtitle: "Working", state: .working, workingStartedAt: 900, lastActivityAt: TimeInterval(1000 - idx))
        }
        let manySnap = NotchOrcaSnapshot(connection: .connected, items: manyTasks, summary: NotchOrcaSupport.summarize(manyTasks), cliPath: "/bin/orca", updatedAt: nil)
        let manyHeight = NotchOrcaSupport.contentHeight(snapshot: manySnap, filter: .all, viewMode: .stream)
        suite.expect(manyHeight > geometry.contentBudget
                     && geometry.expandedSize(module: .orca, orcaHeight: manyHeight).height == chrome + geometry.contentBudget,
                     "tall Orca lists exceed budget and clamp to contentBudget for internal scrolling")

        let updatedTimestamps = NotchOrcaTask(id: "w1", worktreeId: "repo::/w1", title: "vorssaint-utils · Fix layout", subtitle: "Different tick", state: .working, workingStartedAt: 190, lastActivityAt: 999)
        let polledSnap = NotchOrcaSnapshot(connection: .connected, items: [updatedTimestamps], summary: NotchOrcaSupport.summarize([updatedTimestamps]), cliPath: "/bin/orca", updatedAt: Date())
        let keyBefore = NotchOrcaLayoutKey(snapshot: oneSnap, filter: .all, viewMode: .grid, availableWidth: 504)
        let keyAfterPoll = NotchOrcaLayoutKey(snapshot: polledSnap, filter: .all, viewMode: .grid, availableWidth: 504)
        let keyAfterMode = NotchOrcaLayoutKey(snapshot: polledSnap, filter: .all, viewMode: .stream, availableWidth: 504)
        let keyNarrow = NotchOrcaLayoutKey(snapshot: polledSnap, filter: .all, viewMode: .grid, availableWidth: 424)
        suite.expect(keyBefore == keyAfterPoll && keyBefore != keyAfterMode && keyBefore != keyNarrow,
                     "NotchOrcaLayoutKey ignores volatile timestamp ticks while detecting view mode and column count changes")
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
        suite.expect(NotchOrcaSupport.isTerminalHandle("term_12345")
                     && NotchOrcaSupport.isTerminalHandle("pane-terminal-1")
                     && !NotchOrcaSupport.isTerminalHandle("orca_session_id:abc-123")
                     && !NotchOrcaSupport.isTerminalHandle("ORCA_SESSION_ID:abc-123")
                     && !NotchOrcaSupport.isTerminalHandle("   ")
                     && !NotchOrcaSupport.isTerminalHandle(nil),
                     "isTerminalHandle distinguishes real terminal handles from orca_session_id handles")

        let gitSessionJump = NotchOrcaSupport.resolveJumpAction(
            handle: "orca_session_id:abc-123",
            worktreeId: "repo::/path",
            isFolderWorkspace: false
        )
        suite.expect(gitSessionJump.action == .worktreeActivate(worktreeId: "repo::/path")
                     && gitSessionJump.action.isPrecise
                     && NotchOrcaSupport.cliArguments(for: gitSessionJump.action) == ["worktree", "activate", "--worktree", "id:repo::/path"],
                     "git worktree with orca_session_id routes to precise worktree activate")

        let gitTerminalJump = NotchOrcaSupport.resolveJumpAction(
            handle: "term_98765",
            worktreeId: "repo::/path",
            isFolderWorkspace: false
        )
        suite.expect(gitTerminalJump.action == .terminalSwitch(handle: "term_98765")
                     && gitTerminalJump.action.isPrecise
                     && gitTerminalJump.fallbackWorktreeId == "repo::/path"
                     && NotchOrcaSupport.cliArguments(for: gitTerminalJump.action) == ["terminal", "switch", "--terminal", "term_98765"],
                     "git worktree with real term_ handle routes to precise terminal switch with git fallback")

        let folderSessionJump = NotchOrcaSupport.resolveJumpAction(
            handle: "orca_session_id:def-456",
            worktreeId: "folder:1",
            isFolderWorkspace: true
        )
        suite.expect(folderSessionJump.action == .openAppOnly
                     && !folderSessionJump.action.isPrecise
                     && folderSessionJump.fallbackWorktreeId == nil
                     && NotchOrcaSupport.cliArguments(for: folderSessionJump.action).isEmpty,
                     "folder-workspace with orca_session_id is openAppOnly (not precise jump) with no worktree fallback")

        let folderTerminalJump = NotchOrcaSupport.resolveJumpAction(
            handle: "term_98765",
            worktreeId: "folder:2",
            isFolderWorkspace: true
        )
        suite.expect(folderTerminalJump.action == .terminalSwitch(handle: "term_98765")
                     && folderTerminalJump.action.isPrecise
                     && folderTerminalJump.fallbackWorktreeId == nil,
                     "folder-workspace with real term_ handle still supports precise terminal switch")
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

        let env = NotchOrcaSupport.cliEnvironment(base: ["PATH": "/usr/bin:/bin"], homeDirectory: "/Users/tester")
        suite.expect(env["HOME"] == "/Users/tester"
                     && (env["PATH"]?.contains("/Applications/Orca.app/Contents/Resources/bin") == true)
                     && (env["PATH"]?.contains("/opt/homebrew/bin") == true),
                     "cliEnvironment populates HOME and enriches GUI PATH with Orca and Homebrew bin directories")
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

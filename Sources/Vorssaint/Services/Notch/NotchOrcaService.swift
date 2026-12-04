// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Vorssaint

import AppKit
import Foundation
import os

final class NotchOrcaService: ObservableObject {
    static let shared = NotchOrcaService()

    private static let log = Logger(subsystem: Bundle.main.bundleIdentifier ?? "vorssaint",
                                    category: "NotchOrca")
    private static let pollTimeout: TimeInterval = 6
    private static let jumpTimeout: TimeInterval = 5
    private static let orcaAppPath = "/Applications/Orca.app"

    @Published private(set) var snapshot = NotchOrcaSnapshot.initial
    @Published private(set) var isRefreshing = false

    private var enabled = false
    private var notchExpanded = false
    private var pollTimer: Timer?
    private var scheduledInterval: TimeInterval?
    private var refreshGeneration: UInt64 = 0
    private var resolvedCLIPath: String?
    private var loggedCLIState: String?

    private init() {}

    var showsCompactActivity: Bool {
        NotchOrcaSupport.isEnabled() && snapshot.summary.showsCompactActivity
    }

    func syncWithPreferences() {
        let shouldRun = NotchOrcaSupport.isEnabled()
        guard shouldRun else {
            stop()
            return
        }
        let wasEnabled = enabled
        enabled = true
        updateTimer()
        if !wasEnabled || snapshot.updatedAt == nil {
            refreshNow()
        }
    }

    func stop() {
        enabled = false
        pollTimer?.invalidate()
        pollTimer = nil
        scheduledInterval = nil
        refreshGeneration &+= 1
        isRefreshing = false
    }

    func setNotchExpanded(_ expanded: Bool) {
        guard notchExpanded != expanded else { return }
        notchExpanded = expanded
        guard enabled else { return }
        updateTimer()
        if expanded {
            refreshNow()
        }
    }

    func refreshNow() {
        guard enabled, !isRefreshing else { return }
        isRefreshing = true
        refreshGeneration &+= 1
        let generation = refreshGeneration
        let cachedPath = resolvedCLIPath

        DispatchQueue.global(qos: .utility).async { [weak self] in
            let cliPath = Self.resolveCLIPath(cached: cachedPath)
            guard let cliPath else {
                DispatchQueue.main.async {
                    guard let self, self.enabled, self.refreshGeneration == generation else { return }
                    self.recordCLIResolution(nil)
                    self.snapshot = NotchOrcaSnapshot(
                        connection: .cliUnavailable,
                        items: [],
                        summary: .empty,
                        cliPath: nil,
                        updatedAt: Date()
                    )
                    self.finishRefresh()
                }
                return
            }

            let outcome = Self.runCLI(
                path: cliPath,
                arguments: ["worktree", "ps", "--since", "24h", "--json"],
                timeout: Self.pollTimeout
            )
            DispatchQueue.main.async {
                guard let self, self.enabled, self.refreshGeneration == generation else { return }
                self.recordCLIResolution(cliPath)
                self.applyPollOutcome(outcome, cliPath: cliPath)
                self.finishRefresh()
            }
        }
    }

    func jump(to item: NotchOrcaWorkspaceItem) {
        let action = NotchOrcaSupport.jumpAction(for: item)
        let args = NotchOrcaSupport.cliArguments(for: action)
        let cachedPath = resolvedCLIPath

        openOrcaApp()

        guard !args.isEmpty else {
            Self.log.info("Jump action for \(item.headlineTitle, privacy: .public): activate Orca app only")
            return
        }

        DispatchQueue.global(qos: .userInitiated).async {
            guard let cliPath = Self.resolveCLIPath(cached: cachedPath) else {
                Self.log.error("Jump skipped: orca CLI unavailable")
                return
            }
            let outcome = Self.runCLI(path: cliPath, arguments: args, timeout: Self.jumpTimeout)
            let commandDesc = args.joined(separator: " ")
            if outcome.timedOut {
                Self.log.error("Jump command timed out: orca \(commandDesc, privacy: .public)")
            } else if outcome.exitCode != 0 {
                Self.log.error("Jump command failed (exit \(outcome.exitCode)): orca \(commandDesc, privacy: .public) stderr=\(outcome.stderr, privacy: .public)")
            } else {
                Self.log.info("Jump command succeeded (exit 0): orca \(commandDesc, privacy: .public)")
            }
        }
    }

    func openOrcaApp() {
        let workspace = NSWorkspace.shared
        if let running = workspace.runningApplications.first(where: { app in
            if let bundleID = app.bundleIdentifier?.lowercased(), bundleID.contains("orca") {
                return true
            }
            return app.localizedName?.lowercased() == "orca"
        }) {
            running.activate(options: [.activateAllWindows])
            return
        }

        let appURL = URL(fileURLWithPath: Self.orcaAppPath)
        if FileManager.default.fileExists(atPath: appURL.path) {
            let config = NSWorkspace.OpenConfiguration()
            config.activates = true
            workspace.openApplication(at: appURL, configuration: config) { _, error in
                if let error {
                    Self.log.error("Failed to open Orca.app: \(error.localizedDescription, privacy: .public)")
                }
            }
        } else {
            Self.log.warning("Orca.app not found at \(Self.orcaAppPath, privacy: .public)")
        }
    }

    private func finishRefresh() {
        isRefreshing = false
        updateTimer()
    }

    private func applyPollOutcome(_ outcome: CLIOutcome, cliPath: String) {
        if outcome.timedOut {
            Self.log.error("orca worktree ps timed out after \(Self.pollTimeout, privacy: .public)s")
            snapshot = NotchOrcaSnapshot(
                connection: .failed("Timed out"),
                items: snapshot.items,
                summary: snapshot.summary,
                cliPath: cliPath,
                updatedAt: Date()
            )
            return
        }

        if outcome.exitCode != 0 && outcome.stdout.isEmpty {
            let detail = outcome.stderr.isEmpty ? "exit \(outcome.exitCode)" : outcome.stderr
            Self.log.error("orca worktree ps failed (exit \(outcome.exitCode)): \(detail, privacy: .public)")
            snapshot = NotchOrcaSnapshot(
                connection: .failed(detail),
                items: snapshot.items,
                summary: snapshot.summary,
                cliPath: cliPath,
                updatedAt: Date()
            )
            return
        }

        switch NotchOrcaSupport.parseWorktreesJSON(outcome.stdout) {
        case .success(let items):
            let summary = NotchOrcaSupport.summarize(items)
            snapshot = NotchOrcaSnapshot(
                connection: .connected,
                items: items,
                summary: summary,
                cliPath: cliPath,
                updatedAt: Date()
            )
        case .failure(let error):
            let detail: String
            switch error {
            case .invalidJSON: detail = "Invalid JSON"
            case .commandError(let msg): detail = msg
            case .missingWorktrees: detail = "Missing worktrees"
            }
            Self.log.error("Failed to parse orca worktree ps output: \(detail, privacy: .public)")
            snapshot = NotchOrcaSnapshot(
                connection: .failed(detail),
                items: snapshot.items,
                summary: snapshot.summary,
                cliPath: cliPath,
                updatedAt: Date()
            )
        }
    }

    private func updateTimer() {
        let interval = NotchOrcaSupport.pollingInterval(
            enabled: enabled,
            expanded: notchExpanded,
            hasWorkingTasks: snapshot.summary.workingCount > 0
        )
        guard let interval else {
            pollTimer?.invalidate()
            pollTimer = nil
            scheduledInterval = nil
            return
        }
        guard scheduledInterval != interval || pollTimer == nil else { return }
        pollTimer?.invalidate()
        scheduledInterval = interval
        let timer = Timer(timeInterval: interval, repeats: true) { [weak self] _ in
            self?.refreshNow()
        }
        timer.tolerance = min(1.0, interval * 0.2)
        RunLoop.main.add(timer, forMode: .common)
        pollTimer = timer
    }

    private func recordCLIResolution(_ path: String?) {
        resolvedCLIPath = path
        let state = path ?? "<missing>"
        guard loggedCLIState != state else { return }
        loggedCLIState = state
        if let path {
            Self.log.info("Resolved orca CLI at \(path, privacy: .public)")
        } else {
            Self.log.warning("Unable to locate orca CLI in standard paths")
        }
    }

    private struct CLIOutcome: Sendable {
        let exitCode: Int32
        let stdout: Data
        let stderr: String
        let timedOut: Bool
    }

    private static func resolveCLIPath(cached: String?) -> String? {
        let fm = FileManager.default
        if let cached, fm.isExecutableFile(atPath: cached) {
            return cached
        }
        for candidate in NotchOrcaSupport.candidateCLIPaths() {
            if fm.isExecutableFile(atPath: candidate) {
                return candidate
            }
        }
        return nil
    }

    private static func runCLI(path: String, arguments: [String], timeout: TimeInterval) -> CLIOutcome {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: path)
        process.arguments = arguments

        let stdoutPipe = Pipe()
        let stderrPipe = Pipe()
        process.standardOutput = stdoutPipe
        process.standardError = stderrPipe

        final class Box: @unchecked Sendable {
            var stdout = Data()
            var stderr = Data()
            var timedOut = false
        }
        let box = Box()
        let ioGroup = DispatchGroup()

        do {
            try process.run()
        } catch {
            return CLIOutcome(exitCode: -1, stdout: Data(), stderr: error.localizedDescription, timedOut: false)
        }

        ioGroup.enter()
        DispatchQueue.global(qos: .utility).async {
            box.stdout = stdoutPipe.fileHandleForReading.readDataToEndOfFile()
            ioGroup.leave()
        }

        ioGroup.enter()
        DispatchQueue.global(qos: .utility).async {
            box.stderr = stderrPipe.fileHandleForReading.readDataToEndOfFile()
            ioGroup.leave()
        }

        let waitSemaphore = DispatchSemaphore(value: 0)
        process.terminationHandler = { _ in
            waitSemaphore.signal()
        }

        if waitSemaphore.wait(timeout: .now() + timeout) == .timedOut {
            box.timedOut = true
            process.terminate()
            _ = waitSemaphore.wait(timeout: .now() + 0.5)
        }

        _ = ioGroup.wait(timeout: .now() + 1.0)
        let errText = String(data: box.stderr, encoding: .utf8)?
            .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let code: Int32 = box.timedOut ? -1 : process.terminationStatus
        return CLIOutcome(exitCode: code, stdout: box.stdout, stderr: errText, timedOut: box.timedOut)
    }
}

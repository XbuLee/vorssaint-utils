// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Vorssaint

import AppKit
import Foundation

/// Outcome of routing a radial-menu trigger against the current frontmost app.
enum RadialMenuRouteMatch: Equatable {
    case appSpecific(profile: RadialMenuProfile, bundleID: String)
    case generalFallback(profile: RadialMenuProfile, frontmostBundleID: String?)

    var profile: RadialMenuProfile {
        switch self {
        case .appSpecific(let profile, _), .generalFallback(let profile, _):
            return profile
        }
    }
}

/// App-aware routing, trigger inheritance and scope-overlap conflict checks
/// for radial menu profiles. Kept self-contained so the core profile model and
/// service layer stay lightly coupled to per-app switching.
enum RadialMenuAppRouting {
    /// Trims whitespace and drops empty bundle identifiers.
    static func normalizedBundleID(_ raw: String?) -> String? {
        guard let raw else { return nil }
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }

    /// Normalizes and deduplicates bundle identifiers (case-insensitively),
    /// preserving the first occurrence's original casing and order.
    static func normalizedBundleIDs(_ raw: [String]) -> [String] {
        var seen = Set<String>()
        var result: [String] = []
        for entry in raw {
            guard let clean = normalizedBundleID(entry) else { continue }
            let key = clean.lowercased()
            guard seen.insert(key).inserted else { continue }
            result.append(clean)
        }
        return result
    }

    /// True when the profile targets specific apps rather than acting as a
    /// general fallback wheel.
    static func isAppSpecific(_ profile: RadialMenuProfile) -> Bool {
        !profile.appBundleIDs.isEmpty
    }

    /// True when this profile inherits triggers from the first general wheel.
    static func usesInheritedTrigger(_ profile: RadialMenuProfile) -> Bool {
        isAppSpecific(profile) && profile.inheritsGeneralTrigger
    }

    /// The first general profile in the list, which supplies inherited triggers
    /// for app-specific wheels.
    static func generalProfile(in profiles: [RadialMenuProfile]) -> RadialMenuProfile? {
        profiles.first { !isAppSpecific($0) }
    }

    /// Whether `profile` matches `bundleID`. General profiles match any app;
    /// app-specific profiles match only when `bundleID` is in `appBundleIDs`.
    static func matches(_ profile: RadialMenuProfile, bundleID: String?) -> Bool {
        guard isAppSpecific(profile) else { return true }
        guard let target = normalizedBundleID(bundleID)?.lowercased() else { return false }
        return profile.appBundleIDs.contains { $0.lowercased() == target }
    }

    /// Whether two profiles can compete for the same frontmost app.
    ///
    /// - Two general profiles overlap (both apply everywhere).
    /// - A general profile and an app-specific profile do not overlap: the
    ///   app-specific wheel takes priority for its apps and falls back to the
    ///   general wheel everywhere else.
    /// - Two app-specific profiles overlap only when they share at least one
    ///   bundle identifier.
    static func scopesOverlap(_ lhs: RadialMenuProfile, _ rhs: RadialMenuProfile) -> Bool {
        let lhsSpecific = isAppSpecific(lhs)
        let rhsSpecific = isAppSpecific(rhs)
        if !lhsSpecific && !rhsSpecific { return true }
        if !lhsSpecific || !rhsSpecific { return false }
        let lhsKeys = Set(lhs.appBundleIDs.map { $0.lowercased() })
        return rhs.appBundleIDs.contains { lhsKeys.contains($0.lowercased()) }
    }

    // MARK: - Effective Triggers

    static func effectiveShortcut(for profile: RadialMenuProfile,
                                  in profiles: [RadialMenuProfile]) -> GlobalShortcut? {
        if usesInheritedTrigger(profile) {
            guard let general = generalProfile(in: profiles) else { return nil }
            return GlobalShortcut(storageValue: general.shortcut)
        }
        return GlobalShortcut(storageValue: profile.shortcut)
    }

    static func effectiveMouseButton(for profile: RadialMenuProfile,
                                     in profiles: [RadialMenuProfile]) -> Int64? {
        if usesInheritedTrigger(profile) {
            guard let general = generalProfile(in: profiles) else { return nil }
            return RadialMenuMouseTrigger.sanitized(general.mouseButton).buttonNumber
        }
        return RadialMenuMouseTrigger.sanitized(profile.mouseButton).buttonNumber
    }

    static func effectiveTrackpadTap(for profile: RadialMenuProfile,
                                     in profiles: [RadialMenuProfile]) -> Bool {
        if usesInheritedTrigger(profile) {
            guard let general = generalProfile(in: profiles) else { return false }
            return general.trackpadTap
        }
        return profile.trackpadTap
    }

    static func hasEffectiveTrigger(_ profile: RadialMenuProfile,
                                    in profiles: [RadialMenuProfile]) -> Bool {
        effectiveShortcut(for: profile, in: profiles) != nil
            || effectiveMouseButton(for: profile, in: profiles) != nil
            || effectiveTrackpadTap(for: profile, in: profiles)
    }

    /// Distinct effective keyboard shortcuts across all profiles, in order.
    /// Registering one Carbon hotkey per unique combination lets a general
    /// wheel and non-overlapping app-specific wheels safely share a key.
    static func uniqueShortcuts(in profiles: [RadialMenuProfile]) -> [GlobalShortcut] {
        var seen = Set<String>()
        var result: [GlobalShortcut] = []
        for profile in profiles {
            guard let shortcut = effectiveShortcut(for: profile, in: profiles),
                  seen.insert(shortcut.storageValue).inserted else { continue }
            result.append(shortcut)
        }
        return result
    }

    // MARK: - Trigger Routing

    static func frontmostBundleIdentifier() -> String? {
        normalizedBundleID(NSWorkspace.shared.frontmostApplication?.bundleIdentifier)
    }

    static func resolveForShortcut(_ shortcut: GlobalShortcut,
                                   in profiles: [RadialMenuProfile],
                                   frontmostBundleID: String?) -> RadialMenuRouteMatch? {
        let candidates = profiles.filter { effectiveShortcut(for: $0, in: profiles) == shortcut }
        return resolve(candidates: candidates, frontmostBundleID: frontmostBundleID)
    }

    static func resolveForMouseButton(_ button: Int64,
                                      in profiles: [RadialMenuProfile],
                                      frontmostBundleID: String?) -> RadialMenuRouteMatch? {
        let candidates = profiles.filter { effectiveMouseButton(for: $0, in: profiles) == button }
        return resolve(candidates: candidates, frontmostBundleID: frontmostBundleID)
    }

    static func resolveForTrackpadTap(in profiles: [RadialMenuProfile],
                                      frontmostBundleID: String?) -> RadialMenuRouteMatch? {
        let candidates = profiles.filter { effectiveTrackpadTap(for: $0, in: profiles) }
        return resolve(candidates: candidates, frontmostBundleID: frontmostBundleID)
    }

    private static func resolve(candidates: [RadialMenuProfile],
                                frontmostBundleID: String?) -> RadialMenuRouteMatch? {
        let normalizedFrontmost = normalizedBundleID(frontmostBundleID)
        if let bundleID = normalizedFrontmost,
           let appMatch = candidates.first(where: { isAppSpecific($0) && matches($0, bundleID: bundleID) }) {
            return .appSpecific(profile: appMatch, bundleID: bundleID)
        }
        if let generalMatch = candidates.first(where: { !isAppSpecific($0) }) {
            return .generalFallback(profile: generalMatch, frontmostBundleID: normalizedFrontmost)
        }
        return nil
    }

    // MARK: - Conflict Detection

    /// Returns another profile whose effective shortcut equals `shortcut` and
    /// whose app scope overlaps with `target`.
    static func conflictingProfile(using shortcut: GlobalShortcut,
                                   for target: RadialMenuProfile,
                                   in profiles: [RadialMenuProfile]) -> RadialMenuProfile? {
        profiles.first { other in
            other.id != target.id
                && scopesOverlap(target, other)
                && effectiveShortcut(for: other, in: profiles) == shortcut
        }
    }
}

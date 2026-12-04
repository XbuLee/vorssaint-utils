// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Vorssaint

import Carbon.HIToolbox
import Foundation

enum RadialMenuAppRoutingTests {
    static func run(_ suite: TestSuite) {
        let generalShortcut = GlobalShortcut(keyCode: Int64(kVK_ANSI_R), modifiers: [.option])
        let customShortcut = GlobalShortcut(keyCode: Int64(kVK_ANSI_X), modifiers: [.control, .option])

        // 1. Legacy JSON decoding compatibility (missing appBundleIDs & inheritsGeneralTrigger)
        let legacyJSON = Data("""
        [{"id":"\(UUID().uuidString)","name":"Legacy","color":"accent",\
        "shortcut":"\(generalShortcut.storageValue)","mouseButton":"back","items":[],"trackpadTap":true}]
        """.utf8)
        let decodedLegacy = RadialMenuSupport.decodeProfiles(legacyJSON)
        suite.expect(decodedLegacy.count == 1
                && decodedLegacy[0].appBundleIDs.isEmpty
                && decodedLegacy[0].inheritsGeneralTrigger == true
                && decodedLegacy[0].trackpadTap == true,
               "legacy profile JSON decodes as a general wheel with default inheritance enabled")

        // Normalization & round-trip
        let messyJSON = Data("""
        [{"id":"\(UUID().uuidString)","name":"Browser","color":"blue",\
        "shortcut":"","mouseButton":"off","items":[],\
        "appBundleIDs":["  com.apple.Safari  ", "", "COM.APPLE.SAFARI", "org.mozilla.firefox"],\
        "inheritsGeneralTrigger":false}]
        """.utf8)
        let decodedMessy = RadialMenuSupport.decodeProfiles(messyJSON)
        suite.expect(decodedMessy.first?.appBundleIDs == ["com.apple.Safari", "org.mozilla.firefox"]
                && decodedMessy.first?.inheritsGeneralTrigger == false,
               "appBundleIDs are trimmed and deduplicated case-insensitively on decode")

        // Duplicate clears app scope and triggers
        if let browser = decodedMessy.first {
            let copy = browser.duplicate(named: "Browser Copy")
            suite.expect(copy.appBundleIDs.isEmpty && copy.inheritsGeneralTrigger == true
                    && copy.shortcut.isEmpty && copy.mouseButton == RadialMenuMouseTrigger.off.rawValue
                    && !copy.trackpadTap,
                   "duplicating an app-specific wheel starts with a clean scope and no triggers")
        }

        // 2. Frontmost app routing (hit & fallback) with inherited triggers
        let general = RadialMenuProfile(
            name: "General",
            shortcut: generalShortcut.storageValue,
            mouseButton: RadialMenuMouseTrigger.back.rawValue,
            trackpadTap: true,
            appBundleIDs: [],
            inheritsGeneralTrigger: true
        )
        let safariInherited = RadialMenuProfile(
            name: "Safari",
            shortcut: "",
            mouseButton: RadialMenuMouseTrigger.off.rawValue,
            trackpadTap: false,
            appBundleIDs: ["com.apple.Safari"],
            inheritsGeneralTrigger: true
        )
        let xcodeInherited = RadialMenuProfile(
            name: "Xcode",
            shortcut: customShortcut.storageValue, // ignored while inheritsGeneralTrigger is true
            mouseButton: RadialMenuMouseTrigger.forward.rawValue, // ignored while inheriting
            trackpadTap: false,
            appBundleIDs: ["com.apple.dt.Xcode"],
            inheritsGeneralTrigger: true
        )
        let inheritedProfiles = [general, safariInherited, xcodeInherited]

        suite.expect(RadialMenuAppRouting.resolveForShortcut(
            generalShortcut, in: inheritedProfiles, frontmostBundleID: "com.apple.Safari"
        ) == .appSpecific(profile: safariInherited, bundleID: "com.apple.Safari"),
               "shortcut routes to matching app-specific wheel when its app is frontmost")

        suite.expect(RadialMenuAppRouting.resolveForShortcut(
            generalShortcut, in: inheritedProfiles, frontmostBundleID: "COM.APPLE.SAFARI"
        )?.profile.id == safariInherited.id,
               "bundle identifier matching is case-insensitive")

        suite.expect(RadialMenuAppRouting.resolveForShortcut(
            generalShortcut, in: inheritedProfiles, frontmostBundleID: "com.apple.dt.Xcode"
        ) == .appSpecific(profile: xcodeInherited, bundleID: "com.apple.dt.Xcode"),
               "inheriting app-specific wheel responds to the general wheel's shortcut")

        suite.expect(RadialMenuAppRouting.resolveForShortcut(
            customShortcut, in: inheritedProfiles, frontmostBundleID: "com.apple.dt.Xcode"
        ) == nil,
               "inheriting app-specific wheel ignores its own stored shortcut")

        suite.expect(RadialMenuAppRouting.resolveForShortcut(
            generalShortcut, in: inheritedProfiles, frontmostBundleID: "com.apple.finder"
        ) == .generalFallback(profile: general, frontmostBundleID: "com.apple.finder"),
               "unmatched frontmost app falls back to the general wheel")

        suite.expect(RadialMenuAppRouting.resolveForShortcut(
            generalShortcut, in: inheritedProfiles, frontmostBundleID: nil
        ) == .generalFallback(profile: general, frontmostBundleID: nil),
               "nil frontmost app falls back to the general wheel")

        // Mouse button & trackpad tap routing with inheritance
        let backButton = MouseButtonShortcutSupport.backButtonNumber
        suite.expect(RadialMenuAppRouting.resolveForMouseButton(
            backButton, in: inheritedProfiles, frontmostBundleID: "com.apple.Safari"
        ) == .appSpecific(profile: safariInherited, bundleID: "com.apple.Safari"),
               "mouse button routes to inheriting app-specific wheel for matching app")

        suite.expect(RadialMenuAppRouting.resolveForMouseButton(
            backButton, in: inheritedProfiles, frontmostBundleID: "com.apple.finder"
        ) == .generalFallback(profile: general, frontmostBundleID: "com.apple.finder"),
               "mouse button falls back to general wheel for unmatched app")

        suite.expect(RadialMenuAppRouting.resolveForTrackpadTap(
            in: inheritedProfiles, frontmostBundleID: "com.apple.Safari"
        ) == .appSpecific(profile: safariInherited, bundleID: "com.apple.Safari"),
               "four-finger tap routes to inheriting app-specific wheel for matching app")

        suite.expect(RadialMenuAppRouting.resolveForTrackpadTap(
            in: inheritedProfiles, frontmostBundleID: "com.apple.finder"
        ) == .generalFallback(profile: general, frontmostBundleID: "com.apple.finder"),
               "four-finger tap falls back to general wheel for unmatched app")

        // 3. Context-aware hasTrigger & cheap trigger readers with inheritance
        suite.expect(RadialMenuSupport.hasTrigger(safariInherited, in: inheritedProfiles),
               "inheriting app-specific wheel reports having a trigger when the general wheel has one")
        let triggerlessGeneral = RadialMenuProfile(name: "General")
        suite.expect(!RadialMenuSupport.hasTrigger(safariInherited, in: [triggerlessGeneral, safariInherited]),
               "inheriting app-specific wheel reports no trigger when the general wheel has none")

        let encodedIgnoringStale = RadialMenuSupport.encodeProfiles([triggerlessGeneral, xcodeInherited])
        suite.expect(RadialMenuSupport.claimedMouseButtons(encodedIgnoringStale).isEmpty
                && !RadialMenuSupport.opensFromMouseOrTrackpad(encodedIgnoringStale),
               "cheap trigger readers ignore leftover triggers on an inheriting app-specific wheel")

        // 4. Independent app-specific trigger (inheritsGeneralTrigger = false)
        let safariCustom = RadialMenuProfile(
            name: "Safari Custom",
            shortcut: customShortcut.storageValue,
            mouseButton: RadialMenuMouseTrigger.forward.rawValue,
            trackpadTap: false,
            appBundleIDs: ["com.apple.Safari"],
            inheritsGeneralTrigger: false
        )
        let mixedProfiles = [general, safariCustom]

        suite.expect(RadialMenuAppRouting.resolveForShortcut(
            customShortcut, in: mixedProfiles, frontmostBundleID: "com.apple.Safari"
        ) == .appSpecific(profile: safariCustom, bundleID: "com.apple.Safari"),
               "app-specific wheel with its own shortcut opens in its target app")

        suite.expect(RadialMenuAppRouting.resolveForShortcut(
            customShortcut, in: mixedProfiles, frontmostBundleID: "com.apple.finder"
        ) == nil,
               "app-specific-only shortcut does not open in unrelated apps")

        suite.expect(RadialMenuAppRouting.resolveForShortcut(
            generalShortcut, in: mixedProfiles, frontmostBundleID: "com.apple.Safari"
        ) == .generalFallback(profile: general, frontmostBundleID: "com.apple.Safari"),
               "general wheel shortcut still opens general wheel when app wheel uses an independent trigger")

        // 5. Scope-overlap conflict checks & non-overlapping trigger sharing
        let generalTwo = RadialMenuProfile(name: "General 2")
        let chromeSameKey = RadialMenuProfile(
            name: "Chrome",
            shortcut: generalShortcut.storageValue,
            mouseButton: RadialMenuMouseTrigger.back.rawValue,
            trackpadTap: true,
            appBundleIDs: ["com.google.Chrome"],
            inheritsGeneralTrigger: false
        )
        let safariSameKey = RadialMenuProfile(
            name: "Safari Own",
            shortcut: generalShortcut.storageValue,
            mouseButton: RadialMenuMouseTrigger.back.rawValue,
            trackpadTap: true,
            appBundleIDs: ["com.apple.Safari"],
            inheritsGeneralTrigger: false
        )
        let safariSecond = RadialMenuProfile(
            name: "Safari 2",
            appBundleIDs: ["com.apple.Safari"],
            inheritsGeneralTrigger: false
        )

        suite.expect(RadialMenuAppRouting.scopesOverlap(general, generalTwo),
               "two general wheels have overlapping scopes")
        suite.expect(!RadialMenuAppRouting.scopesOverlap(general, chromeSameKey),
               "a general wheel and an app-specific wheel do not overlap")
        suite.expect(!RadialMenuAppRouting.scopesOverlap(chromeSameKey, safariSameKey),
               "two app-specific wheels for different apps do not overlap")
        suite.expect(RadialMenuAppRouting.scopesOverlap(safariSameKey, safariSecond),
               "two app-specific wheels sharing an app do overlap")

        let conflictPool = [general, generalTwo, chromeSameKey, safariSameKey, safariSecond]
        suite.expect(RadialMenuSupport.profile(using: generalShortcut, in: conflictPool, excluding: generalTwo.id) == general,
               "a second general wheel is blocked from reusing the general wheel's shortcut")
        suite.expect(RadialMenuSupport.profile(using: generalShortcut, in: conflictPool, excluding: chromeSameKey.id) == nil,
               "an app-specific wheel may reuse the general wheel's shortcut when no overlapping app wheel claims it")
        suite.expect(RadialMenuSupport.profile(using: generalShortcut, in: conflictPool, excluding: safariSecond.id) == safariSameKey,
               "a second wheel for the same app is blocked from reusing that shortcut")

        // Assigning mouse button / trackpad tap only clears overlapping scopes
        let assignedMouse = RadialMenuSupport.assigning(
            mouseButton: RadialMenuMouseTrigger.back.rawValue,
            to: chromeSameKey.id,
            in: [general, chromeSameKey, safariSameKey]
        )
        suite.expect(assignedMouse[0].mouseButton == RadialMenuMouseTrigger.back.rawValue
                && assignedMouse[1].mouseButton == RadialMenuMouseTrigger.back.rawValue
                && assignedMouse[2].mouseButton == RadialMenuMouseTrigger.back.rawValue,
               "assigning a mouse button to a non-overlapping app wheel keeps general and other app wheels intact")

        let sanitizedShared = RadialMenuSupport.sanitizedProfiles([general, chromeSameKey, safariSameKey])
        suite.expect(sanitizedShared.allSatisfy { $0.mouseButton == RadialMenuMouseTrigger.back.rawValue },
               "sanitizedProfiles preserves shared mouse buttons across non-overlapping scopes")

        let sanitizedOverlapping = RadialMenuSupport.sanitizedProfiles([
            general,
            RadialMenuProfile(name: "General Dup", mouseButton: RadialMenuMouseTrigger.back.rawValue),
        ])
        suite.expect(sanitizedOverlapping[0].mouseButton == RadialMenuMouseTrigger.back.rawValue
                && sanitizedOverlapping[1].mouseButton == RadialMenuMouseTrigger.off.rawValue,
               "sanitizedProfiles still clears duplicate mouse buttons across overlapping scopes")

        // 6. Unique shortcut deduplication for Carbon Hotkey registration
        let unique = RadialMenuAppRouting.uniqueShortcuts(in: [general, safariInherited, chromeSameKey, safariCustom])
        suite.expect(unique == [generalShortcut, customShortcut],
               "uniqueShortcuts deduplicates shared shortcuts across general and app-specific wheels")

        let defaults = UserDefaults(suiteName: "com.vorssaint.tests.radialAppRouting")!
        defaults.removePersistentDomain(forName: "com.vorssaint.tests.radialAppRouting")
        defaults.set(RadialMenuSupport.encodeProfiles([general, safariInherited, chromeSameKey, safariCustom]),
                     forKey: DefaultsKey.radialMenuProfiles)
        suite.expect(RadialMenuSupport.profileShortcuts(defaults: defaults) == [generalShortcut, customShortcut],
               "profileShortcuts returns deduplicated effective shortcuts")
        defaults.removePersistentDomain(forName: "com.vorssaint.tests.radialAppRouting")
    }
}

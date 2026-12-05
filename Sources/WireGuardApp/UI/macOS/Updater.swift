// SPDX-License-Identifier: MIT
// Copyright © 2018-2023 WireGuard LLC. All Rights Reserved.

import Cocoa
import Sparkle

/* Software updates through Sparkle. Info.plist holds the appcast URL
 * (SUFeedURL), the public EdDSA key (SUPublicEDKey) and the interval between
 * automatic checks (SUScheduledCheckInterval, 7 days). The app is sandboxed:
 * Sparkle installs an update through its installer launcher service
 * (SUEnableInstallerLauncherService), which the app reaches through the
 * mach-lookup exceptions in WireGuard.entitlements. After an update the app
 * starts again and asks macOS to replace the system extension
 * (SystemExtensionActivator). */
class Updater: NSObject, SPUStandardUserDriverDelegate, NSMenuItemValidation {
    static let shared = Updater()

    private var controller: SPUStandardUpdaterController!

    /* The menu items "Check for Updates…" of the status menu and the app menu. */
    private var menuItems = NSHashTable<NSMenuItem>.weakObjects()

    /* The version of an update that an automatic check found and the user has
     * not looked at yet. The menu items name it. */
    private var pendingVersion: String? {
        didSet { updateMenuItemTitles() }
    }

    override private init() {
        super.init()
        controller = SPUStandardUpdaterController(startingUpdater: false, updaterDelegate: nil, userDriverDelegate: self)
    }

    func start() {
        controller.startUpdater()
    }

    func makeMenuItem() -> NSMenuItem {
        let item = NSMenuItem(title: "", action: #selector(checkForUpdates(_:)), keyEquivalent: "")
        item.target = self
        menuItems.add(item)
        updateMenuItemTitles()
        return item
    }

    @objc func checkForUpdates(_ sender: Any?) {
        NSApp.activate(ignoringOtherApps: true)
        controller.checkForUpdates(sender)
    }

    func validateMenuItem(_ menuItem: NSMenuItem) -> Bool {
        if menuItem.action == #selector(checkForUpdates(_:)) {
            return controller.updater.canCheckForUpdates
        }
        return true
    }

    private func updateMenuItemTitles() {
        let title = pendingVersion.map { tr(format: "macMenuUpdateAvailable (%@)", $0) } ?? tr("macMenuCheckForUpdates")
        for item in menuItems.allObjects {
            item.title = title
        }
    }

    // MARK: SPUStandardUserDriverDelegate

    /* The app has no Dock icon while its window is closed. With gentle
     * reminders, Sparkle shows an update found by an automatic check without
     * taking the focus, and the menu items offer it until the user opens it. */
    var supportsGentleScheduledUpdateReminders: Bool { true }

    func standardUserDriverWillHandleShowingUpdate(_ handleShowingUpdate: Bool, forUpdate update: SUAppcastItem, state: SPUUserUpdateState) {
        guard !state.userInitiated else { return }
        pendingVersion = update.displayVersionString
    }

    func standardUserDriverDidReceiveUserAttention(forUpdate update: SUAppcastItem) {
        pendingVersion = nil
    }

    func standardUserDriverWillFinishUpdateSession() {
        pendingVersion = nil
    }
}

import AppKit
import Foundation

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private let audio = AudioDeviceManager()
    private let playbackProviders = PlaybackProviderRegistry()
    private let statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
    private var singleInstanceLock: FileHandle?
    private let forcedInputUIDKey = "forcedInputUID"
    private let autoSwitchKey = "autoSwitchWhenSpotifyPlays"
    private let languageKey = "language"
    private let playbackProviderKey = "playbackProviderID"
    private var timer: Timer?
    private var lastStatusText = ""

    func applicationDidFinishLaunching(_ notification: Notification) {
        guard acquireSingleInstanceLock() else {
            NSApp.terminate(nil)
            return
        }

        NSApp.setActivationPolicy(.accessory)
        UserDefaults.standard.register(defaults: [
            autoSwitchKey: true,
            languageKey: AppLanguage.system.rawValue,
            playbackProviderKey: playbackProviders.defaultProvider.id
        ])
        lastStatusText = tr(.statusStarting)

        if UserDefaults.standard.string(forKey: forcedInputUIDKey) == nil,
           let builtIn = audio.defaultBuiltInInputDevice() {
            UserDefaults.standard.set(builtIn.uid, forKey: forcedInputUIDKey)
        }

        statusItem.length = NSStatusItem.variableLength
        statusItem.button?.image = NSImage(systemSymbolName: "mic.fill", accessibilityDescription: tr(.toolTip))
        statusItem.button?.imagePosition = .imageLeading
        setStatusTitle(tr(.menuBarTitle))
        statusItem.button?.toolTip = tr(.toolTip)
        rebuildMenu()
        startMonitoring()
        evaluateAndEnforce()
    }

    private func startMonitoring() {
        timer?.invalidate()
        timer = Timer.scheduledTimer(timeInterval: 2.0, target: self, selector: #selector(timerFired(_:)), userInfo: nil, repeats: true)
    }

    @objc private func timerFired(_ timer: Timer) {
        evaluateAndEnforce()
    }

    private func evaluateAndEnforce() {
        let provider = selectedPlaybackProvider
        let state = provider.currentState()
        let enabled = UserDefaults.standard.bool(forKey: autoSwitchKey)
        defer { rebuildMenu() }

        guard enabled else {
            lastStatusText = tr(.statusAutoSwitchOff)
            setStatusTitle(tr(.menuBarTitle))
            return
        }

        switch state {
        case .playing:
            enforceForcedInput(for: provider)
        case .paused:
            lastStatusText = trf(.statusPlayerPaused, provider.displayName)
            setStatusTitle(tr(.menuBarTitle))
        case .stopped:
            lastStatusText = trf(.statusPlayerStopped, provider.displayName)
            setStatusTitle(tr(.menuBarTitle))
        case .notRunning:
            lastStatusText = trf(.statusPlayerNotRunning, provider.displayName)
            setStatusTitle(tr(.menuBarTitle))
        case .unknown:
            lastStatusText = trf(.statusCannotReadPlayerState, provider.displayName)
            setStatusTitle(tr(.menuBarTitleQuestion))
        }
    }

    private func enforceForcedInput(for provider: PlaybackProvider) {
        guard let target = forcedInputDevice() else {
            lastStatusText = tr(.statusNoForcedInputDevice)
            setStatusTitle(tr(.menuBarTitleWarning))
            return
        }

        if audio.defaultInputDeviceID() == target.id {
            lastStatusText = trf(.statusPlayerPlayingUsing, provider.displayName, target.name)
            setStatusTitle(tr(.menuBarTitleOK))
            return
        }

        do {
            try audio.setDefaultInputDevice(target.id)
            lastStatusText = trf(.statusPlayerPlayingSwitched, provider.displayName, target.name)
            setStatusTitle(tr(.menuBarTitleOK))
        } catch {
            lastStatusText = "\(tr(.statusSwitchFailedPrefix))\(error.localizedDescription)"
            setStatusTitle(tr(.menuBarTitleWarning))
        }
    }

    private func setStatusTitle(_ title: String) {
        statusItem.button?.title = title
        statusItem.button?.toolTip = tr(.toolTip)
    }

    private var selectedLanguage: AppLanguage {
        let rawValue = UserDefaults.standard.string(forKey: languageKey) ?? AppLanguage.system.rawValue
        return AppLanguage(rawValue: rawValue) ?? .system
    }

    private var effectiveLanguage: AppLanguage {
        selectedLanguage.effectiveLanguage
    }

    private func tr(_ key: LocalizedKey) -> String {
        Localizer.text(key, language: effectiveLanguage)
    }

    private func trf(_ key: LocalizedKey, _ arguments: CVarArg...) -> String {
        String(format: tr(key), arguments: arguments)
    }

    private var selectedPlaybackProvider: PlaybackProvider {
        let id = UserDefaults.standard.string(forKey: playbackProviderKey) ?? playbackProviders.defaultProvider.id
        return playbackProviders.provider(id: id) ?? playbackProviders.defaultProvider
    }

    private func languageDisplayName(_ language: AppLanguage) -> String {
        switch language {
        case .system:
            return tr(.followSystem)
        case .zhHans:
            return "简体中文"
        case .en:
            return "English"
        }
    }

    private func acquireSingleInstanceLock() -> Bool {
        let lockURL = FileManager.default.temporaryDirectory.appendingPathComponent("mac-bluetooth-mic-guard.lock")
        FileManager.default.createFile(atPath: lockURL.path, contents: nil)

        guard let handle = try? FileHandle(forWritingTo: lockURL) else { return true }
        let result = flock(handle.fileDescriptor, LOCK_EX | LOCK_NB)
        guard result == 0 else {
            try? handle.close()
            return false
        }

        singleInstanceLock = handle
        return true
    }

    private func forcedInputDevice() -> AudioInputDevice? {
        if let uid = UserDefaults.standard.string(forKey: forcedInputUIDKey),
           let device = audio.device(uid: uid) {
            return device
        }

        if let builtIn = audio.defaultBuiltInInputDevice() {
            UserDefaults.standard.set(builtIn.uid, forKey: forcedInputUIDKey)
            return builtIn
        }

        return nil
    }

    private func rebuildMenu() {
        let menu = NSMenu()
        statusItem.button?.toolTip = tr(.toolTip)

        let status = NSMenuItem(title: lastStatusText, action: nil, keyEquivalent: "")
        status.isEnabled = false
        menu.addItem(status)

        if let currentID = audio.defaultInputDeviceID(), let current = audio.inputDevices().first(where: { $0.id == currentID }) {
            let currentItem = NSMenuItem(title: "\(tr(.currentPrefix))\(current.displayName)", action: nil, keyEquivalent: "")
            currentItem.isEnabled = false
            menu.addItem(currentItem)
        }

        if let forced = forcedInputDevice() {
            let forcedItem = NSMenuItem(title: "\(tr(.forcedPrefix))\(forced.displayName)", action: nil, keyEquivalent: "")
            forcedItem.isEnabled = false
            menu.addItem(forcedItem)
        }

        let selectedPlayerItem = NSMenuItem(title: "\(tr(.selectedPlayerPrefix))\(selectedPlaybackProvider.displayName)", action: nil, keyEquivalent: "")
        selectedPlayerItem.isEnabled = false
        menu.addItem(selectedPlayerItem)

        menu.addItem(.separator())

        let autoSwitch = NSMenuItem(title: tr(.autoSwitch), action: #selector(toggleAutoSwitch), keyEquivalent: "")
        autoSwitch.target = self
        autoSwitch.state = UserDefaults.standard.bool(forKey: autoSwitchKey) ? .on : .off
        menu.addItem(autoSwitch)

        let forceNow = NSMenuItem(title: tr(.switchNow), action: #selector(switchToForcedNow), keyEquivalent: "")
        forceNow.target = self
        menu.addItem(forceNow)

        menu.addItem(.separator())

        let section = NSMenuItem(title: tr(.chooseForcedInput), action: nil, keyEquivalent: "")
        section.isEnabled = false
        menu.addItem(section)

        let forcedUID = UserDefaults.standard.string(forKey: forcedInputUIDKey)
        for device in audio.inputDevices() {
            let item = NSMenuItem(title: device.displayName, action: #selector(selectForcedInput(_:)), keyEquivalent: "")
            item.target = self
            item.representedObject = device.uid
            item.state = device.uid == forcedUID ? .on : .off
            menu.addItem(item)
        }

        menu.addItem(.separator())

        let playerItem = NSMenuItem(title: tr(.player), action: nil, keyEquivalent: "")
        let playerMenu = NSMenu()
        for provider in playbackProviders.providers {
            let item = NSMenuItem(title: provider.displayName, action: #selector(selectPlaybackProvider(_:)), keyEquivalent: "")
            item.target = self
            item.representedObject = provider.id
            item.state = selectedPlaybackProvider.id == provider.id ? .on : .off
            playerMenu.addItem(item)
        }
        menu.setSubmenu(playerMenu, for: playerItem)
        menu.addItem(playerItem)

        let languageItem = NSMenuItem(title: tr(.language), action: nil, keyEquivalent: "")
        let languageMenu = NSMenu()
        for language in AppLanguage.allCases {
            let item = NSMenuItem(title: languageDisplayName(language), action: #selector(selectLanguage(_:)), keyEquivalent: "")
            item.target = self
            item.representedObject = language.rawValue
            item.state = selectedLanguage == language ? .on : .off
            languageMenu.addItem(item)
        }
        menu.setSubmenu(languageMenu, for: languageItem)
        menu.addItem(languageItem)

        let refresh = NSMenuItem(title: tr(.refreshDevices), action: #selector(refreshDevices), keyEquivalent: "")
        refresh.target = self
        menu.addItem(refresh)

        let quit = NSMenuItem(title: tr(.quit), action: #selector(quit), keyEquivalent: "q")
        quit.target = self
        menu.addItem(quit)

        statusItem.menu = menu
    }

    @objc private func toggleAutoSwitch() {
        UserDefaults.standard.set(!UserDefaults.standard.bool(forKey: autoSwitchKey), forKey: autoSwitchKey)
        evaluateAndEnforce()
    }

    @objc private func switchToForcedNow() {
        enforceForcedInput(for: selectedPlaybackProvider)
        rebuildMenu()
    }

    @objc private func selectForcedInput(_ sender: NSMenuItem) {
        guard let uid = sender.representedObject as? String else { return }
        UserDefaults.standard.set(uid, forKey: forcedInputUIDKey)
        evaluateAndEnforce()
    }

    @objc private func refreshDevices() {
        rebuildMenu()
    }

    @objc private func selectPlaybackProvider(_ sender: NSMenuItem) {
        guard let providerID = sender.representedObject as? String,
              playbackProviders.provider(id: providerID) != nil else {
            return
        }

        UserDefaults.standard.set(providerID, forKey: playbackProviderKey)
        evaluateAndEnforce()
    }

    @objc private func selectLanguage(_ sender: NSMenuItem) {
        guard let rawValue = sender.representedObject as? String,
              AppLanguage(rawValue: rawValue) != nil else {
            return
        }

        UserDefaults.standard.set(rawValue, forKey: languageKey)
        statusItem.button?.image = NSImage(systemSymbolName: "mic.fill", accessibilityDescription: tr(.toolTip))
        evaluateAndEnforce()
    }

    @objc private func quit() {
        NSApp.terminate(nil)
    }
}

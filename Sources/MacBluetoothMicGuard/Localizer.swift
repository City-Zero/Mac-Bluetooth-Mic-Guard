import Foundation

enum AppLanguage: String, CaseIterable {
    case system
    case zhHans = "zh-Hans"
    case en

    var effectiveLanguage: AppLanguage {
        switch self {
        case .system:
            return AppLanguage.systemEffectiveLanguage
        case .zhHans, .en:
            return self
        }
    }

    static var systemEffectiveLanguage: AppLanguage {
        let preferred = Locale.preferredLanguages.first?.lowercased() ?? ""
        return preferred.hasPrefix("zh") ? .zhHans : .en
    }
}

enum LocalizedKey: String {
    case statusStarting
    case statusAutoSwitchOff
    case statusPlayerPaused
    case statusPlayerStopped
    case statusPlayerNotRunning
    case statusCannotReadPlayerState
    case statusNoForcedInputDevice
    case statusPlayerPlayingUsing
    case statusPlayerPlayingSwitched
    case statusSwitchFailedPrefix
    case menuBarTitle
    case menuBarTitleOK
    case menuBarTitleQuestion
    case menuBarTitleWarning
    case toolTip
    case currentPrefix
    case forcedPrefix
    case selectedPlayerPrefix
    case autoSwitch
    case switchNow
    case chooseForcedInput
    case player
    case language
    case followSystem
    case refreshDevices
    case quit
}

struct Localizer {
    static func text(_ key: LocalizedKey, language: AppLanguage) -> String {
        switch language.effectiveLanguage {
        case .zhHans:
            return zhHans[key] ?? en[key] ?? key.rawValue
        case .en, .system:
            return en[key] ?? key.rawValue
        }
    }

    private static let en: [LocalizedKey: String] = [
        .statusStarting: "Starting",
        .statusAutoSwitchOff: "Auto switch off",
        .statusPlayerPaused: "%@ paused",
        .statusPlayerStopped: "%@ stopped",
        .statusPlayerNotRunning: "%@ not running",
        .statusCannotReadPlayerState: "Cannot read %@ state",
        .statusNoForcedInputDevice: "No forced input device selected",
        .statusPlayerPlayingUsing: "%@ playing - using %@",
        .statusPlayerPlayingSwitched: "%@ playing - switched to %@",
        .statusSwitchFailedPrefix: "Switch failed: ",
        .menuBarTitle: "Mic Guard",
        .menuBarTitleOK: "Input OK",
        .menuBarTitleQuestion: "Input?",
        .menuBarTitleWarning: "Input!",
        .toolTip: "Mac Bluetooth Mic Guard",
        .currentPrefix: "Current: ",
        .forcedPrefix: "Forced: ",
        .selectedPlayerPrefix: "Player: ",
        .autoSwitch: "Force input while selected player plays",
        .switchNow: "Switch to forced input now",
        .chooseForcedInput: "Choose forced input",
        .player: "Player",
        .language: "Language",
        .followSystem: "Follow System",
        .refreshDevices: "Refresh devices",
        .quit: "Quit"
    ]

    private static let zhHans: [LocalizedKey: String] = [
        .statusStarting: "正在启动",
        .statusAutoSwitchOff: "自动切换已关闭",
        .statusPlayerPaused: "%@ 已暂停",
        .statusPlayerStopped: "%@ 已停止",
        .statusPlayerNotRunning: "%@ 未运行",
        .statusCannotReadPlayerState: "无法读取 %@ 状态",
        .statusNoForcedInputDevice: "未选择强制输入设备",
        .statusPlayerPlayingUsing: "%@ 正在播放 - 正在使用 %@",
        .statusPlayerPlayingSwitched: "%@ 正在播放 - 已切换到 %@",
        .statusSwitchFailedPrefix: "切换失败：",
        .menuBarTitle: "麦克风守护",
        .menuBarTitleOK: "输入 OK",
        .menuBarTitleQuestion: "输入？",
        .menuBarTitleWarning: "输入！",
        .toolTip: "Mac Bluetooth Mic Guard",
        .currentPrefix: "当前：",
        .forcedPrefix: "强制：",
        .selectedPlayerPrefix: "播放器：",
        .autoSwitch: "所选播放器播放时强制切换输入",
        .switchNow: "立即切换到强制输入",
        .chooseForcedInput: "选择强制输入设备",
        .player: "播放器",
        .language: "语言",
        .followSystem: "跟随系统",
        .refreshDevices: "刷新设备",
        .quit: "退出"
    ]
}

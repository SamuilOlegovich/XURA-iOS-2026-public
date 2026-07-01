import Foundation

enum GameMode {
    case trial
    case live

    static var current: GameMode { UserPrefs.isLiveMode ? .live : .trial }
}

import UIKit
import CoreHaptics

struct HapticManager {

    // MARK: - Simple game haptics

    /// Лёгкий тап: обычные кнопки, снятие ставки
    static func tap()      { impact(.light) }

    /// Средний: размещение ставки на поле
    static func bet()      { impact(.medium) }

    /// Мягкий: прыжок кнопки в волновой анимации
    static func jump()     { impact(.soft) }

    /// Жёсткий: остановка барабана слот-машины
    static func reelStop() { impact(.rigid) }

    /// Тяжёлый: нажатие кнопки SPIN
    static func spin()     { impact(.heavy) }

    /// Мягкий ритмичный пульс пока барабаны крутятся
    static func spinTick() { impact(.soft) }

    /// Уведомление: победа
    static func win()      { notification(.success) }

    /// Уведомление: проигрыш
    static func lose()     { notification(.error) }

    /// Мощный финальный удар при раскрытии итога: жёсткий импакт + уведомление через 70мс
    static func result(isWin: Bool) {
        impact(.rigid)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.07) {
            notification(isWin ? .success : .error)
        }
    }

    // MARK: - AirDrop-style send pattern

    /// Паттерн «отправка»: 3 нарастающих тапа → плавный вылет → финальный щелчок.
    /// Ощущение похоже на AirDrop/Apple Pay «отправить».
    static func send() {
        guard UserPrefs.hapticsEnabled else { return }

        // Fallback для устройств без CoreHaptics (iPhone 8 и старше)
        guard CHHapticEngine.capabilitiesForHardware().supportsHaptics else {
            UINotificationFeedbackGenerator().notificationOccurred(.success)
            return
        }

        do {
            let engine = try CHHapticEngine()
            // Перезапуск если движок был остановлен системой
            engine.resetHandler = { try? engine.start() }
            try engine.start()

            var events: [CHHapticEvent] = []
            let k: Float = UserPrefs.hapticsIntensity == 1 ? 0.60
                         : UserPrefs.hapticsIntensity == 3 ? 1.00
                         : 0.82   // NORMAL

            // ── 1. Три нарастающих тапа — «собираем» перед отправкой ──────
            let tapTimes:       [TimeInterval] = [0.00, 0.07, 0.14]
            let tapIntensities: [Float]        = [0.35 * k, 0.55 * k, 0.78 * k]
            let tapSharpness:   [Float]        = [0.50, 0.60, 0.72]
            for i in 0..<3 {
                events.append(CHHapticEvent(
                    eventType: .hapticTransient,
                    parameters: [
                        CHHapticEventParameter(parameterID: .hapticIntensity, value: tapIntensities[i]),
                        CHHapticEventParameter(parameterID: .hapticSharpness, value: tapSharpness[i])
                    ],
                    relativeTime: tapTimes[i]
                ))
            }

            // ── 2. Непрерывный «вылет» — низкая резкость, максимальная сила ─
            events.append(CHHapticEvent(
                eventType: .hapticContinuous,
                parameters: [
                    CHHapticEventParameter(parameterID: .hapticIntensity, value: 1.0 * k),
                    CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.04)
                ],
                relativeTime: 0.21,
                duration: 0.44
            ))

            // ── 3. Кривая затухания вылета: 1.0 → 0.0 ─────────────────────
            let fadeOut = CHHapticParameterCurve(
                parameterID: .hapticIntensityControl,
                controlPoints: [
                    .init(relativeTime: 0.21, value: 1.0),
                    .init(relativeTime: 0.65, value: 0.0)
                ],
                relativeTime: 0
            )

            // ── 4. Финальный чёткий щелчок «отправлено» ───────────────────
            events.append(CHHapticEvent(
                eventType: .hapticTransient,
                parameters: [
                    CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.75 * k),
                    CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.95)
                ],
                relativeTime: 0.72
            ))

            let pattern = try CHHapticPattern(events: events, parameterCurves: [fadeOut])
            let player  = try engine.makePlayer(with: pattern)
            try player.start(atTime: CHHapticTimeImmediate)

            // Движок остановится сам после завершения паттерна
            engine.notifyWhenPlayersFinished { _ in .stopEngine }

        } catch {
            // Хаптики некритичны — молча игнорируем ошибку
        }
    }

    // MARK: - Private

    // Лестница стилей от мягкого к жёсткому
    private static let styleLadder: [UIImpactFeedbackGenerator.FeedbackStyle] =
        [.soft, .light, .medium, .heavy, .rigid]

    private static func impact(_ base: UIImpactFeedbackGenerator.FeedbackStyle) {
        guard UserPrefs.hapticsEnabled else { return }
        let steps = UserPrefs.hapticsIntensity - 1          // 0 = SOFT · 1 = NORMAL · 2 = STRONG
        let idx   = styleLadder.firstIndex(of: base) ?? 1
        let boosted = styleLadder[min(idx + steps, styleLadder.count - 1)]
        UIImpactFeedbackGenerator(style: boosted).impactOccurred(intensity: 1.0)
    }

    private static func notification(_ type: UINotificationFeedbackGenerator.FeedbackType) {
        guard UserPrefs.hapticsEnabled else { return }
        UINotificationFeedbackGenerator().notificationOccurred(type)
    }
}

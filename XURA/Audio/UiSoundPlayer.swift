import AVFoundation

enum UiSound: CaseIterable {
    case tap            // back, nav, tabs, rules, settings items, toggles
    case select         // chip amounts, number cells, color/number pick
    case bet            // place/remove chip on roulette table
    case spin           // SPIN / BET main action
    case send           // send payment
    case copy           // copy to clipboard
    case skip           // SKIP during wait
    case win            // victory fanfare
    case lose           // defeat sound
    case rouletteStop   // ball drops into pocket
}

final class UiSoundPlayer {
    static let shared = UiSoundPlayer()
    private init() { setup() }

    private let engine   = AVAudioEngine()
    private var nodes:   [UiSound: AVAudioPlayerNode] = [:]
    private var buffers: [UiSound: AVAudioPCMBuffer]  = [:]
    private let sr: Double = 44_100

    // MARK: - Public

    func play(_ sound: UiSound) {
        guard UserPrefs.soundEnabled else { return }
        guard let node = nodes[sound], let buf = buffers[sound] else { return }
        if !engine.isRunning { try? engine.start() }
        node.scheduleBuffer(buf, at: nil, options: .interrupts)
        if !node.isPlaying { node.play() }
    }

    // MARK: - Roulette spin loop

    private var spinLoopNode:   AVAudioPlayerNode?
    private var spinLoopBuf:    AVAudioPCMBuffer?
    private var spinLoopActive  = false

    func startRouletteLoop() {
        guard UserPrefs.soundEnabled else { return }
        stopRouletteLoop()
        spinLoopActive = true
        let fmt  = AVAudioFormat(standardFormatWithSampleRate: sr, channels: 1)!
        let buf  = makeRouletteLoopBuffer(format: fmt)
        let node = AVAudioPlayerNode()
        engine.attach(node)
        engine.connect(node, to: engine.mainMixerNode, format: fmt)
        if !engine.isRunning { try? engine.start() }
        spinLoopNode = node
        spinLoopBuf  = buf
        scheduleLoop()
        node.play()
    }

    func stopRouletteLoop() {
        spinLoopActive = false
        spinLoopNode?.stop()
        if let node = spinLoopNode { engine.detach(node) }
        spinLoopNode = nil
        spinLoopBuf  = nil
    }

    private func scheduleLoop() {
        guard spinLoopActive, let node = spinLoopNode, let buf = spinLoopBuf else { return }
        node.scheduleBuffer(buf, at: nil, options: []) { [weak self] in
            DispatchQueue.main.async { self?.scheduleLoop() }
        }
    }

    // 1-second seamlessly-loopable buffer:
    //   100 Hz  — low rumble of the spinning wheel
    //   900 Hz AM@10 Hz — ball ticking past pockets (10 clicks/s)
    // All frequencies are whole-cycle multiples of 1 s → no pop at loop boundary.
    private func makeRouletteLoopBuffer(format: AVAudioFormat) -> AVAudioPCMBuffer {
        let n = AVAudioFrameCount(sr)   // exactly 1 second
        let buf = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: n)!
        buf.frameLength = n
        let ch = buf.floatChannelData![0]
        for i in 0..<Int(n) {
            let t = Double(i) / sr
            let rumble = 0.09 * sin(2 * .pi * 100 * t)
            let click  = 0.11 * (0.5 + 0.5 * sin(2 * .pi * 10 * t)) * sin(2 * .pi * 900 * t)
            ch[i] = Float(rumble + click)
        }
        return buf
    }

    // MARK: - Setup

    private func setup() {
        try? AVAudioSession.sharedInstance().setCategory(.ambient, options: .mixWithOthers)
        try? AVAudioSession.sharedInstance().setActive(true)
        let fmt = AVAudioFormat(standardFormatWithSampleRate: sr, channels: 1)!
        for s in UiSound.allCases {
            let node = AVAudioPlayerNode()
            engine.attach(node)
            engine.connect(node, to: engine.mainMixerNode, format: fmt)
            nodes[s] = node
            buffers[s] = makeBuffer(s, format: fmt)
        }
        try? engine.start()
    }

    // MARK: - Buffer factory

    private func makeBuffer(_ sound: UiSound, format: AVAudioFormat) -> AVAudioPCMBuffer {
        switch sound {
        case .tap:          return sine(freq: 1000, dur: 0.025, vol: 0.22, format: format)
        case .select:       return sine(freq: 1200, dur: 0.030, vol: 0.26, format: format)
        case .bet:          return chord(freqs: [740, 988], dur: 0.040, vol: 0.28, format: format)
        case .spin:         return chirp(f0: 280, f1: 1100, dur: 0.110, vol: 0.32, format: format)
        case .send:         return melody(freqs: [880, 1109, 1320], noteDur: 0.055, format: format)
        case .copy:         return sine(freq: 1400, dur: 0.018, vol: 0.18, format: format)
        case .skip:         return chirp(f0: 880, f1: 420, dur: 0.075, vol: 0.24, format: format)
        case .win:          return melody(freqs: [523, 659, 784, 1047], noteDur: 0.075, format: format)
        case .lose:         return melody(freqs: [392, 330, 262], noteDur: 0.090, format: format)
        case .rouletteStop: return chord(freqs: [180, 270, 360], dur: 0.065, vol: 0.34, format: format)
        }
    }

    // MARK: - Generators

    private func sine(freq: Double, dur: Double, vol: Float, format: AVAudioFormat) -> AVAudioPCMBuffer {
        let n = AVAudioFrameCount(dur * sr)
        let buf = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: n)!
        buf.frameLength = n
        let ch = buf.floatChannelData![0]
        for i in 0..<Int(n) {
            let t = Double(i) / sr
            ch[i] = Float(env(t, dur: dur, atk: 0.003, rel: 0.012) * Double(vol) * sin(2 * .pi * freq * t))
        }
        return buf
    }

    private func chord(freqs: [Double], dur: Double, vol: Float, format: AVAudioFormat) -> AVAudioPCMBuffer {
        let n = AVAudioFrameCount(dur * sr)
        let buf = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: n)!
        buf.frameLength = n
        let ch = buf.floatChannelData![0]
        let v = Double(vol) / Double(freqs.count)
        for i in 0..<Int(n) {
            let t = Double(i) / sr
            let e = env(t, dur: dur, atk: 0.003, rel: 0.015)
            ch[i] = Float(e * v * freqs.reduce(0) { $0 + sin(2 * .pi * $1 * t) })
        }
        return buf
    }

    private func chirp(f0: Double, f1: Double, dur: Double, vol: Float, format: AVAudioFormat) -> AVAudioPCMBuffer {
        let n = AVAudioFrameCount(dur * sr)
        let buf = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: n)!
        buf.frameLength = n
        let ch = buf.floatChannelData![0]
        var phase: Double = 0
        for i in 0..<Int(n) {
            let p = Double(i) / Double(n)
            let freq = f0 + (f1 - f0) * p
            ch[i] = Float(sin(.pi * p) * Double(vol) * sin(phase))
            phase += 2 * .pi * freq / sr
            if phase > 2 * .pi { phase -= 2 * .pi }
        }
        return buf
    }

    private func melody(freqs: [Double], noteDur: Double, format: AVAudioFormat) -> AVAudioPCMBuffer {
        let n = AVAudioFrameCount(noteDur * Double(freqs.count) * sr)
        let buf = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: n)!
        buf.frameLength = n
        let ch = buf.floatChannelData![0]
        for (idx, freq) in freqs.enumerated() {
            let start = Int(Double(idx) * noteDur * sr)
            let end   = min(start + Int(noteDur * sr), Int(n))
            for i in start..<end {
                let t = Double(i - start) / sr
                ch[i] = Float(env(t, dur: noteDur, atk: 0.005, rel: 0.020) * 0.28 * sin(2 * .pi * freq * t))
            }
        }
        return buf
    }

    private func env(_ t: Double, dur: Double, atk: Double, rel: Double) -> Double {
        if t < atk { return t / atk }
        let relStart = dur - rel
        if t > relStart { return max(0, (dur - t) / rel) }
        return 1.0
    }
}

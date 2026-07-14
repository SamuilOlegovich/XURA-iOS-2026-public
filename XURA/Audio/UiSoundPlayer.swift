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
    case slotReelStop   // mechanical reel hits stop peg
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
        ensureEngineRunning()
        node.scheduleBuffer(buf, at: nil, options: .interrupts)
        if !node.isPlaying { node.play() }
    }

    // MARK: - Roulette spin loop (real audio file)

    private var spinPlayer:     AVAudioPlayer?
    private var spinDecelTask:  Task<Void, Never>?

    // MARK: - Slot spin loop (synthetic, AVAudioEngine)

    private var slotLoopNode:   AVAudioPlayerNode?
    private var slotVarispeed:  AVAudioUnitVarispeed?
    private var slotLoopBuf:    AVAudioPCMBuffer?
    private var slotDecelTask:  Task<Void, Never>?

    func startRouletteLoop() {
        guard UserPrefs.soundEnabled else { return }
        stopRouletteLoop()
        guard let url = Bundle.main.url(forResource: "roulette_spin", withExtension: "mp3") else { return }
        let player = try? AVAudioPlayer(contentsOf: url)
        player?.enableRate    = true
        player?.numberOfLoops = -1
        player?.volume        = 0.75
        player?.rate          = 1.0
        player?.play()
        spinPlayer = player
    }

    // Called when wheel starts decelerating: smoothly drops rate 1.0 → 0.5 over ~4 s
    func decelerateRouletteLoop() {
        guard spinPlayer != nil else { return }
        spinDecelTask?.cancel()
        spinDecelTask = Task { @MainActor [weak self] in
            guard let self else { return }
            let steps = 80                          // 80 × 50 ms = 4 s
            for step in 1...steps {
                guard !Task.isCancelled, self.spinPlayer != nil else { return }
                let progress = Float(step) / Float(steps)
                self.spinPlayer?.rate = 1.0 - 0.5 * progress   // 1.0 → 0.5
                try? await Task.sleep(for: .milliseconds(50))
            }
        }
    }

    func stopRouletteLoop() {
        spinDecelTask?.cancel()
        spinDecelTask = nil
        spinPlayer?.stop()
        spinPlayer = nil
    }

    func startSlotLoop() {
        guard UserPrefs.soundEnabled else { return }
        stopSlotLoop()
        guard let node = slotLoopNode, let buf = slotLoopBuf else { return }
        ensureEngineRunning()
        slotVarispeed?.rate = 1.0
        node.volume = 0.55
        node.scheduleBuffer(buf, at: nil, options: [.loops, .interruptsAtLoop])
        node.play()
    }

    // Smoothly drops the playback rate from 1.0 → 0.28 over ~5 s (three-reel stop sequence)
    func decelerateSlotLoop() {
        guard slotLoopNode?.isPlaying == true else { return }
        slotDecelTask?.cancel()
        slotDecelTask = Task { @MainActor [weak self] in
            guard let self else { return }
            let steps = 100                          // 100 × 50 ms = 5 s
            for step in 1...steps {
                guard !Task.isCancelled, self.slotLoopNode?.isPlaying == true else { return }
                let progress = Float(step) / Float(steps)
                self.slotVarispeed?.rate = 1.0 - 0.72 * progress   // 1.0 → 0.28
                try? await Task.sleep(for: .milliseconds(50))
            }
        }
    }

    func stopSlotLoop() {
        slotDecelTask?.cancel()
        slotDecelTask = nil
        slotLoopNode?.stop()
        slotLoopNode?.reset()   // clean slate so the next scheduleBuffer+play works reliably
    }

    // MARK: - Engine resilience

    private func ensureEngineRunning() {
        guard !engine.isRunning else { return }
        try? AVAudioSession.sharedInstance().setCategory(.ambient, options: .mixWithOthers)
        try? AVAudioSession.sharedInstance().setActive(true)
        try? engine.start()
    }

    // Restart engine after iOS audio interruption ends (alarm, call, etc.)
    @objc private func handleInterruption(_ notification: Notification) {
        guard
            let info    = notification.userInfo,
            let typeRaw = info[AVAudioSessionInterruptionTypeKey] as? UInt,
            typeRaw == AVAudioSession.InterruptionType.ended.rawValue
        else { return }
        ensureEngineRunning()
    }

    // MARK: - Setup

    private func setup() {
        try? AVAudioSession.sharedInstance().setCategory(.ambient, options: .mixWithOthers)
        try? AVAudioSession.sharedInstance().setActive(true)

        NotificationCenter.default.addObserver(
            self,
            selector: #selector(handleInterruption),
            name: AVAudioSession.interruptionNotification,
            object: AVAudioSession.sharedInstance()
        )
        let fmt = AVAudioFormat(standardFormatWithSampleRate: sr, channels: 1)!
        for s in UiSound.allCases {
            let node = AVAudioPlayerNode()
            engine.attach(node)
            engine.connect(node, to: engine.mainMixerNode, format: fmt)
            nodes[s] = node
            buffers[s] = makeBuffer(s, format: fmt)
        }

        // Slot loop: synthetic ticking buffer → varispeed → mixer
        let loopNode  = AVAudioPlayerNode()
        let varispeed = AVAudioUnitVarispeed()
        engine.attach(loopNode)
        engine.attach(varispeed)
        engine.connect(loopNode,  to: varispeed,           format: fmt)
        engine.connect(varispeed, to: engine.mainMixerNode, format: fmt)
        slotLoopNode  = loopNode
        slotVarispeed = varispeed
        slotLoopBuf   = makeSlotLoopBuffer(format: fmt)

        try? engine.start()
    }

    // MARK: - Buffer factory

    private func makeBuffer(_ sound: UiSound, format: AVAudioFormat) -> AVAudioPCMBuffer {
        switch sound {
        case .tap:          return sine(freq: 1000, dur: 0.025, vol: 0.22, format: format)
        case .select:       return sine(freq: 1200, dur: 0.030, vol: 0.26, format: format)
        case .bet:          return chord(freqs: [740, 988], dur: 0.040, vol: 0.28, format: format)
        case .spin:         return chirp(f0: 280, f1: 1100, dur: 0.110, vol: 0.32, format: format)
        case .send:         return sendLaunch(format: format)
        case .copy:         return sine(freq: 1400, dur: 0.018, vol: 0.18, format: format)
        case .skip:         return chirp(f0: 880, f1: 420, dur: 0.075, vol: 0.24, format: format)
        case .win:          return winFanfare(format: format)
        case .lose:         return loseMelody(format: format)
        case .rouletteStop: return chord(freqs: [180, 270, 360], dur: 0.065, vol: 0.34, format: format)
        case .slotReelStop: return slotImpact(format: format)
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

    // Rising exponential frequency sweep ("whoosh up") + bright sparkle ping at the peak.
    // Total ~0.30 s — sounds like a coin launching and disappearing into the air.
    private func sendLaunch(format: AVAudioFormat) -> AVAudioPCMBuffer {
        let sweepDur = 0.170
        let pingDur  = 0.140
        let gap      = 0.008
        let total    = sweepDur + gap + pingDur
        let n        = AVAudioFrameCount(total * sr)
        let buf      = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: n)!
        buf.frameLength = n
        let ch       = buf.floatChannelData![0]

        // Sweep: sine at exponentially rising freq 220 Hz → ~3 000 Hz
        var phase: Double = 0
        let sweepN = Int(sweepDur * sr)
        for i in 0..<sweepN {
            let p    = Double(i) / Double(sweepN)
            let freq = 220.0 * pow(13.6, p)                // exponential: 220 → ~3 000 Hz
            let e    = sin(.pi * p * 0.98) * 0.50          // smooth bell envelope
            ch[i]   = Float(e * sin(phase))
            phase  += 2 * .pi * freq / sr
            if phase > 2 * .pi { phase -= 2 * .pi }
        }

        // Sparkle ping: two close partials that quickly decay — shimmer at the top
        let pingStart = Int((sweepDur + gap) * sr)
        let pingN     = Int(pingDur * sr)
        for i in 0..<pingN {
            guard pingStart + i < Int(n) else { break }
            let t  = Double(i) / sr
            let e  = exp(-t * 32.0)
            ch[pingStart + i] += Float(e * 0.38 * sin(2 * .pi * 2900 * t))
            ch[pingStart + i] += Float(e * 0.22 * sin(2 * .pi * 3700 * t))
        }

        return buf
    }

    // Heavy mechanical stop: sub-bass punch + main thud + two click harmonics + body resonance.
    private func slotImpact(format: AVAudioFormat) -> AVAudioPCMBuffer {
        let dur = 0.30
        let n = AVAudioFrameCount(dur * sr)
        let buf = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: n)!
        buf.frameLength = n
        let ch = buf.floatChannelData![0]
        for i in 0..<Int(n) {
            let t = Double(i) / sr
            let sub    = exp(-t * 48.0)  * sin(2 * .pi * 55   * t) * 0.45  // sub-bass punch
            let thud   = exp(-t * 22.0)  * sin(2 * .pi * 85   * t) * 0.72  // main low thud
            let body   = exp(-t * 13.0)  * sin(2 * .pi * 200  * t) * 0.32  // cabinet resonance
            let click  = exp(-t * 460.0) * sin(2 * .pi * 1500 * t) * 0.50  // pawl snap
            let click2 = exp(-t * 300.0) * sin(2 * .pi * 2400 * t) * 0.28  // click harmonic
            ch[i] = Float(sub + thud + body + click + click2)
        }
        return buf
    }

    // Victory fanfare: ascending C-major arpeggio then held triumphant chord.
    private func winFanfare(format: AVAudioFormat) -> AVAudioPCMBuffer {
        // ── Phase 1: fast 9-note ascending run, 2 octaves (0.25 s) ──────────
        // Crescendo: each note louder than the previous
        let runNotes: [(freq: Double, dur: Double, vol: Double)] = [
            (523.25,  0.026, 0.32),  // C5
            (587.33,  0.024, 0.35),  // D5
            (659.25,  0.024, 0.38),  // E5
            (783.99,  0.024, 0.41),  // G5
            (880.00,  0.024, 0.44),  // A5
            (1046.50, 0.026, 0.48),  // C6
            (1318.51, 0.028, 0.52),  // E6
            (1567.98, 0.030, 0.57),  // G6
            (2093.00, 0.044, 0.64),  // C7 — peak, held
        ]
        let runDur = runNotes.reduce(0.0) { $0 + $1.dur }   // ~0.25 s

        // ── Phase 2: massive chord C3→C6 (1.70 s sustain) ───────────────────
        // Deep bass added for physical weight
        let chordFreqs: [Double] = [
            130.81,   // C3 — sub bass
            196.00,   // G3
            261.63,   // C4
            329.63,   // E4
            392.00,   // G4
            523.25,   // C5
            659.25,   // E5
            783.99,   // G5
            1046.50,  // C6
        ]
        let chordOffset = runDur + 0.012
        let chordDur    = 1.70

        // ── Phase 3: bouncy happy jingle riding on top (starts 0.08 s in) ───
        // Pentatonic major pattern: C6-E6-G6-A6-C7 up then down — "celebration"
        let jingleOffset = chordOffset + 0.08
        let jingleNotes: [(freq: Double, dur: Double)] = [
            (1046.50, 0.078),  // C6
            (1318.51, 0.075),  // E6
            (1567.98, 0.075),  // G6
            (1760.00, 0.078),  // A6
            (2093.00, 0.105),  // C7  — top note, held
            (1760.00, 0.068),  // A6  \ bounce down
            (1567.98, 0.068),  // G6
            (1318.51, 0.068),  // E6
            (1046.50, 0.190),  // C6  — long final note
        ]
        let jingleDur = jingleNotes.reduce(0.0) { $0 + $1.dur }  // ~0.805 s

        // ── Phase 4: crowd cheer (starts with chord, 3.2 s duration) ─────────
        let cheerOffset = chordOffset
        let cheerDur    = 3.20

        let totalDur = max(chordOffset + chordDur,
                           jingleOffset + jingleDur,
                           cheerOffset  + cheerDur)   // ~3.46 s
        let n   = AVAudioFrameCount(totalDur * sr)
        let buf = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: n)!
        buf.frameLength = n
        let ch  = buf.floatChannelData![0]

        // ── Write ascending run ───────────────────────────────────────────────
        var tOff = 0.0
        for note in runNotes {
            let start = Int(tOff * sr)
            let samps = Int(note.dur * sr)
            for i in 0..<samps {
                guard start + i < Int(n) else { break }
                let t = Double(i) / sr
                let e = env(t, dur: note.dur, atk: 0.002, rel: 0.010)
                ch[start + i] += Float(e * note.vol        * sin(2 * .pi * note.freq       * t))
                ch[start + i] += Float(e * note.vol * 0.30 * sin(2 * .pi * note.freq * 2.0 * t))
            }
            tOff += note.dur
        }

        // ── Write chord ───────────────────────────────────────────────────────
        let cStart = Int(chordOffset * sr)
        let cSamps = Int(chordDur    * sr)
        let cVol   = 0.74 / Double(chordFreqs.count)
        for i in 0..<cSamps {
            guard cStart + i < Int(n) else { break }
            let t = Double(i) / sr
            let e = env(t, dur: chordDur, atk: 0.004, rel: 0.50)
            ch[cStart + i] += Float(e * cVol * chordFreqs.reduce(0.0) { $0 + sin(2 * .pi * $1 * t) })
            // Bell shimmer at hit: 4 harmonics, decays in ~250 ms
            let sp = exp(-t * 12.0)
            ch[cStart + i] += Float(sp * 0.09 * sin(2 * .pi * 2093.0 * t))
            ch[cStart + i] += Float(sp * 0.07 * sin(2 * .pi * 2637.0 * t))
            ch[cStart + i] += Float(sp * 0.05 * sin(2 * .pi * 3136.0 * t))
            ch[cStart + i] += Float(sp * 0.03 * sin(2 * .pi * 4186.0 * t))
        }

        // ── Write bouncy jingle ───────────────────────────────────────────────
        var jOff = jingleOffset
        for note in jingleNotes {
            let start = Int(jOff * sr)
            let samps = Int(note.dur * sr)
            for i in 0..<samps {
                guard start + i < Int(n) else { break }
                let t = Double(i) / sr
                // Short staccato attack + quick release = bouncy feel
                let e = env(t, dur: note.dur, atk: 0.004, rel: 0.028)
                ch[start + i] += Float(e * 0.44 * sin(2 * .pi * note.freq       * t))
                ch[start + i] += Float(e * 0.14 * sin(2 * .pi * note.freq * 2.0 * t))
            }
            jOff += note.dur
        }

        // ── Write crowd cheer ─────────────────────────────────────────────────
        // Layer A — applause: band-pass noise (300–4 kHz) with clapping flutter
        // Layer B — "WOOOO!": many voices rising 320→740 Hz with vibrato

        var seed: UInt32 = 0xCAFE_BABE
        func nz() -> Double {
            seed = seed &* 1_664_525 &+ 1_013_904_223
            return Double(Int32(bitPattern: seed)) / Double(Int32.max)
        }
        var lpLo: Double = 0, lpHi: Double = 0
        let aLo = exp(-2 * .pi * 300  / sr)
        let aHi = exp(-2 * .pi * 4000 / sr)
        var wooPhase: Double = 0

        let cheerIdx = Int(cheerOffset * sr)
        for i in 0..<Int(cheerDur * sr) {
            let absIdx = cheerIdx + i
            guard absIdx < Int(n) else { break }
            let t = Double(i) / sr

            // Envelope: 100 ms rise, sustain, 750 ms fade
            let rise   = min(1.0, t / 0.10)
            let fall   = t > (cheerDur - 0.75) ? max(0.0, (cheerDur - t) / 0.75) : 1.0
            let eCheer = rise * fall

            // Applause noise
            let raw  = nz()
            lpHi = aHi * lpHi + (1 - aHi) * raw
            lpLo = aLo * lpLo + (1 - aLo) * raw
            let band     = lpHi - lpLo
            let flutter  = 0.52 + 0.48 * sin(2 * .pi * 6.8 * t)        // clapping rhythm
            let swell    = 0.72 + 0.28 * sin(2 * .pi * 1.3 * t + 0.6)  // excitement waves
            let applause = band * flutter * swell * 0.26

            // Cheering voices (rises fast in excitement, peaks, stays up)
            let wooFreq = 320.0 + min(t / 1.0, 1.0) * 420.0            // 320→740 Hz in 1 s
            let vibrato = 1.0 + 0.018 * sin(2 * .pi * 5.5 * t)
            let woo     = sin(wooPhase)               * 0.13
                        + sin(wooPhase * 1.47 + 0.51) * 0.07
                        + sin(wooPhase * 2.00 + 1.23) * 0.06
                        + sin(wooPhase * 2.73 + 0.88) * 0.04
                        + sin(wooPhase * 3.41 + 1.55) * 0.02   // extra shimmer
            wooPhase += 2 * .pi * wooFreq * vibrato / sr
            if wooPhase > 2 * .pi { wooPhase -= 2 * .pi }

            ch[absIdx] += Float((applause + woo) * eCheer * 0.62)
        }

        // ── Write coin shower ─────────────────────────────────────────────────
        // ~45 metallic coin clinks spread over 2.8 s.
        // Density follows a bell curve peaked at 0.8 s (jackpot moment).
        // Each coin: inharmonic metallic ring (3 partials) + brief impact transient.

        var cSeed: UInt32 = 0xF00D_CAFE   // schedules coin timing & pitch
        func cRand() -> Double {
            cSeed = cSeed &* 1_664_525 &+ 1_013_904_223
            return Double(cSeed) / Double(UInt32.max)           // 0 … 1
        }
        var iSeed: UInt32 = 0xBEEF_DEAD   // separate RNG for per-sample impact noise
        func iRand() -> Double {
            iSeed = iSeed &* 1_664_525 &+ 1_013_904_223
            return Double(Int32(bitPattern: iSeed)) / Double(Int32.max)   // -1 … 1
        }

        // Base frequencies for coin pitch variety (2.1–4.6 kHz — typical coin ring)
        let coinPitches: [Double] = [2100, 2450, 2780, 3050, 3300, 3650, 3950, 4250, 4580,
                                     2600, 2950, 3400, 3750, 4100, 2300, 3800, 4400]

        var coinT = chordOffset           // first coin lands with the chord hit
        var coinN = 0
        while coinN < 48 && coinT < chordOffset + 2.85 {
            let phase   = coinT - chordOffset                    // 0 … 2.85
            // Bell-curve density: peak at 0.8 s, σ ≈ 0.65 s
            let density = exp(-pow((phase - 0.80) / 0.65, 2))   // 0 … 1
            let minGap  = 0.022 + (1.0 - density) * 0.110       // 22 ms at peak, 132 ms at tails
            let gap     = minGap + cRand() * minGap * 0.9

            // Pitch: base coin freq ±12 % random variance
            let baseF   = coinPitches[coinN % coinPitches.count]
            let freq    = baseF * (0.88 + cRand() * 0.24)

            // Volume: quieter coins at the tails for realism
            let vol     = 0.10 + density * 0.12 + cRand() * 0.06

            // Write one coin: 3 inharmonic metallic partials + noise transient
            let hitIdx  = Int(coinT * sr)
            let coinLen = Int(0.24 * sr)
            for k in 0..<coinLen {
                let idx = hitIdx + k
                guard idx < Int(n) else { break }
                let t   = Double(k) / sr
                let r1  = exp(-t * 28.0)   // fundamental ring
                let r2  = exp(-t * 40.0)   // 2nd partial (inharmonic, faster decay)
                let r3  = exp(-t * 55.0)   // 3rd partial (even faster)
                let tr  = exp(-t * 110.0)  // impact transient — very short burst
                let s   = r1        * sin(2 * .pi * freq        * t) * vol
                        + r2 * 0.55 * sin(2 * .pi * freq * 1.48 * t) * vol
                        + r3 * 0.35 * sin(2 * .pi * freq * 2.03 * t) * vol
                        + tr * 0.70 * iRand() * vol                   // click transient
                ch[idx] += Float(s)
            }

            coinT += gap
            coinN += 1
        }

        return buf
    }

    // Defeat melody: descending minor passage + low dark chord.
    private func loseMelody(format: AVAudioFormat) -> AVAudioPCMBuffer {
        // Descending minor "wah-wah" pattern
        let descNotes: [(freq: Double, dur: Double)] = [
            (783.99, 0.110), // G5
            (698.46, 0.110), // F5
            (622.25, 0.110), // Eb5
            (554.37, 0.130), // Db5
            (466.16, 0.280), // Bb4 — held longer
        ]
        let descTotalDur = descNotes.reduce(0.0) { $0 + $1.dur }

        // Final minor chord Bb3+F4+Bb4
        let finalFreqs: [Double] = [233.08, 349.23, 466.16]
        let finalDur = 0.60
        let gap = 0.025

        let totalDur = descTotalDur + gap + finalDur
        let n = AVAudioFrameCount(totalDur * sr)
        let buf = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: n)!
        buf.frameLength = n
        let ch = buf.floatChannelData![0]

        // Descending melody
        var tOff = 0.0
        for note in descNotes {
            let start = Int(tOff * sr)
            let samps = Int(note.dur * sr)
            for i in 0..<samps {
                guard start + i < Int(n) else { break }
                let t = Double(i) / sr
                let e = env(t, dur: note.dur, atk: 0.006, rel: 0.045)
                ch[start + i] += Float(e * 0.30 * sin(2 * .pi * note.freq * t))
                // Add minor 3rd shadow for sadness
                ch[start + i] += Float(e * 0.11 * sin(2 * .pi * note.freq * 1.1892 * t))
            }
            tOff += note.dur
        }

        // Final dark chord
        let fStart = Int((tOff + gap) * sr)
        let fSamps = Int(finalDur * sr)
        let fVol = 0.65 / Double(finalFreqs.count)
        for i in 0..<fSamps {
            guard fStart + i < Int(n) else { break }
            let t = Double(i) / sr
            let e = env(t, dur: finalDur, atk: 0.018, rel: 0.38)
            ch[fStart + i] += Float(e * fVol * finalFreqs.reduce(0.0) { $0 + sin(2 * .pi * $1 * t) })
        }

        return buf
    }

    // Rapid mechanical ticking loop for slot spin.
    // 0.5 s buffer × 10 clicks → 20 clicks/s at rate 1.0.
    // AVAudioUnitVarispeed lowers rate+pitch together as reels decelerate.
    private func makeSlotLoopBuffer(format: AVAudioFormat) -> AVAudioPCMBuffer {
        let loopDur = 0.5
        let n = AVAudioFrameCount(loopDur * sr)
        let buf = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: n)!
        buf.frameLength = n
        let ch = buf.floatChannelData![0]

        let tickCount = 10
        let spacing   = Int(loopDur * sr) / tickCount

        for tick in 0..<tickCount {
            let offset     = tick * spacing
            let tickFrames = min(Int(0.016 * sr), Int(n) - offset)
            for i in 0..<tickFrames {
                let t   = Double(i) / sr
                let env = exp(-t * 320.0)                          // ~3 ms decay
                // Two inharmonic partials for a metallic, non-electronic character
                let s = env * (sin(2 * .pi * 1150 * t) * 0.50 +
                                sin(2 * .pi * 1870 * t) * 0.20 +
                                sin(2 * .pi *  620 * t) * 0.18)
                ch[offset + i] = Float(s)
            }
        }
        return buf
    }
}

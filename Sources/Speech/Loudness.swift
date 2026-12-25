import Foundation

extension Sound {
    func leveled() -> Sound? {
        guard !samples.isEmpty else { return nil }
        let frameLength = Int(sampleRate * SECONDS.FRAME)
        let powers = framePowers(frameLength)
        let loudest = decibels(powers.max() ?? 0)
        guard loudest > DECIBELS.SILENCE else { return nil }

        let gain = gain(speech: powers.filter { decibels($0) > loudest - DECIBELS.SPEECH_RANGE })
        let onset = powers.firstIndex { decibels($0) > loudest - DECIBELS.ONSET_RANGE } ?? 0
        let word = fadingOut(samples[(onset * frameLength)...].map { $0 * gain })
        let silence = [Float](repeating: 0, count: Int(sampleRate * SECONDS.LEADING_SILENCE))
        return Sound(samples: silence + word, sampleRate: sampleRate)
    }

    private func framePowers(_ frameLength: Int) -> [Double] {
        stride(from: 0, to: samples.count, by: frameLength).map { start in
            let frame = samples[start..<min(start + frameLength, samples.count)]
            return frame.reduce(0) { $0 + Double($1) * Double($1) } / Double(frame.count)
        }
    }

    private func gain(speech powers: [Double]) -> Float {
        let average = powers.reduce(0, +) / Double(powers.count)
        let peak = Double(samples.map(abs).max() ?? 1)
        return Float(min(amplitude(DECIBELS.TARGET - decibels(average)), amplitude(DECIBELS.PEAK) / peak))
    }

    private func fadingOut(_ word: [Float]) -> [Float] {
        var word = word
        let length = min(Int(sampleRate * SECONDS.FADE_OUT), word.count)
        for step in 0..<length { word[word.count - 1 - step] *= Float(step) / Float(length) }
        return word
    }
}

private func decibels(_ power: Double) -> Double { 10 * log10(power) }
private func amplitude(_ decibels: Double) -> Double { pow(10, decibels / 20) }

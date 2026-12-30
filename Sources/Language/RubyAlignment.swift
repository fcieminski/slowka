import WordModel

struct RubyAlignment {
    let runs: [JapaneseReading.Run]
    let reading: [Character]

    func mostEven() -> [RubySegment]? {
        var costs: [Double?] = reading.map { _ in nil } + [0]
        var lengths: [[Int]] = []
        for run in runs.reversed() {
            let choices = run.isKana ? kanaChoices(run, costsAfter: costs) : kanjiChoices(run, costsAfter: costs)
            costs = choices.map { $0?.cost }
            lengths.append(choices.map { $0?.length ?? 0 })
        }
        guard costs[0] != nil else { return nil }
        return segments(lengths: lengths.reversed())
    }

    private func kanaChoices(_ run: JapaneseReading.Run, costsAfter: [Double?]) -> [Choice?] {
        let kana = Array(Script.hiragana(run.text))
        return costsAfter.indices.map { start in
            guard reading[start...].starts(with: kana), let cost = costsAfter[start + kana.count] else { return nil }
            return Choice(length: kana.count, cost: cost)
        }
    }

    private func kanjiChoices(_ run: JapaneseReading.Run, costsAfter: [Double?]) -> [Choice?] {
        let kanjiCount = Double(run.text.count)
        return costsAfter.indices.map { start in
            guard start < reading.count, !JapaneseReading.KANA_NEVER_FIRST_IN_READING.contains(reading[start]) else { return nil }
            var best: Choice?
            for length in 1...reading.count - start {
                guard let costAfter = costsAfter[start + length] else { continue }
                let cost = Double(length * length) / kanjiCount + costAfter
                if best.map({ cost < $0.cost }) ?? true { best = Choice(length: length, cost: cost) }
            }
            return best
        }
    }

    private func segments(lengths: [[Int]]) -> [RubySegment] {
        var start = 0
        return zip(runs, lengths).map { run, lengths in
            let end = start + lengths[start]
            defer { start = end }
            return RubySegment(base: run.text, ruby: run.isKana ? "" : String(reading[start..<end]))
        }
    }
}

extension RubyAlignment {
    private struct Choice {
        let length: Int
        let cost: Double
    }
}

import AVFoundation

extension AVSpeechSynthesisVoice {
    static func ranked(for language: String, among voices: [AVSpeechSynthesisVoice] = speechVoices()) -> [AVSpeechSynthesisVoice]
    {
        let mainRegion = mainRegion(of: language)
        let suitable = voices.filter { $0.speaks(language) && $0.voiceTraits.isDisjoint(with: UNWANTED_TRAITS) }
        return suitable.sorted { $0.rank(mainRegion: mainRegion) < $1.rank(mainRegion: mainRegion) }
    }

    private static func mainRegion(of language: String) -> String {
        Locale.Language(identifier: Locale.Language(identifier: language).maximalIdentifier).region?.identifier ?? ""
    }

    private func speaks(_ wanted: String) -> Bool { language == wanted || language.hasPrefix(wanted + "-") }

    private func rank(mainRegion: String) -> (Int, Int, Int, String) {
        (
            -quality.rawValue,
            language.hasSuffix("-" + mainRegion) ? 0 : 1,
            identifier.hasPrefix(Self.NATURAL_VOICE_PREFIX) ? 0 : 1,
            identifier
        )
    }
}

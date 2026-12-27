import Speech

extension Voice {
    var title: String {
        guard let quality = Self.QUALITY_NAMES[quality], !name.contains("(") else { return name }
        return "\(name) (\(quality))"
    }
}

import Foundation
import WordModel

enum PolishCount {
    static func words(_ count: Int) -> String {
        "\(count.formatted(.number.locale(LOCALES.POLISH))) \(formOfWord(for: count))"
    }

    private static func formOfWord(for count: Int) -> String {
        if count == 1 { return "słowo" }
        let endsWithTwoToFour = (2...4).contains(count % 10)
        let endsWithTeen = (12...14).contains(count % 100)
        return endsWithTwoToFour && !endsWithTeen ? "słowa" : "słów"
    }
}

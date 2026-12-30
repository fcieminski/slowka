import Foundation
import WordModel

extension SQLValue {
    static func date(_ date: Date) -> SQLValue { .real(date.timeIntervalSince1970) }
    static func bytes(_ bytes: Data) -> SQLValue { .text(bytes.base64EncodedString()) }
}

extension Database.Row {
    func date(_ column: Int32) -> Date { Date(timeIntervalSince1970: real(column)) }
    func bytes(_ column: Int32) -> Data { Data(base64Encoded: text(column)) ?? Data() }
}

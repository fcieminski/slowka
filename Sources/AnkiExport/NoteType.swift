import Foundation

enum NoteType {
    static var json: [String: Any] {
        [
            "id": ID, "name": NAME, "type": 0, "mod": MODIFIED_AT, "usn": -1, "sortf": 0, "did": AnkiDeck.DEFAULT.id,
            "css": CardTemplates.CSS, "latexPre": "", "latexPost": "", "req": [], "flds": fields, "tmpls": templates,
        ]
    }

    private static var fields: [[String: Any]] {
        AnkiField.allCases.enumerated().map { index, field in
            [
                "id": FIRST_FIELD_ID + Int64(index), "name": field.rawValue, "ord": index,
                "sticky": false, "rtl": false, "font": "Arial", "size": 20,
            ]
        }
    }

    private static var templates: [[String: Any]] {
        CardTemplates.ALL.enumerated().map { index, template in
            [
                "id": FIRST_TEMPLATE_ID + Int64(index), "name": template.name, "ord": index,
                "qfmt": template.front, "afmt": template.back, "bqfmt": "", "bafmt": "", "did": NSNull(),
            ]
        }
    }
}

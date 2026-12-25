struct AnkiDeck {
    let id: Int64
    let name: String

    var json: [String: Any] {
        [
            "id": id, "name": name, "mod": NoteType.MODIFIED_AT, "usn": -1, "desc": "", "dyn": 0, "conf": Self.DEFAULT_PRESET_ID,
            "collapsed": false, "browserCollapsed": false, "extendNew": 0, "extendRev": 0,
            "newToday": [0, 0], "revToday": [0, 0], "lrnToday": [0, 0], "timeToday": [0, 0],
        ]
    }

    static var defaultPreset: [String: Any] {
        [
            "id": DEFAULT_PRESET_ID, "name": DEFAULT.name, "mod": 0, "usn": 0,
            "maxTaken": 60, "autoplay": true, "timer": 0, "replayq": true, "dyn": false,
            "new": ["bury": false, "delays": [1.0, 10.0], "initialFactor": 2500, "ints": [1, 4, 0], "order": 1, "perDay": 20],
            "rev": ["bury": false, "ease4": 1.3, "ivlFct": 1.0, "maxIvl": 36500, "perDay": 200, "hardFactor": 1.2],
            "lapse": ["delays": [10.0], "leechAction": 1, "leechFails": 8, "minInt": 1, "mult": 0.0],
        ]
    }
}

extension AnkiDeck {
    init(languageName: String) {
        id = Self.FIRST_ID + Int64(languageName.stableNumber % Self.ID_RANGE)
        name = "\(Self.PARENT)::\(languageName)"
    }
}

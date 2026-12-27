extension ContextHint {
    static let ALL = KANJI_WITH_SEVERAL_READINGS + VERB_FORMS_WITH_THEIR_OWN_ENTRY + KANA_VERBS_AND_ADJECTIVES + KANA_NOUNS

    static let FOR_FURIGANA =
        COUNTERS.map { ContextHint(headword: $0.key, reading: $0.value, before: "[0-9０-９何]\\s*$") } + [
            ContextHint(headword: "何", reading: "なん", after: "^\\s*(の|で|だ|と|なら|なの|な[んー]|\(PARTS.UNITS))"),
            ContextHint(headword: "何分", reading: "なんぷん"),
            ContextHint(headword: "何時まで", reading: "なんじまで"),
            ContextHint(headword: "何時ごろ", reading: "なんじごろ"),
            ContextHint(headword: "何時頃", reading: "なんじごろ"),
            ContextHint(headword: "1日", reading: "ついたち", before: "月\\s*$"),
            ContextHint(headword: "１日", reading: "ついたち", before: "月\\s*$"),
            ContextHint(headword: "1日", reading: "いちにち"),
            ContextHint(headword: "１日", reading: "いちにち"),
            ContextHint(headword: "後", reading: "あと", before: "[のただ]\\s*$"),
            ContextHint(headword: "初め", reading: "はじめ"),
            ContextHint(headword: "背", reading: "せ"),
            ContextHint(headword: "彼の方", reading: "かれのほう"),
            ContextHint(headword: "木の下", reading: "きのした"),
            ContextHint(headword: "パレスチナ人", reading: "ぱれすちなじん"),
            ContextHint(headword: "トーゴ人", reading: "とーごじん"),
        ]

    private static let COUNTERS = [
        "人": "にん", "人目": "にんめ", "名": "めい", "頭": "とう", "着": "ちゃく", "巻": "かん", "話": "わ", "畳": "じょう",
    ]

    private static let KANJI_WITH_SEVERAL_READINGS = [
        ContextHint(headword: "降る", reading: "ふる", before: "(\(PARTS.PRECIPITATION))[がはも][^を、。]*$"),
        ContextHint(headword: "十分", reading: "じゅっぷん", before: "([\(PARTS.DIGITS)]時|あと|歩いて)\\s*$"),
        ContextHint(headword: "十分", reading: "じゅっぷん", before: "(から|まで)[^、。は]*(\(PARTS.VEHICLES))で\\s*$"),
        ContextHint(
            headword: "十分", reading: "じゅっぷん",
            after: "^(ほど|ぐらい|くらい|間(?!に合)|前(?!もって)|後(?!悔)|おき|以内|かか|遅れ)"),
        ContextHint(
            headword: "十分", reading: "じゅっぷん",
            before: "(^|を|から|(?<!これ|今)まで|(停|駅|前|ここ)で)\\s*$",
            after: "^(待(?!った)|歩(?!け|いた))"),
        ContextHint(headword: "一日", reading: "ついたち", before: "[\(PARTS.DIGITS)]月\\s*$"),
        ContextHint(headword: "行う", reading: "おこなう", before: "(?<!\(PARTS.WALKED_ALONG))を\\s*$"),
        ContextHint(
            headword: "通う", reading: "かよう",
            before: "^(?!.*[道路線]は).*(\(PARTS.ATTENDED_PLACES))[にへ]は?(?!.*(とき|道))[^をがは、。行帰入着]*$"),
        ContextHint(headword: "通う", reading: "かよう", before: "^[^をがは]*(毎日|毎朝|まいにち)[^をがは、。]*で\\s*$"),
        ContextHint(headword: "開く", reading: "ひらく", before: "を\\s*$", form: "^開[^け]"),
        ContextHint(headword: "開く", reading: "ひらく", form: "^開かれ"),
        ContextHint(
            headword: "止める", reading: "やめる",
            before: "((\(PARTS.TOBACCO_AND_ALCOHOL))[をはも]|(\(PARTS.OCCUPATIONS))を)\\s*$",
            form: "^止め(?!られ(て|た|る|まし|$))"),
        ContextHint(headword: "空く", reading: "すく", form: PARTS.FORMS_OF_EMPTY, after: "."),
        ContextHint(headword: "空く", reading: "すく", before: ".", form: PARTS.FORMS_OF_EMPTY),
        ContextHint(
            headword: "空く", reading: "あく",
            before: "(\(PARTS.CAN_BE_TAKEN)|(時間|場所|手)(?=が))([がはも、][^がは、。]*)?$",
            form: PARTS.FORMS_OF_EMPTY),
        ContextHint(
            headword: "空く", reading: "あく",
            form: PARTS.FORMS_OF_EMPTY,
            after: "^(いる|た)?\\s*(\(PARTS.CAN_BE_TAKEN)|時間|場所|びん|瓶|缶|箱|皿)"),
        ContextHint(
            headword: "空く", reading: "あく",
            before: "^[^がは]*(\(PARTS.ASKED_WHETHER_FREE))(なら|[はも、])?\\s*$",
            form: PARTS.FORMS_OF_EMPTY,
            after: "(か。?|[？?])(」|$)"),
        ContextHint(
            headword: "空く", reading: "あく",
            before: "^[^がは]*(\(PARTS.ASKED_WHETHER_FREE))なら\\s*$",
            form: PARTS.FORMS_OF_EMPTY),
        ContextHint(
            headword: "側", reading: "そば",
            before: "(\(PARTS.LANDMARKS))の\\s*$",
            after: "^\\s*[にでをの](?!.*(\(PARTS.ABSTRACT_TOPICS)))"),
        ContextHint(
            headword: "側", reading: "そば",
            before: "(\(PARTS.INSTITUTIONS))の\\s*$",
            after: "^\\s*([のを]|[にで]\\s*(あ[るりっ]|でき|出来|住|待|止|会[いうっえ]|座))(?!.*(\(PARTS.ABSTRACT_TOPICS)))"),
        ContextHint(
            headword: "側", reading: "そば",
            before: "(?<!\(PARTS.SIDES))の\\s*$",
            after: "^\\s*(に\\s*(い[るたてまな]|座|寝|住)|を\\s*離)"),
        ContextHint(headword: "街", reading: "がい", before: "(\(PARTS.DISTRICTS))$"),
        ContextHint(headword: "歳", reading: "さい", before: "[\(PARTS.DIGITS)百何幾]\\s*$"),
        ContextHint(headword: "脚", reading: "きゃく", before: "[\(PARTS.DIGITS)百何幾]\\s*$"),
    ]

    private static let VERB_FORMS_WITH_THEIR_OWN_ENTRY = [
        ContextHint(
            headword: "喜ぶ", reading: "よろこぶ",
            form: "んで$",
            after: "^\\s*(い([るま]|た(?![だし]))|くれ|くださ|下さ|もら)"),
        ContextHint(
            headword: "決まって", reading: "きまって",
            before: "(は|なると)\\s*$",
            form: "^決",
            after: "^(?!い|お|しま|から|も|[、。])"),
        ContextHint(headword: "努めて", reading: "つとめて", before: "(^|は|、)\\s*$", form: "^努"),
        ContextHint(headword: "ほっといて", reading: "", after: "^\\s*(ください|くれ)"),
    ]

    private static let KANA_VERBS_AND_ADJECTIVES = [
        ContextHint(
            headword: "着る", reading: "きる",
            before: "(?<!\(PARTS.PLACES_PASSED_THROUGH))を\\s*$",
            form: "^き(?![らりるれろっ])"),
        ContextHint(headword: "着る", reading: "きる", before: "(\(PARTS.CLOTHES))を\\s*$"),
        ContextHint(headword: "切る", reading: "きる", before: "を\\s*$", form: "^きって$"),
        ContextHint(
            headword: "取る", reading: "とる",
            before: "^(?!.*(\(PARTS.CAMERAS))で).*(?<!\(PARTS.PHOTOGRAPHED))を\\s*$",
            after: "^(?!.*(しゃしん|写真|アルバム))"),
        ContextHint(
            headword: "暑い", reading: "あつい",
            before: PARTS.TODAY_OR_HERE,
            form: "い$",
            after: "^(です|でしょ|ね|から|ので|けど|が|\\s*([。、！？!?]|$))"),
        ContextHint(headword: "暑い", reading: "あつい", before: PARTS.TODAY_OR_HERE, form: "(くて|かった|くない)$"),
        ContextHint(
            headword: "暑い", reading: "あつい",
            form: "い$",
            after: "^\\s*(ひ(?=[がはにもをのだ]|で[すし])|一?日(?!本)|なつ|夏)"),
        ContextHint(headword: "つく", reading: "", before: "(\(PARTS.TURNED_ON))[がはも]\\s*$", form: "^つ[^け]"),
    ]

    private static let KANA_NOUNS = [
        ContextHint(
            headword: "花", reading: "はな",
            after: "^\\s*[がは]\\s*((\\S+\\s+)?(さ[いきく]|咲)|きれい(?!な)|だいす|すき(?!とお)|好|大好|たくさん\\s*あ|おお[いく]|多|かれ|枯|ちり|ちる)"),
        ContextHint(
            headword: "花", reading: "はな",
            after: "^\\s*を\\s*([^\\s、。]*[^てで\\s、。]\\s+)?(か[いうっざ]|買|飾|あげ|もら|くれ|もって|おく[っらりる]|くだ|う[えわ]|植|そだ|育|み[にまる]|見|つ[みむん])"),
        ContextHint(
            headword: "花", reading: "はな",
            after: "^\\s*(に\\s*(みず|水)を|の\\s*(なまえ|名前|しゃしん|写真|みせ|店|たね|種|え[をが]))"),
        ContextHint(headword: "花", reading: "はな", after: "^や(さん|で)"),
        ContextHint(
            headword: "花", reading: "はな",
            before: "(?<![ぁ-ん])(\(PARTS.DESCRIBING_FLOWERS)|(\(PARTS.GARDENS)|みせ|店|き|木|さくら|桜|ばら|バラ|はる|春)の)\\s*$",
            after: "^(?!\\s*を\\s*し)"),
        ContextHint(
            headword: "花", reading: "はな",
            before: "(\(PARTS.GARDENS)|\(PARTS.PLACES_FOR_FLOWERS))[^、。がはを]*には?\\s*$",
            after: "^\\s*が\\s*(あ[りるっ]|たくさん|いっぱい|かざ|飾)"),
        ContextHint(
            headword: "紙", reading: "かみ",
            after: "^\\s*(に\\s*([^、。]*を\\s*)?(か(いて|いた|き|く|こう)|書)|で\\s*[^、。]*(つく|作|つつ|包)|と\\s*(えんぴつ|鉛筆|ペン))"),
        ContextHint(
            headword: "紙", reading: "かみ",
            after: "^\\s*を\\s*(か([いう]|って|った)|買|お(って|り)|折|くだ|やぶ|破|(\(PARTS.NUMBERS))\\s*(まい|枚))"),
        ContextHint(
            headword: "箸", reading: "はし",
            after: "^\\s*(で\\s*([^、。\\s]*[をに]\\s*){0,2}(た|食)べ|[をが]\\s*([^、。\\s]*に\\s*)?(つか(?!れ)|使)|を\\s*(くだ|もって|持))"),
        ContextHint(headword: "箸", reading: "はし", after: "^\\s*と\\s*(\(PARTS.TABLEWARE))"),
        ContextHint(headword: "箸", reading: "はし", before: "(\(PARTS.TABLEWARE))[とや]\\s*$"),
        ContextHint(
            headword: "飴", reading: "あめ",
            after: "^\\s*を\\s*(\\S+[つこ個]\\s*)?(たべ|食|なめ|舐|か(いに|いま|う|って|った)|買|くだ|あげ|もら)"),
        ContextHint(
            headword: "虹", reading: "にじ",
            after: "^\\s*(が\\s*(で[てまたる]|出|み[えた]|見え|かか|きれい|きえ|消え|あ[りるっ])|を\\s*(み[たてまる]|見|か[いきく]|描))"),
        ContextHint(headword: "虹", reading: "にじ", before: "(きれいな|うつくしい|おおき[いな]|大き[いな])\\s*$"),
        ContextHint(
            headword: "くじ", reading: "",
            after: "^\\s*([がに]\\s*(あた(?!りが)[りるっれ]|当た)|を\\s*(ひ[いかきくけ]|引|か(いま|う|って|った)|買)|で\\s*(き|決)[めま])"),
    ]

    private enum PARTS {
        static let DIGITS = "0-9０-９一二三四五六七八九十"
        static let UNITS =
            "週間|年間|日間|[ヶか]月|世紀|号室|番目|回目|円|足|頭|巻|名|畳|軒|羽|着(?![てたる])|話(?![すし])|キロ|メートル|センチ|ミリ|グラム|リットル|ドル|ユーロ|パーセント|ページ"
        static let NUMBERS = "[\(DIGITS)何]|いち|に|さん|よん|ご|なん"
        static let PRECIPITATION = "雨|雪|霰|雹|霙|あめ|ゆき|あられ|みぞれ"
        static let VEHICLES = "車|バス|タクシー|地下鉄"
        static let WALKED_ALONG = "(?<!報)道|路|先|空|山|坂|側|中|上|横|前|橋|川|海|岸|街|町|廊下|通り|階段|公園"
        static let TOBACCO_AND_ALCOHOL = "タバコ|たばこ|煙草|酒"
        static let OCCUPATIONS = "仕事|会社|学校|バイト"
        static let SIDES = "右|左|向こう|反対|相手|敵|味方|者|通路|[東西南北上下内外]"
        static let ABSTRACT_TOPICS = "責任|問題|意見|説明|立場"
        static let DISTRICTS = "商店|住宅|地下|中華|繁華|温泉|学生|オフィス"
        static let PLACES_PASSED_THROUGH = "みち|うみ|とおり|ところ|なか"
        static let CLOTHES = "ふく|服|きもの|着物|ゆかた|浴衣|シャツ|セーター|コート|スーツ|ドレス|うわぎ|上着"
        static let CAMERAS = "カメラ|スマホ|ケータイ|けいたい|携帯|ドローン"
        static let PHOTOGRAPHED = "しゃしん|写真|ビデオ|えいが|映画|どうが|動画|けしき|ふじさん|こども|あかちゃん|ともだち|かぞく|ねこ|いぬ|パンダ|さくら|はなび|レントゲン|プリクラ"
        static let TURNED_ON = "でんき|電気|あかり|明かり|ひ|火|テレビ|エアコン|ストーブ|ランプ"
        static let DESCRIBING_FLOWERS = "さく|咲く|この|あの|その|どんな|いろいろな|きれいな|うつくしい|すきな|かびんに"
        static let PLACES_FOR_FLOWERS = "つくえ|机|テーブル|いえ|家|へや|部屋|まど|窓|みち|道"
        static let ATTENDED_PLACES = "校|大学|学院|塾|会社|教室|病院|医院|医者|園|館|ジム|プール|スクール|センター|クラブ|教会|道場|工場|仕事|家|がっこう|だいがく|かいしゃ|びょういん"
        static let FORMS_OF_EMPTY = "^空(?!け|き$)"
        static let CAN_BE_TAKEN = "席|シート|テーブル|部屋|会議室|教室|トイレ|ベッド|ロッカー|駐車場|予定|枠|隣|となり|穴"
        static let ASKED_WHETHER_FREE = "曜日|今日|明日|あした|今晩|今夜|夜|午後|週末|今週|来週|いつ|何時|ここ|そこ"
        static let TODAY_OR_HERE = "(きょう|今日|きのう|昨日|まいにち|毎日|なつ|夏|月|へや|部屋|そと|外|ここ)([がはも]([^がはも、。]|とても|いつも|もっと|もう)*|\\s*)$"
        static let LANDMARKS = "駅|えき|(?<!\\p{Han})家|いえ|うち|園|館|ホテル|デパート|スーパー|ビル|神社|寺|川|海|池|湖|山|木|門|橋|入口|机|テーブル|ベッド|ドア|電話|テレビ"
        static let INSTITUTIONS = "校|大学|会社|病院|銀行|局|店|屋"
        static let GARDENS = "にわ|庭|こうえん|公園|やま|山"
        static let TABLEWARE = "スプーン|フォーク|ナイフ|お?ちゃわん|お?さら|コップ"
    }
}

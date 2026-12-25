import Language
import Testing

struct SentenceTests {
    private func expectSentence(
        in text: String, around word: String, is expected: String, at location: SourceLocation = #_sourceLocation
    ) throws {
        let range = try #require(text.range(of: word), sourceLocation: location)
        #expect(WordFinder.sentence(in: text, around: range).text == expected, sourceLocation: location)
    }

    @Test(arguments: [
        ("Mam np. psa. Lubię go! A ty?", "psa", "Mam np. psa."),
        ("Mr. Smith paid 3.5 dollars. He left.", "paid", "Mr. Smith paid 3.5 dollars."),
        ("J. R. R. Tolkien wrote it. OK.", "wrote", "J. R. R. Tolkien wrote it."),
        ("Er kam am 3. Oktober an. Dann ging er.", "Oktober", "Er kam am 3. Oktober an."),
        ("\"Are you OK?\" he asked. She smiled.", "OK", "\"Are you OK?\" he asked."),
        ("彼は「明日行く。」と言った。そして帰った。", "明日", "彼は「明日行く。」と言った。"),
        ("「そうだ。明日は雨だ。」と言った。", "雨", "明日は雨だ。"),
        ("東京に行きました？はい、行きました。", "はい", "はい、行きました。"),
        ("今日は（とても！）暑い。明日も。", "暑い", "今日は（とても！）暑い。"),
        ("W 1990 r. Polska była inna. Tak.", "inna", "W 1990 r. Polska była inna."),
        ("Zarabia 5 tys. PLN. To dużo.", "Zarabia", "Zarabia 5 tys. PLN."),
        ("Urodził się w 1990 r. Potem wyjechał.", "wyjechał", "Potem wyjechał."),
        ("No. I won’t go.", "go", "I won’t go."), ("bez kropki", "kropki", "bez kropki"),
        ("3） 夏休みは7月（から）8月（まで海で泳ぎます。4）毎朝（x） 犬（と）散歩します。", "泳ぎ", "3） 夏休みは7月（から）8月（まで海で泳ぎます。"),
        ("彼（1990）は来た。次だ。", "来た", "彼（1990）は来た。"),
        ("「もう遅い。帰ろう」老人は立ち上がった。", "老人", "老人は立ち上がった。"),
        ("「もう遅い。帰ろう」と老人は言った。", "老人", "「もう遅い。帰ろう」と老人は言った。"),
        ("「もう遅いからそろそろ家に帰ろうか」\n老人は立ち上がった。", "老人", "老人は立ち上がった。"),
        ("先生は「もう遅いからそろそろ帰ろう」\nと言って立ち上がった。", "立ち", "先生は「もう遅いからそろそろ帰ろう」と言って立ち上がった。"),
    ])
    func exactlyOneSentenceIsFound(text: String, word: String, expected: String) throws {
        try expectSentence(in: text, around: word, is: expected)
    }

    @Test(.timeLimit(.minutes(1)))
    func longRunOfAbbreviationsIsHandledQuickly() {
        let text = String(repeating: "J. ", count: 30_000) + "Kowalski wyszedł."
        #expect(WordFinder.sentence(in: text, around: text.range(of: "wyszedł")!).text.hasSuffix("J. Kowalski wyszedł."))
    }

    @Test(arguments: [
        ("Rozdział pierwszy\nDawno temu żył król.", "król", "Dawno temu żył król."),
        (
            "This is a long line of a paragraph that\nwas broken by the PDF. Next.", "broken",
            "This is a long line of a paragraph that was broken by the PDF."
        ),
        ("これはとても長い段落の途中で改行された文\nなので、つながっています。", "改行", "これはとても長い段落の途中で改行された文なので、つながっています。"),
    ])
    func titleStaysSeparateAndBrokenParagraphIsJoined(text: String, word: String, expected: String) throws {
        try expectSentence(in: text, around: word, is: expected)
    }

    @Test(arguments: [
        ("私は昨日、友達と一緒に新しい\nレストランへ行きました。", "レストラン", "私は昨日、友達と一緒に新しいレストランへ行きました。"),
        ("古い図\n書館が\n駅前に\nある。", "駅前", "古い図書館が駅前にある。"),
        ("弟は大学で建築を勉強\nしています。", "建築", "弟は大学で建築を勉強しています。"),
        ("去年の夏、北海道へ\n行きました。", "去年", "去年の夏、北海道へ行きました。"),
        (
            "Er arbeitet in\nBerlin, aber er\nwohnt in Potsdam.", "arbeitet",
            "Er arbeitet in Berlin, aber er wohnt in Potsdam."
        ),
        (
            "open every\nday. We went on\nMonday with our\nneighbour\nAnna.", "Monday",
            "We went on Monday with our neighbour Anna."
        ),
        ("Lubię owoce, np.\njabłka i gruszki.", "gruszki", "Lubię owoce, np. jabłka i gruszki."),
        (
            "Last year, in July, we\nvisited my cousins in\nParis, Rome and Madrid.", "visited",
            "Last year, in July, we visited my cousins in Paris, Rome and Madrid."
        ),
        (
            "Rynek powstał dawno temu. W 1655\nr. zniszczyli go Szwedzi, ale\nszybko go odbudowano.", "Szwedzi",
            "W 1655 r. zniszczyli go Szwedzi, ale szybko go odbudowano."
        ),
        (
            "He bought a camera from Mr.\nBrown and took it on a trip\nto Iceland, but it broke.", "camera",
            "He bought a camera from Mr. Brown and took it on a trip to Iceland, but it broke."
        ),
        (
            "The train leaves at 5 p.m.\non Friday. Mr. Brown and Mrs.\nGreen will meet you.", "train",
            "The train leaves at 5 p.m. on Friday."
        ),
        (
            "I have never been good at\ncooking, so I usually eat out.", "never",
            "I have never been good at cooking, so I usually eat out."
        ),
        (
            "The bridge was\nclosed for repairs\nafter the storm.\nDrivers had to go up\nto the old road in\nthe hills, which\ntook a lot of time.",
            "bridge",
            "The bridge was closed for repairs after the storm."
        ),
        (
            "It was cheap. We paid\n£12 for two tickets and\na cup of tea.", "tickets",
            "We paid £12 for two tickets and a cup of tea."
        ),
        ("私の祖父は漁師でし\nた。朝早く船を出\nし、昼前には港に\n戻った。", "祖父", "私の祖父は漁師でした。"),
        (
            "1. Where did the family\nspend their holidays\nlast year?", "holidays",
            "1. Where did the family spend their holidays last year?"
        ),
    ])
    func sentenceBrokenInNarrowColumnIsWhole(text: String, word: String, expected: String) throws {
        try expectSentence(in: text, around: word, is: expected)
    }

    @Test(arguments: [
        (
            "More than two hundred schools stayed closed on\nTuesday after heavy snow blocked the roads. Teachers sent homework by e-mail.",
            "snow",
            "More than two hundred schools stayed closed on Tuesday after heavy snow blocked the roads."
        ),
        ("とても有名です。週末は友達と一緒に\n港まで散歩して、新鮮な魚を食べるのが楽しみです。", "散歩", "週末は友達と一緒に港まで散歩して、新鮮な魚を食べるのが楽しみです。"),
    ])
    func sentenceBesidePictureIsWhole(text: String, word: String, expected: String) throws {
        try expectSentence(in: text, around: word, is: expected)
    }

    @Test(arguments: [
        (
            "なつやすみに ほっかいどうの おばあさんの うちへ\nあそびに いきました。 まいにち かわで\nおよいだり、やまで むしを とったりして、とても\nたのしかったです。", "むしを",
            "まいにち かわで およいだり、やまで むしを とったりして、とても たのしかったです。"
        ),
        ("わたしの まちは\nうみの ちかくに\nあります。", "うみ", "わたしの まちは うみの ちかくに あります。"),
        (
            "わたしの かぞくは\nちちと ははと\nいもうとの 四にんです。\nちちは ぎんこうで\nはたらいていて、まいにち\nおそく うちへ\nかえります。", "ははと",
            "わたしの かぞくは ちちと ははと いもうとの 四にんです。"
        ),
        ("わたしは、 まいあさ、\nこうえんを はしります。", "こうえん", "わたしは、 まいあさ、 こうえんを はしります。"),
        ("ふゆは とても しずか\nですが、 さかなが おい\nしいです。 あなたの\nまちは どんな ところ\nですか。", "さかな", "ふゆは とても しずかですが、 さかなが おいしいです。"),
    ])
    func spaceBetweenJapaneseWordsReturnsAtLineBreak(text: String, word: String, expected: String) throws {
        try expectSentence(in: text, around: word, is: expected)
    }

    @Test(arguments: [
        ("日本の食べ物について\n日本には、いろいろな\n食べ物があります。", "いろいろ", "日本には、いろいろな食べ物があります。"),
        ("旅のはじめに\n私は駅前の店\nで地図を買った。", "地図", "私は駅前の店で地図を買った。"),
        ("The First Winter\nSnow fell on the\nhills for a week.", "hills", "Snow fell on the hills for a week."),
        (
            "The history of\nthe town and its\npeople\nThe town stands\non a high hill, and\nthe river is far.", "stands",
            "The town stands on a high hill, and the river is far."
        ),
        (
            "take care of\nlook after\nShe looks after her\nold parents, but\nshe has no time.", "parents",
            "She looks after her old parents, but she has no time."
        ),
        ("学生：先生、質問が\nあります。\n先生：どうぞ。", "質問", "学生：先生、質問があります。"),
        (
            "How to learn Japanese in one year\nMany people think that learning a language takes a whole life, but it is not true.",
            "whole",
            "Many people think that learning a language takes a whole life, but it is not true."
        ),
    ])
    func textAboveParagraphIsNotPartOfItsSentence(text: String, word: String, expected: String) throws {
        try expectSentence(in: text, around: word, is: expected)
    }

    @Test(arguments: [
        ("take care of\nlook after\nShe is tired.", "look after"), ("りんご\nみかん\nぶどうを食べる。", "みかん"),
        ("Jan Kowalski\nul. Długa 5\n00-001 Warszawa", "Jan Kowalski"),
        ("Mąka pszenna\nok. 500 g", "Mąka pszenna"), ("Tom: What are you looking at\nAnna: Nothing.", "Anna: Nothing."),
        ("どこに行くの\n駅に行くよ。", "どこに行くの"),
        ("Storage\nkeep in a cool and dry place.", "Storage"), ("In the morning\non the table\nat night", "on the table"),
        ("私は行かない\n公園は静かだ。", "私は行かない"),
        ("まだ寝てるの\n早く寝なさい。", "まだ寝てるの"),
        ("in the morning\nbe interested in\nat night\ntake care of\nHe gave up.", "take care of"),
        (
            "it was so good\ni lost my keys again\non the bus with tom\nok see you at school\nno i fell asleep\ncan i bring my sister\nthanks.",
            "can i bring my sister"
        ),
        ("Food and drink\nsix large eggs\na cup of tea\nin the morning\nolive oil\nListen and repeat.", "a cup of tea"),
        ("Do zrobienia\nświeży chleb\nłyżka cukru\nmleko i masło\nResztę kupię jutro.", "łyżka cukru"),
        ("Hey are you coming\nyes in five minutes\nok i will wait outside\nGreat. See you soon", "yes in five minutes"),
        ("mąka, jajka, mleko\nWymieszaj wszystko w misce.", "mąka, jajka, mleko"),
        ("can you buy some bread?\nthe shop closes at eight\ngreat, thanks a lot!", "the shop closes at eight"),
        (
            "write back to tom\nwash the car, inside too\nwater the plants\ncharge the camera\nprint the tickets.",
            "water the plants"
        ),
        (
            "Thanks. That's very kind\nIn front of the cinema\nGreat idea! Which film?\nSorry! I'm running late",
            "In front of the cinema"
        ),
        ("うん。行くよ\n何時に来る\n三時です。", "何時に来る"),
        ("So do I\nNeither do I\nMe too.", "Neither do I"), ("Vitamin A\nVitamin C\nEat more fruit.", "Vitamin C"),
        ("nobody knows her\nshe told me yesterday\ni am so happy.", "she told me yesterday"),
        ("りんごを食べる。\nnad\n毎朝、本を読みます。\n友達と\n早く寝なさい。", "nad"), ("oraz\n毎朝、本を読みます。", "oraz"),
        ("図書館（としょかん）biblioteka\n映画館（えいがかん）kino", "図書館（としょかん）biblioteka"),
    ])
    func itemsOfListAddressAndChatStayApart(text: String, line: String) throws {
        try expectSentence(in: text, around: line, is: line)
    }

    @Test(arguments: [
        (
            "to take care of somebody - opiekować się kimś\nto look forward to something - nie móc się doczekać",
            "to take care of somebody - opiekować się kimś"
        ),
        (
            "to give up - poddać się\nto put off - odkładać na później\nto look up - sprawdzać w słowniku\nUse the verbs in your own sentences.",
            "to look up - sprawdzać w słowniku"
        ),
        ("to become big and strong → urosnąć\nto become thin and weak → schudnąć", "to become big and strong → urosnąć"),
        ("勉強する　べんきょうする　uczyć się\n洗濯する　せんたくする　robić pranie", "勉強する　べんきょうする　uczyć się"),
        (
            "to be fond of something\tprzepadać za czymś\nto get rid of something\tpozbyć się czegoś",
            "to be fond of something\tprzepadać za czymś"
        ),
        (
            "to be fond of something      przepadać za czymś\nto get rid of something      pozbyć się czegoś",
            "to be fond of something      przepadać za czymś"
        ),
        (
            "1. The boy who lived next door to us\n2. The dog that barked all night long",
            "1. The boy who lived next door to us"
        ),
        (
            "1) the boy who lived next door to us\n2) the dog that barked all night long",
            "1) the boy who lived next door to us"
        ),
        ("a) the longest river in South America\nb) the highest mountain in Africa", "a) the longest river in South America"),
        (
            "Things to do before the holiday\nBook a table at the Italian restaurant\nCall the dentist about the appointment",
            "Book a table at the Italian restaurant"
        ),
    ])
    func longTableRowsAndListItemsStayApart(text: String, line: String) throws {
        try expectSentence(in: text, around: line, is: line)
    }

    @Test(arguments: [
        (
            "Mój dziadek - z zawodu stolarz i bardzo\nuparty człowiek - zrobił ten stół\njeszcze przed wojną.", "stolarz",
            "Mój dziadek - z zawodu stolarz i bardzo uparty człowiek - zrobił ten stół jeszcze przed wojną."
        ),
        (
            "•\tKeep the bottle in the fridge after you\nopen it for the first time.", "bottle",
            "•\tKeep the bottle in the fridge after you open it for the first time."
        ),
        (
            "My brother is 15 and my sister will soon be\n12. She wants a bicycle.", "sister",
            "My brother is 15 and my sister will soon be 12."
        ),
    ])
    func dashBulletAndNumberDoNotCutSentence(text: String, word: String, expected: String) throws {
        try expectSentence(in: text, around: word, is: expected)
    }

    @Test(arguments: ["olive oil\n", "the old man went to the market, and\n", "昨日は友達と\n"])
    func sentenceInLongTextIsFoundQuickly(line: String) {
        let text = String(repeating: line, count: 1000)
        let middle = text.index(text.startIndex, offsetBy: line.count * 500)
        let time = ContinuousClock().measure { _ = WordFinder.sentence(in: text, around: middle..<text.index(after: middle)) }
        #expect(time < .seconds(3))
    }

    @Test(arguments: [
        (
            "Szedł aż do rana, potem spał długo i mocno, wstał, zjadł, wyszedł i już nigdy nie wrócił do domu, a szkoda.",
            "zjadł", 80, "…potem spał długo i mocno, wstał, zjadł, wyszedł i już nigdy nie wrócił do…"
        ),
        (
            "Szedł aż do rana, potem spał długo i mocno, wstał, zjadł, wyszedł i już nigdy nie wrócił do domu, a szkoda.",
            "zjadł", 60, "…długo i mocno, wstał, zjadł, wyszedł i już nigdy nie…"
        ),
        ("one two three four five six seven eight nine ten", "five", 25, "…four five six…"),
        ("図書館図書館図書館図書館時計図書館図書館図書館図書館", "時計", 16, "…図書館時計図書館…"),
        ("札幌の小さな食堂で会ったおばあさんが若いころに東京で働いてい\nた話をしてくれて私たちは夜遅くまで聞いていた", "若い", 30, "…食堂で会ったおばあさんが若いころに東京で働いていた…"),
        ("one two three four five six seven eight nine ten", "ten", 25, "…seven eight nine ten"),
        ("Zapłacił 1,500 zł i 3.5 euro za bardzo stary zegar", "euro", 24, "…i 3.5 euro za…"),
        ("– Nie wiem, kto to był, ale na pewno wróci", "wiem", 26, "– Nie wiem, kto to był…"),
    ])
    func veryLongSentenceIsShortenedAroundWord(text: String, word: String, length: Int, expected: String) throws {
        let part = HEADWORDS.finder.sentencePart(
            in: text, around: try #require(text.range(of: word)), joinsLines: true, length: length)
        #expect(part.text == expected)
        #expect(part.text.count <= length)
    }
}

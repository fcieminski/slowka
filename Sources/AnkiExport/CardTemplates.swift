enum CardTemplates {
    static let ALL = [
        (name: "Słowo → znaczenie", front: WORD_FRONT, back: WORD_BACK),
        (name: "Znaczenie → słowo", front: MEANING_FRONT, back: MEANING_BACK),
    ]

    private static let WORD_FRONT = """
        <div class="note question" lang="{{Język}}">
        <div class="word">{{Słowo}}</div>
        {{#Zdanie}}<div class="sentence">{{Zdanie}}</div>{{/Zdanie}}
        </div>
        """

    private static let WORD_BACK = """
        <div class="note" lang="{{Język}}">
        \(WORD_WITH_READING)
        {{#Zdanie}}<div class="sentence">{{Zdanie}}</div>{{/Zdanie}}
        <hr id="answer">
        \(MEANING)
        {{Wymowa}}
        </div>
        """

    private static let MEANING_FRONT = """
        {{#Karta odwrotna}}
        <div class="note" lang="{{Język}}">
        \(MEANING)
        {{#Zdanie z luką}}<div class="sentence">{{Zdanie z luką}}</div>{{/Zdanie z luką}}
        </div>
        {{/Karta odwrotna}}
        """

    private static let MEANING_BACK = """
        <div class="note" lang="{{Język}}">
        \(MEANING)
        {{#Zdanie}}<div class="sentence">{{Zdanie}}</div>{{/Zdanie}}
        <hr id="answer">
        \(WORD_WITH_READING)
        {{Wymowa}}
        </div>
        """

    private static let WORD_WITH_READING = """
        <div class="word">{{#Furigana}}{{furigana:Furigana}}{{/Furigana}}{{^Furigana}}{{Słowo}}{{/Furigana}}</div>
        """

    private static let MEANING = """
        <div class="meaning" lang="pl">{{Znaczenie}}{{#Uwaga}}<div class="remark">{{Uwaga}}</div>{{/Uwaga}}</div>
        """

    static let CSS = """
        .card {
          --background: #fbfaf8;
          --text: #1f2328;
          --sentence: #4a5058;
          --small: #686f78;
          --line: #e1ded8;
          --accent: #b3432b;
          margin: 0;
          padding: 24px 20px;
          background-color: var(--background);
          color: var(--text);
          font-family: -apple-system, "Segoe UI", Roboto, "Noto Sans", sans-serif;
          font-size: 20px;
          line-height: 1.5;
          text-align: center;
        }
        .nightMode.card, .nightMode .card {
          --background: #1d1f22;
          --text: #eceae6;
          --sentence: #bfc2c6;
          --small: #8f959c;
          --line: #3a3d42;
          --accent: #f0957d;
        }
        .note { max-width: 640px; margin: 0 auto; }
        .note:lang(ja) {
          font-family: "Hiragino Sans", "Hiragino Kaku Gothic ProN", "Noto Sans JP", "Noto Sans CJK JP", "Yu Gothic", Meiryo, sans-serif;
        }
        .meaning:lang(pl) { font-family: -apple-system, "Segoe UI", Roboto, "Noto Sans", sans-serif; }
        .word {
          margin: 12px 0;
          font-size: clamp(36px, 12vw, 50px);
          font-weight: 500;
          line-height: 1.25;
          overflow-wrap: anywhere;
          hyphens: auto;
          text-wrap: balance;
        }
        .word:lang(ja) { margin: 0; line-height: 1.9; }
        .word rt { font-size: 0.36em; font-weight: 400; color: var(--small); }
        .sentence {
          font-size: 22px;
          line-height: 1.7;
          color: var(--sentence);
          overflow-wrap: anywhere;
          word-break: auto-phrase;
          text-wrap: balance;
        }
        .sentence:lang(ja) { line-height: 2.1; }
        .sentence rt { font-size: 0.5em; color: var(--small); }
        .question .sentence b rt, .question .sentence .\(MarkedSentence.ANSWER) rt { display: none; }
        .sentence b { color: var(--accent); font-weight: 600; }
        hr { width: 64px; margin: 22px auto; border: 0; border-top: 1px solid var(--line); }
        .meaning { font-size: 26px; line-height: 1.35; text-wrap: balance; }
        .meaning div + div { margin-top: 6px; }
        .meaning + .sentence { margin-top: 18px; }
        .meaning .remark {
          width: fit-content;
          margin: 12px auto 0;
          padding: 1px 10px;
          border: 1px solid var(--line);
          border-radius: 4px;
          font-size: 14px;
          color: var(--small);
        }
        .replay-button { display: inline-block; margin-top: 18px; }
        .replay-button svg { width: 38px; height: 38px; }
        .replay-button svg circle { fill: none; stroke: var(--line); stroke-width: 2px; }
        .replay-button svg path { fill: var(--accent); }
        """
}

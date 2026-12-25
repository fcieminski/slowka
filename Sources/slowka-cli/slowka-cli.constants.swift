import SlowkaApp

enum DEFAULTS {
    static let DATA_FOLDER = "test-data"
    static let DICTIONARY = "Resources/dictionaries.sqlite"
}

enum OPTIONS {
    static let DATA = "--data"
    static let DICTIONARY = "--dictionary"
    static let LANGUAGES = "--languages"
    static let SENTENCE = "--sentence"
    static let POINTS = "--points"
    static let NO_AUDIO = "--no-audio"
    static let REVERSE = "--reverse"
    static let NEW_OPTIONS = "--new-options"
    static let WITHOUT_VALUE: Set = [NO_AUDIO, REVERSE, NEW_OPTIONS]
}

enum TEXTS {
    static let HELP = """
        Usage: slowka-cli <command> [options]

        Commands:
          word <text>                shows what would be saved
          words                      the same for many input lines: text<TAB>sentence
          image <file>               text of the image
          add <text>                 saves the word
          list                       all saved words
          correct <word> <meaning>   changes the meaning of a saved word
          language <word> <code>     moves a saved word to another language
          delete <word>              deletes a saved word
          record <language> <text>   path of the MP3 file with the pronunciation
          export <file.apkg>         saves all words as an Anki package

        Options of every command:
          --data <folder>            folder with the saved words, by default "\(DEFAULTS.DATA_FOLDER)" in the current folder
          --dictionary <file>        built dictionary, by default "\(DEFAULTS.DICTIONARY)"
          --languages <codes>        languages of the user, by default \(APP_DEFAULTS.USER_LANGUAGES.joined(separator: ","))

        Options of word and add:
          --sentence <text>          sentence around the word

        Options of image:
          --points <x,y;x,y>         words under these points instead of the whole text

        Options of export:
          --no-audio                 cards without pronunciation
          --reverse                  a second card for every word, from the meaning to the word
          --new-options              use it when the export options changed since the last export:
                                     Anki will then update the cards it already has
        """
}

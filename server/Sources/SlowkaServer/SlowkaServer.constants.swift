import Hummingbird
import NIOCore

public enum SERVER_DEFAULTS {
    public static let HOST = "127.0.0.1"
    public static let EVERY_ADDRESS = "0.0.0.0"
    public static let PORT = 4280
    public static let DATA_FOLDER = "data"
    public static let DICTIONARY = "../Resources/dictionaries.sqlite"
}

enum CONNECTION_LIMITS {
    static let MAX_OPEN = 100
    static let IDLE_TIMEOUT = TimeAmount.seconds(60)
}

extension ServerApplication {
    static let WORDS_FOLDER = "words"
    static let WEBSITE_FOLDER = "Public"
    static let NAME = "Slowka"
    static let CACHE_CONTROL = CacheControl([(MediaType(type: .any), [CacheControl.Value.noCache])])
}

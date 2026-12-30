shopt -s extglob
PROGRAM_SOURCES=(
    ../../Package.swift ../../tools/get_dictionary.sh
    ../../Sources/!(AnkiExport|CLame|ImageText|Slowka|SlowkaApp|Speech|slowka-cli)
    ../Dockerfile ../Package.swift ../Package.resolved ../Sources ../japanese start
)

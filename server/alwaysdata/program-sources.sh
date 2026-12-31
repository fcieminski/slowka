shopt -s extglob
PROGRAM_SOURCES=(
    ../../Package.swift ../../tools/get_dictionaries.sh ../../tools/get_sources.sh
    ../../Sources/!(AnkiExport|CLame|ImageText|Slowka|SlowkaApp|Speech|slowka-cli)
    ../Dockerfile ../Package.swift ../Package.resolved ../Sources ../japanese start
)

# Słówka

Słownik na Maca do nauki języków. Zaznaczasz słowo w dowolnym programie, wciskasz ⌘F8 i masz je zapisane: polskie znaczenie, czytanie, zdanie, z którego pochodzi, i wymowę. Potem eksportujesz wszystko do Anki.

Najwięcej pracy poszło w japoński: odmianę, furiganę i skany podręczników. Angielski też działa dobrze, a pozostałe języki na tyle, na ile zna je polski Wikisłownik. Aplikacja nie łączy się z internetem.

![Okno Słówek](docs/window.png)

## Budowanie

Gotowej aplikacji do pobrania nie ma, trzeba ją zbudować u siebie. Potrzebne są:

- macOS 26 i Mac z procesorem Apple
- Xcode 26; jeśli nie leży w `/Applications/Xcode.app`, ustaw zmienną `DEVELOPER_DIR`
- Python 3
- LAME do zapisywania MP3: `brew install lame`

Najpierw trzeba pobrać polski Wikisłownik (138 MB):

    mkdir -p source-data/wiktionary
    curl -fL -o source-data/wiktionary/raw-wiktextract-data.jsonl.gz https://kaikki.org/plwiktionary/raw-wiktextract-data.jsonl.gz

Drugie źródło to słownik japońsko-polski Fryderyka Mazurka. Autor nie udostępnia już swoich repozytoriów na GitHubie, ale wersję, z której korzystam, zachowało [archiwum Software Heritage](https://archive.softwareheritage.org/browse/revision/21f3d17e608350f325ceee1c2b30023931cbabb5/?origin_url=https://github.com/dedyk/JaponskiPomocnik&path=db). Na tej stronie wybierz Download › as tarball i poczekaj, aż archiwum przygotuje paczkę. Potem przenieś z niej do folderu `source-data/mazurek` wszystkie 32 pliki `word2.xml_*` (razem 279 MB).

Bez tych plików aplikacja też się zbuduje, ale tylko z Wikisłownikiem: będzie znała około 6 tysięcy japońskich haseł zamiast 218 tysięcy, a wiele z nich nie będzie miało czytania.

Potem wystarczy:

    ./build.sh

Skrypt składa bazę słowników (około minuty, tylko za pierwszym razem) i tworzy w tym folderze aplikację `Słówka.app`. Przenieś ją do Programów. Po uruchomieniu siedzi na pasku menu.

Jeśli później dołożysz pliki Mazurka albo pobierzesz nowszy Wikisłownik, skasuj `Resources/dictionaries.sqlite` i uruchom `./build.sh` jeszcze raz.

Certyfikat do podpisu powstaje przy pierwszym budowaniu w folderze `signing/`. Nie kasuj go, bo macOS zapyta wtedy od nowa o wszystkie zgody.

## Używanie

- zaznaczone słowo: ⌘F8 (na MacBooku z fn) albo prawy przycisk › Usługi › Dodaj do Słówek
- całe zdanie: ⌘F8 i klikasz w nim słowo, zdanie trafia na kartę
- skan, zdjęcie, PDF: upuszczasz plik na okno i klikasz słowa, przeciągnięcie łapie kilka naraz
- zrzut ekranu: ⌃⇧⌘4, potem ⌘V w oknie
- słowo, które już umiesz: ⌘U przenosi je do zakładki „Umiem”, a „Przywróć do nauki” z powrotem na listę
- kilka słów naraz: zaznaczasz je z ⌘ albo ⇧, potem „Umiem”, eksport albo usunięcie

Wymowę czytają głosy systemowe. Te, które są na Macu od razu, brzmią dość sztucznie, a lepsze można pobrać za darmo od Apple. Do właściwego miejsca prowadzi przycisk w ustawieniach Słówek, w zakładce „Języki i głosy”. Tam też wybiera się głos dla każdego języka.

Zgody systemu nie są konieczne. Z „Dostępnością” zdanie zapisuje się samo, a „Nagrywanie ekranu” włącza wycinanie fragmentu ekranu pod ⇧⌘F8.

## Anki

Eksport tworzy plik `.apkg`. Trafiają do niego wszystkie słowa oprócz tych z „Umiem”, ale w oknie eksportu można wybrać całe języki albo pojedyncze słowa. Można go robić wiele razy: karty się aktualizują, postępy nauki zostają. Trzeba tylko pamiętać, że:

- poprawki zrobione w Anki mogą zniknąć przy następnym eksporcie, więc lepiej poprawiać w Słówkach
- słowo usunięte w Anki wróci, jeśli znowu je wyeksportujesz, i odwrotnie: usunięte tutaj trzeba usunąć też w Anki
- przeniesienie słowa do „Umiem” nie zmienia jego karty w Anki
- po zmianie języka słowa karta zostaje w starej talii
- japońskie zdania mają furiganę, ale na przodzie karty nie ma jej nad słowem, którego się uczysz
- wyłączenie karty odwrotnej nie kasuje już istniejących, w Anki robi to polecenie „Puste karty”

Talie z nagraniami są tylko na własny użytek, bo Apple nie pozwala rozpowszechniać nagrań głosów systemowych.

## Gdzie są słowa

W `~/Library/Application Support/Slowka/`. Po każdej zmianie powstaje kopia w `backups/`, po jednej na dzień, z ostatnich 30 dni, w których coś się zmieniło. Przywraca się je w ustawieniach. To ten sam dysk, więc Time Machine dalej się przydaje.

## Kod

Swift, SwiftUI z domieszką AppKit, SQLite. Moduły w `Sources/`:

    WordModel    typy i dostęp do SQLite
    Lexicon      wbudowane słowniki
    Language     rozpoznawanie języka, japońska odmiana, granice słów i zdań
    ImageText    czytanie obrazów, usuwanie furigany, kolejność linii
    Capture      zamienia zaznaczenie na wpis w słowniku
    CLame        dostęp do biblioteki LAME
    Speech       głosy systemowe, MP3
    AnkiExport   plik .apkg
    WordStore    słowa użytkownika i kopie
    SlowkaApp    okna i skróty
    Slowka       uruchamia aplikację
    slowka-cli   to samo z wiersza poleceń, używają go testy

Przed samym `swift build` albo otwarciem projektu w Xcode uruchom raz `tools/get_lame.sh` (`./build.sh` robi to sam).

Bazę słowników składa `tools/dictionary`, a ikonę rysuje `tools/icon.swift`:

    xcrun swift tools/icon.swift .build/Slowka.iconset
    iconutil -c icns .build/Slowka.iconset -o Resources/Slowka.icns

## Testy

`./check.sh` sprawdza formatowanie, uruchamia testy jednostkowe i wszystkie testy z `acceptance/run.py`: prawdziwe słowa, zdania, obrazy, głosy i import do Anki. Dwa razy buduje przy tym podpisaną aplikację, a potem na chwilę ją uruchamia, więc wcześniej zamknij Słówka. Trwa to kilka minut.

`./check.sh furigana` uruchamia tylko jeden test z `acceptance/run.py`, a `python3 acceptance/run.py --list` wypisuje ich nazwy.

Testy Anki potrzebują osobnego środowiska z Pythonem 3.10 lub nowszym (w Xcode jest 3.9, nowszy instaluje `brew install python`). Bez niego są pomijane:

    python3 -m venv tools/.anki-test
    tools/.anki-test/bin/python -m pip install anki==26.11

Testy zakładają bazę z obu słowników. U mnie przechodzą na macOS 26.6 z Wikisłownikiem z 19 grudnia 2026 i słownikiem Mazurka w wersji `21f3d17e`. Na innych wersjach pojedyncze wyniki mogą się różnić, bo część pracy wykonują modele wbudowane w system. Progi zaliczenia są w `acceptance/constants.py`, trochę poniżej obecnych wyników: mają wyłapać pogorszenie, a nie udawać, że wszystko działa bezbłędnie.

Reguły językowe były poprawiane na zdaniach z `acceptance/data`, więc na nich wypadają lepiej niż w życiu. Na 256 nowych zdaniach, wybranych tak, żeby słowo dało się pomylić (np. 降る i 降りる), aplikacja trafiła w dobre japońskie hasło 119 razy na 136, a w dobrą angielską część mowy 96 razy na 120.

Słowa i zdania w `acceptance/data` są napisane na potrzeby testów, a obrazy narysował program: tekst złożony systemowymi czcionkami, czasem celowo popsuty. Stronę ćwiczeń udającą skan tworzy `acceptance/make_worksheet.swift`:

    xcrun swift acceptance/make_worksheet.swift acceptance/data/images/worksheet-scan.jpg

## Licencje

Kod jest na licencji MIT (plik `LICENSE`). Dane i biblioteka mają własne:

- słownik japońsko-polski: Fryderyk Mazurek, [CC BY-NC-SA 4.0](https://creativecommons.org/licenses/by-nc-sa/4.0/deed.pl), na podstawie JMdict/EDRDG ([warunki](https://www.edrdg.org/edrdg/licence.html)). Nie wolno go używać komercyjnie, a więc także aplikacji zbudowanej z tym słownikiem. Repozytorium zachowane w archiwum ma w pliku `LICENCE` GPL v3. Warunki CC BY-NC-SA autor podał w drugim repozytorium z tym samym słownikiem, którego już nie ma, i trzymam się ich, bo są ostrzejsze.
- polski Wikisłownik: [CC BY-SA 4.0](https://creativecommons.org/licenses/by-sa/4.0/deed.pl), wyciąg z [kaikki.org](https://kaikki.org)
- [LAME](https://lame.sourceforge.io): LGPL. Biblioteki nie ma w repozytorium, `tools/get_lame.sh` kopiuje ją z Homebrew, a treść licencji trafia do aplikacji. Funkcje `hip_*` w `Sources/CLame` są celowo puste: dekoder MP3 nie jest tu potrzebny, a wymagałby kolejnej biblioteki.

# Kotobako

Słownik na Maca do nauki języków. Zaznaczasz słowo w dowolnym programie, wciskasz ⌘F8 i masz je zapisane: polskie znaczenie, czytanie, zdanie, z którego pochodzi, i wymowę. Potem eksportujesz wszystko do Anki.

Najwięcej pracy poszło w japoński: odmianę, furiganę i skany podręczników. Angielski też działa dobrze. Są też słowniki stu innych języków, na przykład hiszpańskiego: wybierasz te, których potrzebujesz. Aplikacja łączy się z internetem tylko wtedy, gdy dodajesz słownik albo włączysz synchronizację.

![Okno Kotobako](docs/window.png)

## Pobieranie

Potrzebny jest macOS 26 i Mac z procesorem Apple. Ze strony [Releases](https://github.com/fcieminski/slowka/releases/latest) pobierz plik `Kotobako-….zip`, rozpakuj go i przenieś `Kotobako.app` do Programów. Słowniki japoński, angielski i polski są w środku.

Nie mam płatnego konta deweloperskiego Apple, więc macOS nie zna autora aplikacji i za pierwszym razem jej nie otworzy. Zamknij ostrzeżenie, wejdź w Ustawienia systemowe › Prywatność i ochrona i przy Kotobako kliknij „Otwórz mimo to”. Jeśli wolisz nie ufać gotowemu plikowi, zbuduj aplikację sam.

Aplikacja nie aktualizuje się sama. Nową wersję wgrywasz na miejsce starej, a słowa zostają. Wersja 1.0 nazywała się jeszcze Słówka, więc najpierw ją zakończ i usuń `Słówka.app` z Programów. Potem zajrzyj do ustawień, czy „Uruchamiaj przy logowaniu” jest nadal włączone. Miała też w środku wszystkie słowniki, a teraz te inne niż japoński, angielski i polski dodaje się w ustawieniach.

## Budowanie

Potrzebne są:

- macOS 26 i Mac z procesorem Apple
- Xcode 26; jeśli nie leży w `/Applications/Xcode.app`, ustaw zmienną `DEVELOPER_DIR`
- LAME do zapisywania MP3: `brew install lame`

Najpierw pobierz dane do słowników (około 300 MB): polski Wikisłownik, odmianę z UniMorph i tłumaczenia z WikDict. Trafią do folderu `source-data`:

    tools/get_sources.sh

Ostatnie źródło trzeba pobrać ręcznie. To słownik japońsko-polski Fryderyka Mazurka. Autor nie udostępnia już swoich repozytoriów na GitHubie, ale wersję, z której korzystam, zachowało [archiwum Software Heritage](https://archive.softwareheritage.org/browse/revision/21f3d17e608350f325ceee1c2b30023931cbabb5/?origin_url=https://github.com/dedyk/JaponskiPomocnik&path=db). Na tej stronie wybierz Download › as tarball i poczekaj, aż archiwum przygotuje paczkę. Potem przenieś z niej do folderu `source-data/mazurek` wszystkie 32 pliki `word2.xml_*` (razem 279 MB).

Bez tych plików aplikacja też się zbuduje, ale tylko z Wikisłownikiem: będzie znała około 6 tysięcy japońskich haseł zamiast 218 tysięcy, a wiele z nich nie będzie miało czytania.

Potem wystarczy:

    ./build.sh

Skrypt składa słowniki (tylko za pierwszym razem) i tworzy w tym folderze aplikację `Kotobako.app`. Przenieś ją do Programów. Po uruchomieniu siedzi na pasku menu.

Jeśli później pobierzesz nowsze dane, skasuj folder `Resources/dictionaries` i uruchom `./build.sh` jeszcze raz.

Certyfikat do podpisu powstaje przy pierwszym budowaniu w folderze `signing/`. Nie kasuj go, bo macOS zapyta wtedy od nowa o wszystkie zgody.

## Używanie

- zaznaczone słowo: ⌘F8 (na MacBooku z fn) albo prawy przycisk › Usługi › Dodaj do Kotobako
- całe zdanie: ⌘F8 i klikasz w nim słowo, zdanie trafia na kartę
- skan, zdjęcie, PDF: upuszczasz plik na okno i klikasz słowa, przeciągnięcie łapie kilka naraz
- zrzut ekranu: ⌃⇧⌘4, potem ⌘V w oknie
- słowo, które już umiesz: ⌘U przenosi je do zakładki „Umiem”, a „Przywróć do nauki” z powrotem na listę
- kilka słów naraz: zaznaczasz je z ⌘ albo ⇧, potem „Umiem”, eksport albo usunięcie

Aplikacja szuka słów tylko w słownikach, które wybierzesz. Na początku są to japoński, angielski i polski. Następne dodaje przycisk „Dodaj słownik…” w ustawieniach, w zakładce „Języki i głosy”: aplikacja pobiera najnowsze dane języka prosto z Wikisłownika, zwykle kilka megabajtów, składa z nich słownik i potem działa bez internetu. Do hiszpańskiego, włoskiego, szwedzkiego, niderlandzkiego, tureckiego i ukraińskiego bierze też odmianę lub tłumaczenia z dwóch innych źródeł, wymienionych w [licencjach](#licencje). Znaczenia są zawsze po polsku. Duże słowniki, na przykład niemiecki, włoski i hiszpański, mają po kilkadziesiąt tysięcy haseł, a najmniejsze około 500.

Wymowę czytają głosy systemowe. Te, które są na Macu od razu, brzmią dość sztucznie, a lepsze można pobrać za darmo od Apple. Do właściwego miejsca prowadzi przycisk w ustawieniach Kotobako, w zakładce „Języki i głosy”. Tam też wybiera się głos dla każdego języka.

Zgody systemu nie są konieczne. Z „Dostępnością” zdanie zapisuje się samo, a „Nagrywanie ekranu” włącza wycinanie fragmentu ekranu pod ⇧⌘F8.

## Windows

W folderze `windows` jest mały program na Windowsa 10 (od wersji 1903) i 11. Zaznaczasz słowo w przeglądarce, PDF-ie albo Wordzie, wciskasz Ctrl+F8 i słowo trafia ze zdaniem na Twoją listę na stronie. Przy kursorze pojawia się znaczenie i przycisk „Cofnij”. Gdy zaznaczysz całe zdanie, klikasz w nim słowo.

Program potrzebuje konta na [stronie](#synchronizacja), bo sam nie ma słowników: zaznaczony tekst z akapitem wysyła na stronę i dostaje z niej odpowiedź. Bez internetu zaznaczenie czeka na dysku i wysyła się później. Listę, zmiany i „Umiem” znajdziesz na stronie, a eksport do Anki robi aplikacja na Maca.

Całość to jeden plik, `Kotobako.exe`. Niczego nie instaluje, a po uruchomieniu siedzi przy zegarze. Budowanie na Windowsie, Macu albo Linuksie wymaga .NET SDK 10:

    cd windows
    dotnet build Kotobako -c Release

Plik powstaje w `Kotobako/bin/Release/net48`. Program nie ma podpisu, więc przy pierwszym uruchomieniu Windows pokaże ostrzeżenie. Kliknij „Więcej informacji”, a potem „Uruchom mimo to”. Na części nowych komputerów z Windowsem 11 działa funkcja Smart App Control, która blokuje niepodpisane programy bez takiego przycisku, i tam Kotobako na razie nie zadziała.

- Z niektórych programów, na przykład z Acrobata, słowo przychodzi bez zdania. Kotobako kopiuje je wtedy przez schowek i zaraz przywraca to, co w nim było.
- W Firefoksie pierwsze słowo po uruchomieniu przeglądarki też przychodzi bez zdania. Słowa zapisane co najmniej kilka sekund później mają już zdanie.
- W oknach uruchomionych jako administrator skrót nie działa.
- Inny skrót wybierasz w ustawieniach programu.

## Anki

Eksport tworzy plik `.apkg`. Trafiają do niego wszystkie słowa oprócz tych z „Umiem”, ale w oknie eksportu można wybrać całe języki albo pojedyncze słowa. Można go robić wiele razy: karty się aktualizują, postępy nauki zostają. Trzeba tylko pamiętać, że:

- poprawki zrobione w Anki mogą zniknąć przy następnym eksporcie, więc lepiej poprawiać w Kotobako
- słowo usunięte w Anki wróci, jeśli znowu je wyeksportujesz, i odwrotnie: usunięte tutaj trzeba usunąć też w Anki
- przeniesienie słowa do „Umiem” nie zmienia jego karty w Anki
- po zmianie języka słowa karta zostaje w starej talii
- japońskie zdania mają furiganę, ale na przodzie karty nie ma jej nad słowem, którego się uczysz
- wyłączenie karty odwrotnej nie kasuje już istniejących, w Anki robi to polecenie „Puste karty”

Talie z nagraniami są tylko na własny użytek, bo Apple nie pozwala rozpowszechniać nagrań głosów systemowych.

## Synchronizacja

W folderze `server` jest mały serwer ze stroną, na której dodajesz i przeglądasz słowa w przeglądarce, także w telefonie. W oknie aplikacji klikasz „Synchronizuj” i raz logujesz się e-mailem i hasłem ze strony. Odtąd lista jest wspólna, a zmiany przechodzą same w obie strony. Ten sam przycisk wymienia je od razu. Wpisany jest tam adres mojej strony, na której konta mają tylko zaproszone osoby. Jeśli masz własny serwer, wpisz jego adres. Każda osoba ma na serwerze własne konto i własną listę. Jak uruchomić serwer i założyć konto, opisuje [server/README.md](server/README.md).

- Przed pierwszym połączeniem zapisuje się kopia słów, a potem obie listy łączą się w jedną.
- To samo słowo zapisane w dwóch miejscach zostaje jedno. Zostaje wcześniejszy wpis, a z drugiego dochodzi zdanie, jeśli go brakowało, i znaczenie wpisane ręcznie.
- Jeśli zmienisz to samo słowo w dwóch miejscach, wygrywa późniejsza zmiana. „Umiem” łączy się osobno, więc nie cofa poprawionego znaczenia.
- Bez połączenia aplikacja działa jak zwykle, a zmiany wysyła później.
- Przywrócenie kopii na Macu przywraca tę listę wszędzie.
- Do serwera poza domową siecią aplikacja łączy się tylko przez https.

## Gdzie są słowa

W `~/Library/Application Support/Slowka/`. Po każdej zmianie powstaje kopia w `backups/`, po jednej na dzień, z ostatnich 30 dni, w których coś się zmieniło. Przywraca się je w ustawieniach. To ten sam dysk, więc Time Machine dalej się przydaje.

## Kod

Swift, SwiftUI z domieszką AppKit, SQLite. Moduły w `Sources/`:

    WordModel           typy i dostęp do SQLite
    Lexicon             słowniki, każdy język w osobnym pliku
    DictionaryBuilder   składa słownik z danych Wikisłownika, UniMorph, WikDict i słownika Mazurka
    Language            rozpoznawanie języka, japońska odmiana, granice słów i zdań
    ImageText           czytanie obrazów, usuwanie furigany, kolejność linii
    Capture             zamienia zaznaczenie na wpis w słowniku
    CLame               dostęp do biblioteki LAME
    CMeCab              dostęp do programu MeCab, tylko na Linuksie
    SQLite3             dostęp do SQLite, tylko na Linuksie
    zlib                czytanie spakowanych plików, tylko na Linuksie
    Speech              głosy systemowe, MP3
    AnkiExport          plik .apkg
    WordStore           słowa użytkownika, kopie, łączenie dwóch list
    Sync                wymiana słów z serwerem
    SlowkaApp           okna i skróty
    Slowka              uruchamia aplikację
    slowka-cli          to samo z wiersza poleceń, używają go testy
    build-dictionaries  składa wszystkie słowniki naraz

Serwer działa też na Linuksie. Kod dla jednego systemu leży w folderach `Apple` i `Linux`, a `Package.swift` pomija folder drugiego systemu.

Przed samym `swift build` albo otwarciem projektu w Xcode uruchom raz `tools/get_lame.sh` (`./build.sh` robi to sam).

Ikonę rysuje `tools/icon.swift`:

    xcrun swift tools/icon.swift .build/Slowka.iconset
    iconutil -c icns .build/Slowka.iconset -o Resources/Slowka.icns

Przy składaniu słowników powstaje też `Resources/dictionary-catalog.sqlite`: spis języków, które można dodać, i to, w ilu językach polski Wikisłownik ma tłumaczenie danego słowa. Dzięki temu słownik pobrany w aplikacji też pokazuje najpierw częstsze znaczenia. Nowy język trafia do spisu razem z nową wersją aplikacji, a treść słowników jest zawsze aktualna.

Pliki osobnych języków [mają kiedyś zniknąć](https://github.com/tatuylonen/wiktextract/issues/1178) z kaikki.org. Aplikacja pobierze wtedy pełny Wikisłownik (132 MB) i wybierze z niego potrzebny język.

## Testy

`./check.sh` sprawdza formatowanie, uruchamia testy jednostkowe i wszystkie testy z `acceptance/run.py`: prawdziwe słowa, zdania, obrazy, głosy i import do Anki. Dwa razy buduje przy tym podpisaną aplikację, a potem na chwilę ją uruchamia, więc wcześniej zamknij Kotobako. Trwa to kilka minut.

`./check.sh furigana` uruchamia tylko jeden test z `acceptance/run.py`, a `python3 acceptance/run.py --list` wypisuje ich nazwy.

Testy Anki potrzebują osobnego środowiska z Pythonem 3.10 lub nowszym (w Xcode jest 3.9, nowszy instaluje `brew install python`). Bez niego są pomijane:

    python3 -m venv tools/.anki-test
    tools/.anki-test/bin/python -m pip install anki==26.11

Program na Windowsa ma osobne testy. Połączenie ze stroną sprawdzisz na każdym systemie, a zaznaczanie w przeglądarkach, PDF-ie i Notatniku tylko na Windowsie. GitHub uruchamia oba zestawy po zmianach w folderze `windows`:

    cd windows
    dotnet run --project Kotobako.Tests
    dotnet build Kotobako -c Release
    dotnet run --project Kotobako.WindowsTests

Drugi zestaw steruje klawiaturą i otwiera okna, więc nie używaj wtedy komputera.

Testy zakładają słowniki ze wszystkich źródeł. U mnie przechodzą na macOS 27.3 z Wikisłownikiem z 19 grudnia 2026 i słownikiem Mazurka w wersji `21f3d17e`. Na innych wersjach pojedyncze wyniki mogą się różnić, bo część pracy wykonują modele wbudowane w system. Progi zaliczenia są w `acceptance/constants.py`, trochę poniżej obecnych wyników: mają wyłapać pogorszenie, a nie udawać, że wszystko działa bezbłędnie.

Reguły językowe były poprawiane na zdaniach z `acceptance/data`, więc na nich wypadają lepiej niż w życiu. Na 256 nowych zdaniach, wybranych tak, żeby słowo dało się pomylić (np. 降る i 降りる), aplikacja trafiła w dobre japońskie hasło 119 razy na 136, a w dobrą angielską część mowy 96 razy na 120.

Słowa i zdania w `acceptance/data` są napisane na potrzeby testów, a obrazy narysował program: tekst złożony systemowymi czcionkami, czasem celowo popsuty. Stronę ćwiczeń udającą skan tworzy `acceptance/make_worksheet.swift`:

    xcrun swift acceptance/make_worksheet.swift acceptance/data/images/worksheet-scan.jpg

## Licencje

Kod jest na licencji MIT (plik `LICENSE`). Dane i biblioteka mają własne:

- słownik japońsko-polski: Fryderyk Mazurek, [CC BY-NC-SA 4.0](https://creativecommons.org/licenses/by-nc-sa/4.0/deed.pl), na podstawie JMdict/EDRDG ([warunki](https://www.edrdg.org/edrdg/licence.html)). Nie wolno go używać komercyjnie, a więc także aplikacji zbudowanej z tym słownikiem. Repozytorium zachowane w archiwum ma w pliku `LICENCE` GPL v3. Warunki CC BY-NC-SA autor podał w drugim repozytorium z tym samym słownikiem, którego już nie ma, i trzymam się ich, bo są ostrzejsze.
- polski Wikisłownik: [CC BY-SA 4.0](https://creativecommons.org/licenses/by-sa/4.0/deed.pl), wyciąg z [kaikki.org](https://kaikki.org)
- odmiana słów w hiszpańskim, włoskim, ukraińskim, szwedzkim, niderlandzkim i tureckim: [UniMorph](https://unimorph.github.io), [CC BY-SA 3.0](https://creativecommons.org/licenses/by-sa/3.0/deed.pl)
- część tłumaczeń w hiszpańskim, włoskim, szwedzkim, niderlandzkim i tureckim: [WikDict](https://www.wikdict.com), [CC BY-SA 4.0](https://creativecommons.org/licenses/by-sa/4.0/deed.pl)
- serwer: [Hummingbird](https://github.com/hummingbird-project/hummingbird) i biblioteki Swifta od Apple, Apache 2.0. Pobierają się przy budowaniu, a pełna lista jest w `server/Package.resolved`.
- [MeCab](https://taku910.github.io/mecab/) (BSD, LGPL albo GPL, do wyboru) i słownik IPADIC z własną, otwartą licencją: używa ich tylko serwer na Linuksie. W repozytorium ich nie ma, instalują się z pakietów Ubuntu razem z treścią licencji.
- [LAME](https://lame.sourceforge.io): LGPL. Biblioteki nie ma w repozytorium, `tools/get_lame.sh` kopiuje ją z Homebrew, a treść licencji trafia do aplikacji. W gotowej aplikacji LAME jest częścią programu, a jej źródła leżą obok w Releases. Żeby użyć własnej wersji, podmień `libraries/lame/libmp3lame.a` i uruchom `./build.sh`. Funkcje `hip_*` w `Sources/CLame` są celowo puste: dekoder MP3 nie jest tu potrzebny, a wymagałby kolejnej biblioteki.

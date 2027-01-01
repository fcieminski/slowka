# Kotobako: serwer i strona

Strona do dodawania i przeglądania słów w przeglądarce, także w telefonie. Wklejasz zdanie, klikasz w nim słowo i je zapisujesz. Serwer używa tych samych słowników i reguł co aplikacja na Maca. Każda osoba wybiera w zakładce „Słowniki”, w których szukać słów. Na początku są to japoński, angielski i polski.

Listę możesz połączyć z aplikacją na Maca, a program na Windowsa z folderu `windows` dopisuje do niej zaznaczone słowa. Do Anki eksportuje tylko aplikacja na Maca.

## Uruchamianie

Potrzebny jest Mac przygotowany tak jak do budowania aplikacji, z gotowymi słownikami w folderze `Resources/dictionaries`. Przy pierwszym uruchomieniu pobierają się z GitHuba biblioteki serwera (około 200 MB).

    ./server/run.sh

Strona otwiera się pod adresem http://localhost:4280. Potrzebna jest przeglądarka z 2024 roku albo nowsza: Safari 17.5, Chrome 123 lub Firefox 121.

## Linux

Na Linuksie serwer działa w Dockerze. Na Ubuntu 24.04 zainstalujesz go tak:

    sudo apt update
    sudo apt install docker.io docker-compose-v2 docker-buildx curl unzip
    sudo usermod -aG docker "$USER"

Ostatnie polecenie pozwala Ci używać Dockera bez `sudo`, a więc daje temu kontu pełną władzę nad komputerem. Zadziała po ponownym zalogowaniu. Potem sklonuj repozytorium do folderu `slowka` i uruchamiaj w nim wszystkie następne polecenia.

Najpierw przygotuj słowniki. Skrypt pobiera dane Wikisłownika, UniMorph i WikDict (około 300 MB), składa z nich słowniki w Dockerze i dokłada japoński, angielski i polski z gotowej aplikacji. Potrzebuje około 4 GB pamięci:

    tools/get_dictionaries.sh

Potem zbuduj i uruchom serwer. Działa to na procesorach ARM oraz Intel i AMD. Za pierwszym razem pobierają się obrazy Swifta i Ubuntu (około 1,4 GB) oraz biblioteki serwera, a samo budowanie potrzebuje około 2,5 GB pamięci.

    docker compose -f server/compose.yaml up --build --detach

Strona otwiera się pod adresem http://localhost:4280, ale tylko na tym samym komputerze, bo połączenie nie jest szyfrowane. Konta zakładasz i wylogowujesz tak:

    docker compose -f server/compose.yaml exec slowka /opt/slowka/slowka-server code ala@example.com --data /data
    docker compose -f server/compose.yaml exec slowka /opt/slowka/slowka-server sign-out ala@example.com --data /data

Konta i słowa leżą w wolumenie `slowka_words`, w kontenerze widocznym jako `/data`. Zostają po przebudowaniu obrazu, ale znikają po `docker compose down --volumes`. Numery kont pokaże polecenie:

    docker compose -f server/compose.yaml exec slowka sqlite3 /data/accounts.sqlite "SELECT email, id FROM account"

Żeby wrócić do kopii słów, zatrzymaj serwer i otwórz powłokę w jego danych:

    docker compose -f server/compose.yaml stop
    docker compose -f server/compose.yaml run --rm --entrypoint bash slowka

W folderze `/data/words/<numer konta>` podmień pliki tak, jak opisuje część [Dane](#dane), wyjdź poleceniem `exit` i włącz serwer:

    docker compose -f server/compose.yaml start

Codzienne kopie słów leżą na tym samym dysku co oryginały, a konta nie mają w nich żadnej kopii. Kopię całego serwera opisuje część [Kopia na innym komputerze](#kopia-na-innym-komputerze).

Gdy strona się nie otwiera albo pokazuje błąd serwera, przyczynę znajdziesz w dzienniku:

    docker compose -f server/compose.yaml logs

Inny port ustawia zmienna `PORT`. Podaj ją przy każdym `up`:

    PORT=5000 docker compose -f server/compose.yaml up --build --detach

Zamiast funkcji językowych Apple działa tu [MeCab](https://taku910.github.io/mecab/) ze słownikiem IPADIC i proste reguły dla angielskiego. Japońskie słowa wychodzą tak samo dobrze jak na Macu. W 309 zwykłych angielskich zdaniach, na których nie poprawiałem reguł, część mowy zgadza się 280 razy, a na Macu 275. W celowo trudnych zdaniach lepszy jest Mac.

Testy na Linuksie, razem z testami serwera:

    docker build --target test --file server/Dockerfile .

## Strona w internecie

Najtaniej jest na [darmowym koncie alwaysdata](alwaysdata/README.md): bez własnego serwera i bez własnej domeny. Reszta tej części opisuje własny serwer.

Bez dodatkowych ustawień serwer jest przeznaczony dla domu. Żeby wystawić go w internecie, potrzebujesz komputera z Linuksem i Dockerem, który jest zawsze włączony, oraz własnej domeny. Domena ma wskazywać na ten komputer, a jego porty 80 i 443 mają być otwarte.

Połączenia szyfruje [Caddy](https://caddyserver.com), który stoi przed serwerem. Sam zdobywa i odnawia certyfikat, czyli potwierdzenie, że strona naprawdę jest pod tą domeną. Jego ustawienia są w pliku `Caddyfile`.

Ustawienia strony wpisz do pliku `server/.env`. Git go pomija, bo jest w nim klucz do wysyłania e-maili:

    COMPOSE_PROFILES=website
    SLOWKA_ADDRESS=https://slowka.example.pl
    SLOWKA_OPERATOR=Ala Nowak
    SLOWKA_CONTACT=kontakt@example.pl
    SLOWKA_MAIL_SENDER=kody@example.pl
    SLOWKA_MAIL_KEY=re_...
    SLOWKA_REGISTRATION=invited

- `COMPOSE_PROFILES=website` włącza Caddy.
- `SLOWKA_ADDRESS` to adres strony, bez ukośnika na końcu.
- `SLOWKA_OPERATOR` i `SLOWKA_CONTACT` to imię i nazwisko osoby, która odpowiada za dane, oraz jej e-mail. Każdy zobaczy je na stronie „Prywatność”.
- `SLOWKA_MAIL_SENDER` i `SLOWKA_MAIL_KEY` włączają wysyłanie kodów przez [Resend](https://resend.com). Klucz utwórz z prawem tylko do wysyłania, a domenę nadawcy potwierdź w tym serwisie. Bez tych dwóch ustawień kody tworzysz poleceniem i przekazujesz sam.
- `SLOWKA_REGISTRATION` równe `open` pozwala założyć konto każdemu. Bez niego albo z `invited` nowe konta zakładają tylko osoby, którym dasz kod z polecenia `code`, a e-mailem przychodzą tylko kody do nowego hasła dla osób, które mają już konto. Strona celowo nie mówi, czy podany adres ma konto. Gdy wysyłka się nie uda, powód jest tylko w dzienniku serwera. Uwaga: osoba z kontem może celowo wysłać tak dużą albo dziwną listę, że serwer przestanie odpowiadać wszystkim, aż go uruchomisz ponownie. Cudzych słów w ten sposób nie zobaczy. Dopóki program tego nie ogranicza, zostaw `invited` i dawaj kody tylko osobom, którym ufasz.
- `SLOWKA_MANAGEMENT_KEY_HASH` to skrót tajnego klucza, z którego nie da się odczytać samego klucza. Kto ma ten klucz, może przez internet tworzyć kody, wylogowywać osoby i pobierać kopie całego serwera. To ustawienie wpisuje skrypt z [instrukcji alwaysdata](alwaysdata/README.md), a na własnym serwerze nie jest potrzebne.

Po każdej zmianie pliku uruchom `docker compose -f server/compose.yaml up --detach`. Gdy brakuje któregoś z potrzebnych ustawień, serwer nie wystartuje, a na stronie zobaczysz tylko komunikat o przerwie. Czego brakuje, pokaże dziennik: `docker compose -f server/compose.yaml logs slowka`.

Port 4280 zostaw dostępny tylko na tym samym komputerze, tak jak jest w `compose.yaml`. Kto łączy się z nim bezpośrednio, może podać się za dowolny adres i obejść ograniczenia prób.

Raz w miesiącu, a także po każdej zmianie w plikach programu, zaktualizuj serwer. Pierwsze polecenie przygotowuje aktualne słowniki. Konta i słowa zostają, a strona nie działa przez kilka sekund:

    tools/get_dictionaries.sh
    docker compose -f server/compose.yaml build --pull
    docker compose -f server/compose.yaml pull caddy
    docker compose -f server/compose.yaml up --detach --force-recreate

Zamiast Caddy możesz użyć innego programu, na przykład nginx. Musi przekazywać nagłówek `Host` bez zmian, zawsze wpisywać adres odwiedzającego w nagłówku `X-Real-IP`, także wtedy, gdy odwiedzający sam przysłał ten nagłówek, przyjmować zapytania do 32 MB, czekać na całe zapytanie, zanim wyśle je do serwera, odbierać od serwera całą odpowiedź, zanim odda ją odwiedzającemu, i nie zapisywać adresów odwiedzających na dysku.

Zanim zaprosisz inne osoby, przeczytaj stronę „Prywatność” (`/privacy.html`). Opisuje ten program, ale to Ty odpowiadasz za dane i za to, że opis zgadza się z Twoim serwerem.

## Kopia na innym komputerze

Mac może sam codziennie pobierać z serwera jeden plik z kontami i słowami wszystkich osób. Gdy na serwerze jest już pierwsze konto, uruchom raz na Macu, z którego łączysz się z nim przez SSH:

    ./server/backup/install.sh ubuntu@slowka.example.pl slowka

Pierwsza wartość to nazwa użytkownika i adres serwera, a druga to folder programu na serwerze. Ten użytkownik musi móc uruchamiać Dockera. Skrypt tworzy osobny klucz, którym da się tylko pobrać kopię, i od razu pobiera pierwszą. Potem Mac co kwadrans sprawdza, czy ma dzisiejszą kopię, i jeśli jej nie ma, pobiera ją. Gdy nie udaje się to od co najmniej doby, pokazuje ostrzeżenie. Wraca ono codziennie, aż kopia się uda.

Kopie leżą w folderze `~/Library/Application Support/Slowka Server/backups`. Nikomu ich nie wysyłaj. Strona „Prywatność” obiecuje, że znikną najpóźniej po 30 dniach. Dlatego Mac usuwa je po 23 dniach i pomija je w Time Machine. Robi to także wtedy, gdy serwer nie działa, więc po awarii masz najwyżej trzy tygodnie na powrót do ostatniej z nich. Gdy Mac jest wyłączony albo uśpiony, niczego nie usuwa, więc nie zostawiaj go tak na dłużej niż tydzień. Jeśli firma, która wynajmuje serwer, robi własne kopie dysku, sprawdź, czy też usuwa je w tym czasie.

Kopię możesz też zrobić w każdej chwili poleceniem na serwerze. Nie trzeba go zatrzymywać. Tego pliku nic nie usuwa samo, więc skasuj go, gdy przestanie być potrzebny:

    docker compose -f server/compose.yaml exec -T slowka /opt/slowka/slowka-server backup --data /data > slowka.tar.gz

### Powrót do kopii na nowym serwerze

1. Przygotuj Dockera, program i słowniki tak, jak opisuje część [Linux](#linux), ale jeszcze nie uruchamiaj serwera. Utwórz plik `server/.env` z ustawieniami z części [Strona w internecie](#strona-w-internecie), bo nie ma go w kopii. Ustaw w domenie adres nowego serwera, otwórz na nim porty 80 i 443 i poczekaj, aż domena zacznie na niego wskazywać.
2. Na Macu wyślij najnowszą kopię na serwer. Wstaw datę z nazwy pliku:

        scp ~/Library/Application\ Support/Slowka\ Server/backups/slowka-2026-12-29.tar.gz ubuntu@slowka.example.pl:slowka/slowka.tar.gz

    Gdy Mac pisze, że zmienił się klucz serwera, usuń stary poleceniem `ssh-keygen -R slowka.example.pl` i spróbuj jeszcze raz.
3. Na serwerze wczytaj kopię, uruchom serwer i wyświetl listę kont:

        docker compose -f server/compose.yaml build
        docker compose -f server/compose.yaml run --rm -T --entrypoint tar slowka -C /data -xzf - < slowka.tar.gz
        docker compose -f server/compose.yaml up --detach
        docker compose -f server/compose.yaml exec slowka sqlite3 /data/accounts.sqlite "SELECT email FROM account"

4. Gdy polecenie `tar` nie pokazało błędu, a na liście są wszystkie konta, skasuj plik z serwera poleceniem `rm slowka.tar.gz`. Potem na Macu jeszcze raz uruchom `install.sh`, bo nowy serwer nie zna klucza do pobierania kopii.
5. Napisz do wszystkich osób z listy kont. Każdy musi się zalogować od nowa, także w aplikacji na Macu. Z kopią wracają konta, hasła i słowa z dnia, w którym powstała, więc kto później usunął konto albo zmienił hasło, musi zrobić to jeszcze raz. Kto później założył konto, nie ma go na liście i musi założyć je od nowa. Słowa dodane później wrócą same tylko tym, którzy mają je w aplikacji na Macu.

### Wyłączenie kopii

Te polecenia wyłączają pobieranie i kasują z Maca wszystkie kopie razem z kluczem:

    launchctl bootout gui/$UID/pl.filip.slowka.server-backup
    rm ~/Library/LaunchAgents/pl.filip.slowka.server-backup.plist
    rm -r ~/Library/Application\ Support/Slowka\ Server

Na serwerze usuń jeszcze z pliku `~/.ssh/authorized_keys` linie, które kończą się na `slowka-backup`.

## Konta

Każda osoba ma konto z e-mailem, hasłem i własną listą słów. Konto zakłada się jednorazowym kodem. Tworzysz go w drugim oknie Terminala dla adresu tej osoby:

    ./server/run.sh code ala@example.com

Na stronie trzeba kliknąć „Mam kod” i wpisać ten adres, kod i nowe hasło. Kto jest zalogowany, najpierw się wylogowuje. Kod działa raz, przez dobę. Tak samo ustawia się nowe hasło, gdy ktoś zapomni starego: słowa zostają, a pozostałe urządzenia się wylogowują. Serwer w domu nie wysyła e-maili, więc kod przekazujesz sam. [Strona w internecie](#strona-w-internecie) może wysyłać kody sama.

Na stronie „Konto” każdy może wylogować zgubiony telefon, zmienić hasło, pobrać listę słów do pliku CSV i usunąć konto razem ze słowami. Urządzenie wylogowuje się samo po 180 dniach nieużywania.

Serwer sam ogranicza próby i zapytania:

| Co | Granica |
|---|---|
| Błędne hasła z jednego adresu w sieci | 20 na 15 minut |
| Błędne hasła do jednego konta | 60 na 15 minut |
| Kody zamówione na jeden e-mail | 3 na godzinę |
| Kody zamówione z jednego adresu w sieci | 20 na dobę |
| Zapytania z jednego adresu w sieci, bez plików strony | 600 na minutę |
| Lista słów jednej osoby | 20 MB, czyli około 40 tysięcy słów |

Po ustawieniu nowego hasła kodem to urządzenie jest od razu zalogowane, a konto znowu przyjmuje próby. Po 20 błędnych hasłach inne urządzenia w tej samej sieci czekają jednak do końca tych 15 minut. Na pełnej liście dalej da się usuwać słowa, także z aplikacji na Macu. Miejsce robią tylko te słowa, które są już na serwerze.

Możesz też wylogować kogoś ze wszystkich urządzeń:

    ./server/run.sh sign-out ala@example.com

## Telefon

Domyślnie stronę widać tylko na komputerze, na którym działa serwer. Żeby otworzyć ją w telefonie w tej samej sieci Wi-Fi:

    ./server/run.sh --host "$(ipconfig getifaddr en0)"

Serwer wypisze adres, który wpisujesz w telefonie, na przykład `http://192.168.1.20:4280`. Na samym komputerze strona dalej działa pod http://localhost:4280. Gdy router nada komputerowi inny adres, uruchom serwer jeszcze raz. Połączenie nie jest szyfrowane, więc rób to tylko w domowej sieci i wymyśl hasło, którego nie używasz nigdzie indziej.

## Aplikacja na Maca

W aplikacji otwórz Ustawienia › Synchronizacja, wpisz ten sam e-mail i hasło co na stronie i kliknij „Połącz”. W polu z adresem zastąp podpowiedź adresem swojego serwera, a gdy działa on na tym samym Macu, wpisz `http://localhost:4280`. Od tej chwili zmiany przechodzą w obie strony: z Maca po sekundzie, na Maca najpóźniej po minucie. Gdy serwer nie działa, aplikacja zbiera zmiany i wysyła je później.

## Dane

Słowa leżą w `server/data/words/<numer konta>`, razem z 30 ostatnimi dziennymi kopiami w folderze `backups`. Numery kont pokaże polecenie:

    sqlite3 server/data/accounts.sqlite "SELECT email, id FROM account"

Żeby wrócić do kopii, zatrzymaj serwer, usuń z folderu konta pliki `slowka.sqlite`, `slowka.sqlite-wal` i `slowka.sqlite-shm`, a wybraną kopię skopiuj tam pod nazwą `slowka.sqlite`. Gdy lista jest połączona z Makiem, przywróć kopię w ustawieniach aplikacji, bo inaczej Mac odeśle serwerowi swoje nowsze zmiany.

Hasła, kody i sesje leżą w pliku `accounts.sqlite` tylko w postaci, z której nie da się ich odczytać: hasła przez scrypt, reszta jako skróty SHA-256. Wygasłe kody i dawno nieużywane sesje znikają same w ciągu godziny. Pliki otworzy tylko osoba, która uruchomiła serwer. Usunięcie konta kasuje też jego kopie. Serwer zapisuje w dzienniku tylko błędy, bez tekstów, których szukasz. Na Macu dziennikiem jest okno Terminala, w którym działa.

## Testy

    ./server/check.sh

Potrzebny jest Node 22 albo nowszy.

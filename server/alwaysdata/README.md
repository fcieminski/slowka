# Strona za darmo na alwaysdata

[alwaysdata](https://www.alwaysdata.com) to francuska firma, która daje na stałe jedno darmowe konto: 1 GB dysku, 256 MB pamięci i adres `https://<konto>.alwaysdata.net` z gotowym szyfrowaniem. Nie ma tam Dockera, dlatego program wysyłasz jako zwykły folder ze wszystkim, czego potrzebuje.

W przykładach konto nazywa się `ala`. Wstaw zamiast niego nazwę swojego. Polecenia wpisuj na Macu w programie Terminal, w głównym folderze programu, czyli tym, w którym leżą foldery `server` i `Resources`. Żeby do niego przejść, wpisz `cd` i spację, przeciągnij ten folder na okno Terminala i wciśnij Enter.

## Pierwsze uruchomienie

1. **Załóż konto.** Zarejestruj się na https://www.alwaysdata.com, a potem zaloguj się e-mailem w panelu https://admin.alwaysdata.com. Panel od razu pokaże formularz Plan selection. Jeśli go nie widać, otwórz Subscriptions i kliknij Open a new account. W polu Product zmień plan na Free, bo na początku zaznaczony jest płatny Small. Nazwę (Name) wybierz uważnie, bo stanie się adresem strony. Hasło z tego formularza zapisz, bo Mac wyśle nim program. Karta zwykle nie jest potrzebna, ale bez niej strona może odpowiadać wolniej. Czasem formularz prosi o nią, żeby sprawdzić, czy nie jesteś robotem.
2. **Otwórz odciski kluczy serwera.** W panelu wejdź w Remote access > SSH/SFTP i kliknij Show fingerprints. Przydadzą się w punkcie 4. Niczego tam nie zmieniaj: użytkownik o nazwie konta już jest, ma hasło z punktu 1, a w kolumnie Authentication powinno być Password active.
3. **Zbuduj paczkę**, czyli plik `server/alwaysdata/program.tar`. Pomiń ten punkt tylko wtedy, gdy masz już paczkę zbudowaną z obecnej wersji programu. Starszej skrypt z punktu 4 nie wyśle. Potrzebny jest do tego włączony Docker, na Macu na przykład Docker Desktop, i słowniki w folderze `Resources/dictionaries`. Są gotowe, jeśli na tym Macu budowałeś już aplikację razem ze słownikiem Mazurka. Jeśli nie, przygotuj je poleceniem `tools/get_dictionaries.sh`.

        ./server/alwaysdata/build.sh

4. **Wyślij program.** Podaj konto, imię i nazwisko osoby odpowiedzialnej za dane oraz jej e-mail. Każdy zobaczy je na stronie „Prywatność”.

        ./server/alwaysdata/upload.sh ala "Ala Nowak" kontakt@example.pl

    Za pierwszym razem Terminal pokaże odcisk klucza serwera. Porównaj go z tym w panelu i dopiero wtedy wpisz `yes`. Potem wpisz hasło z punktu 1 i wciśnij Enter. Podczas wpisywania hasła na ekranie nic się nie pojawia, ale Terminal je przyjmuje. Wysyłanie może potrwać kilka minut i nic wtedy nie widać, więc poczekaj na napis „Program jest na serwerze”. Gdy Terminal pyta o hasło drugi raz, poprzednie było błędne. Gdy zobaczysz „Permission denied”, uruchom polecenie jeszcze raz i wpisz hasło powoli. Po kilku nieudanych próbach alwaysdata na jakiś czas blokuje Twój adres IP.

5. **Ustaw stronę.** W panelu otwórz Web > Sites i kliknij adres `ala.alwaysdata.net`. Taka strona już tam jest, z typem PHP. Jeśli jej nie ma, kliknij Add a site. Zmień te pola i na końcu kliknij Submit:

    | Zakładka | Pole | Co wpisać |
    |---|---|---|
    | Configuration | Addresses | `ala.alwaysdata.net` |
    | Configuration | Type | User program |
    | Configuration | Command | `/home/ala/slowka/program/start` |
    | SSL | Force HTTPS | zaznacz |
    | Logs | Log line format type | Custom |
    | Logs | Filename | `slowka` |
    | Logs | Format | `{completion_date} {request_method} {status} {duration}` |

    Inne ustawienia zostaw bez zmian. Adres i port, o których pisze panel pod polem Command, program odczytuje sam.

6. **Ogranicz dzienniki.** W Advanced > Logs, w polu Log retention period, wpisz `30` i kliknij Submit. Bez tego i bez formatu z punktu 5 alwaysdata zapisuje na zawsze adres IP każdego odwiedzającego, a strona „Prywatność” obiecuje, że tak się nie dzieje. Program nie może tego sprawdzić, więc musisz tego dopilnować. Otwórz stronę kilka razy, a potem w Web > Sites kliknij Logs przy stronie i wybierz HTTP requests. W nowych wierszach powinny być tylko data, rodzaj zapytania, wynik i czas.

7. **Załóż sobie konto w Kotobako.** Polecenie wypisze jednorazowy kod:

        ./server/alwaysdata/manage.sh code ala@example.pl

    Wejdź na https://ala.alwaysdata.net, kliknij „Mam kod” i wpisz e-mail, kod i nowe hasło.

8. **Połącz aplikację na Macu.** W Ustawieniach › Synchronizacja wpisz `https://ala.alwaysdata.net`, e-mail i hasło i kliknij „Połącz”. Jeśli aplikacja jest już połączona z innym serwerem, najpierw kliknij „Odłącz”. Słowa z Maca same pojawią się na stronie.
9. **Włącz kopie.** Od tej chwili Mac codziennie pobiera jeden plik z kontami i słowami:

        ./server/alwaysdata/install-backup.sh

Raz na trzy miesiące zaloguj się do panelu https://admin.alwaysdata.com. W pierwszym roku konto bez logowania przez 120 dni jest wstrzymywane. Samo zalogowanie je przywraca.

## Na co dzień

Kod dla innej osoby albo kod do nowego hasła:

    ./server/alwaysdata/manage.sh code ola@example.pl

Wylogowanie kogoś ze wszystkich urządzeń:

    ./server/alwaysdata/manage.sh sign-out ola@example.pl

Po pół godzinie bez odwiedzin alwaysdata zatrzymuje program i włącza go przy następnym wejściu, więc pierwsza strona otwiera się wtedy trochę wolniej.

Gdy strona się nie otwiera, w panelu, w Web > Sites, kliknij Logs przy stronie i zostań w zakładce Processes. Program zapisuje tam powód, na przykład brakujące ustawienie.

**Nowa wersja.** Jeśli chcesz mieć też nowsze słowniki, uruchom `tools/get_dictionaries.sh`. Potem zbuduj paczkę i wyślij ją tym samym poleceniem co w punkcie 4. Program co kilka sekund sprawdza, czy go nie podmieniono. Gdy to zobaczy, kończy pracę, a alwaysdata włącza nową wersję przy następnym wejściu na stronę. Konta i słowa zostają. Poprzednia wersja leży w folderze `slowka/old` do następnego wysłania. Może to też robić za Ciebie [GitHub](#wysyłanie-z-githuba).

**Nie otwieraj plików z folderu `slowka/data` przez SSH, gdy strona działa.** SSH działa tam na innym komputerze niż strona, a baza SQLite otwarta naraz z dwóch komputerów może się uszkodzić. Dlatego kody, wylogowanie i kopie idą przez samą stronę. Chroni je klucz z pliku `management-key` w folderze `~/Library/Application Support/Slowka Server` na Macu. Na serwerze jest tylko jego skrót, z którego nie da się odczytać klucza. Żeby zarządzać stroną z drugiego Maca, skopiuj do takiego samego folderu na nim trzy pliki: `management-key`, `website` i `ask-server.sh`.

Jeśli ktoś mógł poznać ten klucz, skasuj plik, wyślij program jeszcze raz i kliknij Restart. Powstanie nowy, a stary przestanie działać:

    rm ~/Library/Application\ Support/Slowka\ Server/management-key

Inne konta na tym samym komputerze alwaysdata mogą połączyć się z programem z pominięciem strony i podać dowolny adres IP. Omijają wtedy ograniczenie prób z jednego adresu, ale nie ograniczenie prób do jednego konta.

## Wysyłanie z GitHuba

Jeśli masz własne repozytorium z tym programem na GitHubie, każdy push do gałęzi `main` może sam zaktualizować stronę. Najpierw zrób punkty 1–6 z pierwszego uruchomienia. Potem zainstaluj [GitHub CLI](https://cli.github.com), zaloguj się w nim poleceniem `gh auth login` na konto, do którego należy repozytorium, i uruchom:

    ./server/alwaysdata/connect-github.sh ala

Skrypt zapyta o hasło z punktu 1, utworzy osobny klucz i zapisze go w sekretach repozytorium. Klucza nie ma w plikach programu ani na Macu. Jeśli Twoje repozytorium to fork, włącz w nim jeszcze workflows w zakładce Actions.

Od tej chwili po każdym pushu GitHub, według pliku `.github/workflows/website.yml`:

1. Uruchamia testy. Jeśli któryś się nie uda, na stronę nic nie trafia.
2. Porównuje kod z wersją, która działa na stronie. Gdy zmieniły się tylko instrukcje, testy albo aplikacja na Maca, na tym kończy.
3. Buduje paczkę, uruchamia ją na próbę, wysyła i czeka, aż strona zacznie działać w nowej wersji. Jeśli to się nie uda, dostaniesz e-mail od GitHuba.

GitHub składa słowniki od nowa z najnowszych danych, a japoński, angielski i polski bierze z wydania aplikacji podanego w pliku `tools/get_dictionaries.sh`. Nie używa plików z Twojego Maca. Po ręcznym wysłaniu programu pierwszy push zawsze wysyła go od nowa.

Klucz służy tylko do wysyłania programu, ale wysłany program może na koncie alwaysdata wszystko. Kto zdobędzie klucz, przejmie Twoje konto na GitHubie albo dopisze coś szkodliwego do gałęzi `main`, może więc odczytać, zmienić i skasować wszystkie dane strony. Włącz na GitHubie logowanie dwuetapowe i czytaj całe zmiany od innych osób, zanim je przyjmiesz.

Żeby unieważnić stary klucz, uruchom skrypt jeszcze raz. Zrób to też wtedy, gdy zmieni się plik `unpack.sh`, bo skrypt zapisuje go na serwerze. Jeśli ktoś mógł już użyć klucza, to nie wystarczy, bo jego program mógł zostawić sobie inne wejście. Skasuj wtedy konto alwaysdata i plik `management-key`, załóż nowe konto i wczytaj na nim kopię sprzed włamania według części [Powrót do kopii](#powrót-do-kopii).

Żeby wyłączyć wysyłanie, usuń z repozytorium sekret `ALWAYSDATA_ACCOUNT`, a z pliku `~/.ssh/authorized_keys` na serwerze linię, która kończy się na `slowka-github`.

## Kopie

Zasady są takie same jak przy innych serwerach: Mac trzyma kopie w folderze `~/Library/Application Support/Slowka Server/backups`, usuwa je po 23 dniach i ostrzega, gdy od doby nie ma nowej. Opisuje to część [Kopia na innym komputerze](../README.md#kopia-na-innym-komputerze). alwaysdata robi też codziennie własne kopie i według dokumentacji trzyma je trzy dni, a według umowy do 30 dni.

Te polecenia wyłączają pobieranie i kasują kopie z Maca. Resztę folderu zostaw, bo jest w nim klucz do kodów i wylogowania:

    launchctl bootout gui/$UID/pl.filip.slowka.server-backup
    rm ~/Library/LaunchAgents/pl.filip.slowka.server-backup.plist
    rm -r ~/Library/Application\ Support/Slowka\ Server/backups

### Powrót do kopii

1. Jeśli zostajesz na tym samym koncie, usuń w panelu, w Web > Sites, stronę `ala.alwaysdata.net`. Pliki zostają, a program się zatrzymuje. To konieczne, bo zwykły Restart od razu włącza go z powrotem.
2. Jeśli to nowe konto alwaysdata, zrób punkty 1–4 z pierwszego uruchomienia. Skrypt napisze na końcu, żeby ustawić stronę, ale zrób to dopiero po wczytaniu kopii.
3. Wczytaj wybraną kopię. Wstaw datę z nazwy pliku. Dotychczasowe dane zostaną na serwerze w folderze `slowka/data-old`:

        ./server/alwaysdata/restore.sh ala ~/Library/Application\ Support/Slowka\ Server/backups/slowka-2026-12-29.tar.gz

4. Ustaw stronę według punktów 5 i 6. Na nowym koncie zmień tę, która już tam jest, a na dotychczasowym dodaj ją od nowa.
5. Sprawdź, czy możesz się zalogować i widzisz słowa. Potem skasuj stare dane:

        ssh ala@ssh-ala.alwaysdata.net rm -r slowka/data-old

Każdy musi się zalogować od nowa, także w aplikacji na Macu, więc napisz do wszystkich osób z listy kont. Listę odczytasz z kopii na Macu:

    tar -xzOf ~/Library/Application\ Support/Slowka\ Server/backups/slowka-2026-12-29.tar.gz ./accounts.sqlite > accounts-copy.sqlite
    sqlite3 accounts-copy.sqlite "SELECT email FROM account"
    rm accounts-copy.sqlite*

Jeśli nowe konto ma inną nazwę, strona ma też nowy adres. Podaj go wszystkim, a w aplikacji na Macu kliknij „Odłącz” i połącz ją z nowym adresem. Jeśli program wysyła GitHub, uruchom też `connect-github.sh` z nazwą nowego konta.

Co jeszcze zmienia powrót do kopii, opisuje punkt 5 w części [Powrót do kopii na nowym serwerze](../README.md#powrót-do-kopii-na-nowym-serwerze).

## Kiedy to nie wystarczy

- Darmowe konto nie może zarabiać: żadnych reklam ani sprzedaży.
- Nie da się podłączyć własnej domeny. Do tego potrzebny jest płatny plan.
- Program zajmuje około 350 MB, a razem z poprzednią wersją dwa razy tyle. Na słowa wszystkich osób i ich codzienne kopie zostaje około 300 MB.
- Pamięci wystarcza na listę 20 tysięcy słów. Dłuższe są już blisko granicy.
- Regulamin pozwala firmie zaproponować płatny plan albo zamknąć darmowe konto, które zużywa za dużo. Dzięki kopiom na Macu przeniesiesz wtedy wszystko na inny serwer.

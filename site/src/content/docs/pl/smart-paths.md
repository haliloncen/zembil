---
title: Inteligentne ścieżki i łącza
description: Otwieraj pliki, foldery i łącza widoczne w terminalu kliknięciem z ⌘.
section: terminal
order: 4
---

Polecenia i agenci cały czas wypisują nazwy plików, foldery i adresy internetowe. W Zembilu możesz je otworzyć tam, gdzie są, z klawiszem <kbd>⌘</kbd>. Bez <kbd>⌘</kbd> nic się nie zmienia: każde kliknięcie i każdy klawisz trafia do programu w terminalu tak jak wcześniej.

## Kliknięcie ścieżki lub łącza z ⌘

Przytrzymaj <kbd>⌘</kbd> i przesuń wskaźnik nad ścieżkę albo adres internetowy. Zembil sprawdza, czy plik lub folder naprawdę istnieje, i dopiero wtedy go oznacza: zabarwia go i podkreśla, wskaźnik zmienia się w dłoń, a mały żeton na końcu wiersza pokazuje pełną ścieżkę i to, co zrobi kliknięcie. Tekst, który tylko wygląda jak ścieżka, albo plik, którego nie ma, pozostaje nieoznaczony.

Kliknij, nadal trzymając <kbd>⌘</kbd>:

| Co klikasz | Co się dzieje |
|---|---|
| Łącze internetowe (http lub https) | Otwiera się w przeglądarce w tle, więc zostajesz w terminalu. |
| Obrazek lub PDF | Otwiera się w Podglądzie. |
| Folder | Otwiera się w Finderze (możesz to zmienić, zobacz [Foldery](#foldery)). |
| Każdy inny plik | Otwiera się w [karcie podglądu](/docs/preview-card/), wewnątrz terminalu. |
| Aplikacja, program lub pakiet projektu, np. `.xcodeproj` | Jest tylko pokazywany w Finderze, nigdy nie uruchamiany. |
| Łącze innego rodzaju | Zembil najpierw pyta: „Otworzyć to łącze?”, podając adres i aplikację, która by je otworzyła. |

Łącze internetowe też wymaga potwierdzenia, gdy jego adres mógłby cię zmylić: zawiera nazwę użytkownika lub hasło, jego nazwa używa łudząco podobnych liter albo widoczny tekst wskazuje inną witrynę niż ta, którą otwiera.

Łącza, które mogą uruchomić kod, np. `javascript:` albo `smb:`, nigdy się nie otwierają: żeton mówi „nie otwarto: ten typ łącza może uruchomić kod”.

Zembil rozpoznaje ścieżki w wielu postaciach: z numerem wiersza (`src/app.ts:12:3`), w cudzysłowach lub Markdownie, rozbite na dwa wiersze, adresy `file://` oraz ścieżki `a/` i `b/` z git diff. Ścieżki względne są szukane od folderu, w którym jest twoja powłoka, i od folderu programu, który w niej działa.

## Otwieranie pliku w edytorze

Przytrzymaj <kbd>⌘</kbd> nad plikiem i naciśnij <kbd>O</kbd> (<kbd>⌘</kbd><kbd>O</kbd>). Plik otworzy się w twoim edytorze w wierszu, który podał terminal.

Zembil zna Visual Studio Code, Cursor, Zed, Sublime Text, Nova, BBEdit, Xcode i TextEdit. Używa edytora wybranego w opcji **Edytor dla ⌘O** w Ustawieniach → **Inteligentne łącza**; gdy nie jest zainstalowany, używa pierwszego zainstalowanego z tej listy. TextEdit otwiera plik bez przechodzenia do wiersza.

Na łączu <kbd>⌘</kbd><kbd>O</kbd> trafia jak zwykle do programu w terminalu.

## Menu: kliknięcie prawym przyciskiem z ⌘

Przytrzymaj <kbd>⌘</kbd> i kliknij prawym przyciskiem oznaczoną ścieżkę lub łącze, aby otworzyć jego menu. To, co oferuje, zależy od tego, co kliknąłeś:

- **Plik**: **Szybki przegląd** (karta podglądu), **Otwórz w aplikacji Visual Studio Code w wierszu 12** (z nazwą twojego edytora i wierszem, jeśli terminal go podał), **Pokaż w Finderze**, **Kopiuj ścieżkę**
- **Folder**: **Szybki przegląd**, **Otwórz w Finderze**, **Nowa karta tutaj**, **Kopiuj ścieżkę**
- **Obrazek lub PDF**: **Otwórz w Podglądzie**, **Pokaż w Finderze**, **Kopiuj ścieżkę**
- **Aplikacja**: **Pokaż w Finderze**, **Kopiuj ścieżkę**
- **Łącze**: **Otwórz w przeglądarce**, **Kopiuj łącze**

Jeśli masz zaznaczony tekst, na początku jest **Kopiuj**. Wybieraj strzałkami i klawiszem <kbd>Return</kbd>, zamykaj klawiszem <kbd>Esc</kbd>. Zwykłe kliknięcie prawym przyciskiem, bez <kbd>⌘</kbd>, nadal pokazuje zwykłe menu terminalu.

## Wszystko na ekranie: ⌘Y

<kbd>⌘</kbd><kbd>Y</kbd> wyświetla przy prawej krawędzi terminalu listę wszystkich plików, folderów i łączy na ekranie, pod nagłówkiem **Na ekranie**. Pliki i foldery zmienione w ciągu ostatnich 10 minut są pierwsze, w grupie **Ostatnio zmienione**, potem **Inne**, a potem **Łącza**.

- <kbd>↑</kbd> i <kbd>↓</kbd> przesuwają po liście.
- <kbd>Space</kbd> pokazuje lub ukrywa podgląd wybranego pliku obok listy.
- <kbd>⌥</kbd><kbd>⌘</kbd><kbd>R</kbd> pokazuje wybrany plik w Finderze.
- <kbd>Return</kbd> wykonuje główną czynność: pliki z kodem i tekstem otwierają się w edytorze, obrazki i PDF-y w Podglądzie, łącza w przeglądarce, a foldery i inne pliki są pokazywane w Finderze.
- <kbd>Esc</kbd> albo ponowne <kbd>⌘</kbd><kbd>Y</kbd> zamyka listę. Wpisanie litery też ją zamyka, a litera trafia do programu.

![Lista Na ekranie przy prawej krawędzi terminalu z plikami i łączami znalezionymi na ekranie](/img/docs/pl/smart-list.webp "Lista ⌘Y")

## Przez ssh i w innych programach

Zembil sprawdza ścieżki na twoim Macu, więc jest ostrożny tam, gdzie mogą należeć do innego komputera:

- **ssh, mosh, et, kubectl, docker, podman, orb i limactl**: oznaczane są tylko łącza internetowe, a żeton podaje nazwę programu, np. „ssh · tylko łącza”. Ścieżki są tam na innej maszynie. To samo dotyczy sytuacji, gdy twoja powłoka zgłasza, że jej folder jest na innym komputerze.
- **tmux**: oznaczane są tylko pełne ścieżki (`/…` i `~/…`), bo Zembil nie wie, w jakim folderze jest okienko tmux.
- **Inne programy na pierwszym planie**, np. vim albo psql: ścieżki są oznaczane z dopiskiem „lokalnie:” w żetonie, jako przypomnienie, że znaleziono je na tym Macu.

Foldery na dyskach sieciowych nigdy nie są sprawdzane, więc ścieżki na nich nie są oznaczane. Wolny dysk nigdy nie blokuje terminalu: Zembil rezygnuje ze sprawdzania, które trwa za długo.

## Wskazówki po najechaniu

Gdy wskaźnik zatrzyma się na chwilę nad ścieżką lub łączem bez <kbd>⌘</kbd>, Zembil podkreśla je linią przerywaną. Przez kilka pierwszych razy pokazuje też małą wskazówkę, np. „Kliknij z ⌘, aby zobaczyć podgląd · ⌘O otwiera w edytorze” albo „Kliknij z ⌘, aby otworzyć w Finderze”. Po pierwszych pięciu wskazówkach danego rodzaju widzisz najwyżej jedną dziennie, a gdy już użyjesz kliknięcia z ⌘ na danym rodzaju, jego wskazówka przestaje się pojawiać. Nic poza tym się nie zmienia: wskaźnik i program zachowują się jak wcześniej.

Ile widzisz, wybierasz w Ustawieniach → **Inteligentne łącza** → **Po najechaniu**:

- **Wył.**: brak wskazówek.
- **Tylko linia**: linia przerywana, bez wskazówki.
- **Linia i wskazówka** (domyślnie).

## Foldery

Ustawienia → **Inteligentne łącza** → **⌘-klik na folderze** decyduje, co robi kliknięcie folderu z ⌘:

- **Otwiera w Finderze** (domyślnie): folder otwiera się w oknie Findera. Aby zamiast tego zobaczyć folder w karcie podglądu, kliknij go z <kbd>⌥</kbd><kbd>⌘</kbd>.
- **Pokazuje podgląd**: zawartość folderu pojawia się w [karcie podglądu](/docs/preview-card/), wewnątrz terminalu.

Dowiązanie symboliczne do folderu, np. `/tmp`, liczy się jako folder.

![Sekcja Inteligentne łącza w ustawieniach z włączonymi Inteligentnymi ścieżkami i łączami oraz opcjami Po najechaniu, ⌘-klik na folderze i Edytor dla ⌘O](/img/docs/pl/settings-smart-links.webp "Ustawienia → Inteligentne łącza")

## Wyłączanie

Wyłącz **Inteligentne ścieżki i łącza** w Ustawieniach → **Inteligentne łącza**. Terminal zachowuje się wtedy dokładnie tak, jak bez tej funkcji: <kbd>⌘</kbd> niczego nie oznacza, <kbd>⌘</kbd><kbd>O</kbd> i <kbd>⌘</kbd><kbd>Y</kbd> trafiają do programu i nie pojawiają się żadne wskazówki.

---
title: Karta podglądu
description: Zajrzyj do pliku bez wychodzenia z terminalu i szybko go popraw.
section: terminal
order: 5
---

Gdy polecenie albo agent wypisze nazwę pliku, możesz zajrzeć do środka bez wychodzenia z terminalu. Karta podglądu otwiera się w panelu, obok klikniętej nazwy. Nigdy jej nie zasłania i nigdy nie zmienia rozmiaru terminalu.

## Otwieranie karty

- Kliknij z <kbd>⌘</kbd> plik wypisany przez polecenie: kod źródłowy, tekst, Markdown, tabelę, log. (Obrazki i PDF-y otwierają się zamiast tego w Podglądzie, a łącza internetowe w przeglądarce).
- Folder po kliknięciu z <kbd>⌘</kbd> otwiera się w Finderze. Aby zobaczyć jego zawartość w karcie, kliknij go z <kbd>⌥</kbd><kbd>⌘</kbd>. Możesz też ustawić **⌘-klik na folderze** na **Pokazuje podgląd** w Ustawieniach → **Inteligentne łącza**, a wtedy zwykłe kliknięcie z <kbd>⌘</kbd> pokaże kartę.
- Kliknij plik lub folder prawym przyciskiem z <kbd>⌘</kbd> i wybierz **Szybki przegląd**. (Dla obrazków i PDF-ów to menu oferuje zamiast tego **Otwórz w Podglądzie**).
- <kbd>⌘</kbd><kbd>Y</kbd> wyświetla wszystkie ścieżki i łącza na ekranie. Naciśnij <kbd>Space</kbd>, aby zobaczyć wybraną pozycję w karcie.

![Karta podglądu obok terminalu z plikiem TypeScript i przyciskami Edytuj i VS Code w nagłówku](/img/docs/pl/smart-card.webp "Karta podglądu")

Jak ścieżki są wyszukiwane i sprawdzane oraz jakie wskazówki widzisz po najechaniu na nie: [Inteligentne ścieżki i łącza](/docs/smart-paths/).

## Co pokazuje karta

| Plik | W karcie |
|---|---|
| Kod i tekst | Tekst z numerami wierszy, kod w kolorze. Gdy polecenie podało wiersz (`app.ts:45`), jest on wyróżniony. |
| Markdown, CSV i TSV | **Widok** pokazuje wersję sformatowaną (CSV i TSV jako tabelę do 1000 wierszy). **Źródło** pokazuje tekst. |
| Pliki powyżej 12 MB | Ostatnie 5000 wierszy albo 5000 wierszy wokół podanego wiersza. Tylko do odczytu. |
| Obrazki | Obrazek na szerokość karty. |
| PDF, audio, wideo i inne pliki | Podgląd z Szybkiego przeglądu macOS. |
| Foldery | 12 najnowszych pozycji z rozmiarem i wiekiem, a potem informacja, ile jest jeszcze. Pliki ukryte są pomijane. Kliknij dwukrotnie pozycję, aby otworzyć ją w tej samej karcie. |

Karta używa motywu i czcionki twojego terminalu.

## Rozmiar, zawijanie i położenie

- **Szerokość**: karta z tekstem lub kodem otwiera się tak szeroka, jak potrzebują najdłuższe wiersze pliku, maksymalnie na około trzy czwarte terminala. Obrazy, foldery i tabele zachowują własny rozmiar.
- **Długie wiersze**: okrągły przycisk ze strzałką powrotu w nagłówku albo <kbd>⌥</kbd><kbd>Z</kbd>, gdy karta ma klawiaturę, wyłącza i włącza zawijanie wierszy. Bez zawijania długie wiersze zostają w całości i przewijasz w bok. Zembil pamięta twój wybór dla następnej karty.
- **Rozmiar**: przeciągnij dowolną krawędź lub róg karty. Karta z tekstem lub kodem, której rozmiar zmienisz, zachowuje go dla kolejnych kart, dopóki nie zamkniesz Zembila.
- **Położenie**: przeciągnij kartę za nagłówek (nie za przyciski), aby ją przesunąć. Zostaje tam, dopóki jest otwarta; następna karta znów staje obok swojej nazwy.

## Pisanie zostaje w terminalu

Karta nie przejmuje klawiszy, dopóki jej nie klikniesz. Do tego czasu wszystko, co wpisujesz, trafia jak dotąd do programu w terminalu, a nagłówek karty mówi **Klawisze w terminalu**. Karta nigdy więc nie przechwyci klawisza, na który czekał Claude Code albo twoja powłoka.

Kliknij kartę, a jej nagłówek pokaże **Spacja · Esc zamyka**. (Wąska karta nie ma miejsca na te słowa). Teraz klawisze należą do karty. Gdy nie edytujesz, działają tak:

| Klawisze | Co robią |
|---|---|
| <kbd>↑</kbd> <kbd>↓</kbd> <kbd>Page Up</kbd> <kbd>Page Down</kbd> <kbd>Home</kbd> <kbd>End</kbd> | Przewijanie |
| <kbd>⌘</kbd><kbd>F</kbd> | Szukanie tekstu w pliku |
| <kbd>⌘</kbd><kbd>C</kbd>, <kbd>⌘</kbd><kbd>A</kbd> | Kopiowanie, zaznaczenie wszystkiego |
| <kbd>⌥</kbd><kbd>Z</kbd> | Zawijaj długie wiersze lub nie |
| <kbd>⌘</kbd><kbd>O</kbd> | Otwarcie pliku w edytorze |
| <kbd>Space</kbd> lub <kbd>Esc</kbd> | Zamknięcie karty |
| <kbd>Return</kbd> lub litera | Zamknięcie karty i przekazanie klawisza do programu |
| <kbd>⌘</kbd><kbd>W</kbd> | Zamknięcie karty podglądu (nie karty terminalu) |

## Otwieranie gdzie indziej

Przyciski w nagłówku karty zależą od pliku:

- **VS Code** (<kbd>⌘</kbd><kbd>O</kbd>) otwiera plik w edytorze, w danym wierszu. Przycisk zawsze ma tę nazwę, ale otwiera edytor wybrany w opcji **Edytor dla ⌘O** w Ustawieniach → **Inteligentne łącza**.
- **Otwórz w Podglądzie** dla obrazków i PDF-ów.
- **Pokaż w Finderze** dla folderów, audio, wideo i innych plików, które nie są tekstem.
- **✕** zamyka kartę.

## Edycja i zachowywanie

Do szybkiej poprawki nie potrzebujesz edytora:

1. Kliknij **Edytuj** albo kliknij dwukrotnie wiersz. Kursor przejdzie do tego wiersza.
2. Pisz. Kropka obok nazwy pliku oznacza niezachowane zmiany.
3. Naciśnij <kbd>⌘</kbd><kbd>S</kbd> albo kliknij **Zachowaj**.

<kbd>⌘</kbd><kbd>Z</kbd> cofa, a <kbd>⇧</kbd><kbd>⌘</kbd><kbd>Z</kbd> ponawia. Nic nie zostaje zachowane, dopóki nie naciśniesz <kbd>⌘</kbd><kbd>S</kbd>. <kbd>Esc</kbd> kończy edycję i najpierw pyta, jeśli coś nie jest zachowane.

Pliki powyżej 12 MB są tylko do odczytu.

## Gdy agent zmienia plik

Agenci często zapisują plik, który właśnie oglądasz. Karta nadąża:

- **Brak niezachowanych zmian:** karta podąża za plikiem na dysku i podświetla pierwszy zmieniony wiersz (**Uaktualniono · wiersz 12**).
- **Niezachowane zmiany:** karta mówi **Zmieniono na dysku** i proponuje **Wczytaj ponownie**. To wczytuje nową wersję, a <kbd>⌘</kbd><kbd>Z</kbd> przywraca twoje własne poprawki, jeśli ich chcesz.
- **Mimo to naciskasz Zachowaj:** Zembil nie nadpisuje nowszego pliku. Karta mówi **Nie zachowano: na dysku jest nowsza wersja**. Wczytaj plik ponownie i wprowadź zmianę jeszcze raz.
- **Plik został usunięty lub przeniesiony:** karta mówi **Pliku już nie ma**.

Pliki powyżej 12 MB nie są śledzone. Otwórz kartę ponownie, aby zobaczyć nowe wiersze.

## Zamykanie karty

- Gdy karta ma klawisze, naciśnij <kbd>Space</kbd>, <kbd>Esc</kbd> albo <kbd>⌘</kbd><kbd>W</kbd>. (Zanim klikniesz kartę, <kbd>⌘</kbd><kbd>W</kbd> jak zwykle zamyka okienko).
- Kliknij **✕**.
- Kliknij w dowolnym miejscu terminalu poza kartą. To kliknięcie tylko zamyka kartę; program go nie dostaje.

Jeśli masz niezachowane zmiany, karta najpierw pyta: **Niezachowane zmiany**, z przyciskami **Zachowaj**, **Odrzuć** i **Anuluj**. <kbd>Return</kbd> zachowuje, <kbd>Esc</kbd> anuluje. Zembil pyta tak samo, zanim zamkniesz okienko lub kartę, z której pochodzi plik, i zanim zakończysz działanie aplikacji.

Ukrycie panelu zachowuje kartę i twoje poprawki. Wracają, gdy panel znów zjedzie.

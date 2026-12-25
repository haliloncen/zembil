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
| Markdown | **Widok** pokazuje wersję sformatowaną, którą możesz przewijać i w której możesz zaznaczać tekst. **Źródło** pokazuje tekst. Plik Markdown powyżej 2 MB otwiera się jako tekst. |
| CSV i TSV | **Widok** pokazuje tabelę do 1000 wierszy. **Źródło** pokazuje tekst. |
| Pliki powyżej 12 MB | Ostatnie 5000 wierszy albo 5000 wierszy wokół podanego wiersza. Tylko do odczytu. |
| Obrazki | Obrazek na szerokość karty. |
| Wideo i dźwięk | Odtwarzacz z przyciskiem odtwarzania, czasem, paskiem do klikania lub przeciągania i wyciszaniem. Nic nie gra, dopóki nie włączysz odtwarzania. |
| PDF | Strony, które możesz przewijać i powiększać, z tekstem do zaznaczania. Łącza internetowe otwierają się w przeglądarce. PDF zabezpieczony hasłem prosi o hasło. |
| Strony internetowe (HTML) | **Widok** pokazuje stronę, a jej przyciski, formularze i skrypty działają. **Źródło** pokazuje tekst. |
| Dokumenty Office i inne pliki | Podgląd z Szybkiego przeglądu macOS. |
| Foldery | 12 najnowszych pozycji z rozmiarem i wiekiem, a potem informacja, ile jest jeszcze. Pliki ukryte są pomijane. Kliknij dwukrotnie pozycję, aby otworzyć ją w tej samej karcie. |

Karta używa motywu i czcionki twojego terminalu.

Niektóre podglądy powstają poza Zembilem: rysuje je rozszerzenie Szybkiego przeglądu z macOS albo z innej aplikacji, na przykład dla czcionek, archiwów lub plików 3D. Nie można ich przewijać w karcie. Gdy spróbujesz, karta mówi **Tu nie można przewijać · Pokaż w Finderze**: kliknij **Pokaż w Finderze** w nagłówku karty i otwórz plik stamtąd.

## Wideo i dźwięk

Kliknij przycisk odtwarzania albo obraz, aby odtworzyć, i jeszcze raz, aby wstrzymać. Gdy karta ma klawisze, <kbd>Space</kbd> odtwarza i wstrzymuje, <kbd>←</kbd> i <kbd>→</kbd> przewijają o 5 sekund wstecz i do przodu, a <kbd>M</kbd> wycisza.

Wideo nigdy nie odtwarza się, gdy go nie widzisz. Gdy ukryjesz panel, wstrzymuje się, a gdy panel wróci, czeka w tym samym miejscu. Zamknięcie karty podglądu kończy odtwarzanie, tak samo jak przejście do innej karty terminalu.

Formaty, których macOS nie odtwarza, np. WebM i MKV, pokazują zamiast tego podgląd z Szybkiego przeglądu.

## Markdown

Pliki Markdown Zembil rysuje sam. Tekst przewijasz kółkiem myszy i gładzikiem, a gdy karta ma klawisze, także klawiszami opisanymi niżej.

- **Obrazki** z twojego Maca, do których odwołuje się tekst, pokazują się na swoim miejscu. Przy obrazkach z internetu karta mówi **Ta strona wczytuje treści z internetu**; dopóki nie klikniesz **Wczytaj**, zamiast nich widzisz ich opisy.
- **Łącza** do adresów internetowych otwierają się w przeglądarce. Łącze do innego pliku na twoim dysku otwiera się w karcie.
- **Bloki kodu** z podanym językiem są w kolorze. Diagramy, np. Mermaid, i wzory nie są rysowane: widzisz ich kod.
- **Szukanie tekstu** za pomocą <kbd>⌘</kbd><kbd>F</kbd> działa w widoku **Źródło**.

## Strony internetowe

Plik HTML z twojego dysku działa w karcie tak jak w przeglądarce: możesz klikać przyciski, wypełniać formularze i odtwarzać wideo. Gdy polecenie podało wiersz (`index.html:42`), karta otwiera się na tym wierszu w widoku **Źródło**.

- **Nic z internetu bez twojej zgody.** Gdy strona odwołuje się do internetu, karta mówi **Ta strona wczytuje treści z internetu** i niczego nie pobiera, dopóki nie klikniesz **Wczytaj**. Strona może odczytywać tylko pliki z własnego folderu.
- **Łącza** do adresów internetowych otwierają się w przeglądarce. Łącze do innego pliku na twoim dysku otwiera się w karcie.
- **Klawisze**: kliknij stronę, a przejmie klawisze i możesz pisać w jej polach. <kbd>Esc</kbd> zamyka kartę.

## Rozmiar, zawijanie i położenie

- **Szerokość**: karta z tekstem lub kodem otwiera się tak szeroka, jak potrzebują najdłuższe wiersze pliku, maksymalnie na około trzy czwarte terminala. Obrazy, foldery i tabele zachowują własny rozmiar.
- **Długie wiersze**: okrągły przycisk ze strzałką powrotu w nagłówku albo <kbd>⌥</kbd><kbd>Z</kbd>, gdy karta ma klawiaturę, wyłącza i włącza zawijanie wierszy. Bez zawijania długie wiersze zostają w całości i przewijasz w bok. Zembil pamięta twój wybór dla następnej karty.
- **Rozmiar**: przeciągnij dowolną krawędź lub róg karty. Karta z tekstem lub kodem, której rozmiar zmienisz, zachowuje go dla kolejnych kart, dopóki nie zamkniesz Zembila.
- **Położenie**: przeciągnij kartę za nagłówek (nie za przyciski), aby ją przesunąć. Zostaje tam, dopóki jest otwarta; następna karta znów staje obok swojej nazwy.

## Pisanie zostaje w terminalu

Karta nie przejmuje klawiszy, dopóki jej nie klikniesz. Do tego czasu wszystko, co wpisujesz, trafia jak dotąd do programu w terminalu, a nagłówek karty mówi **Klawisze w terminalu**. Karta nigdy więc nie przechwyci klawisza, na który czekał Claude Code albo twoja powłoka.

Kliknij kartę, a jej nagłówek pokaże **Spacja · Esc zamyka**, a przy wideo lub dźwięku **Spacja odtwarza · Esc zamyka**. (Wąska karta nie ma miejsca na te słowa). Teraz klawisze należą do karty. Gdy nie edytujesz, działają tak:

| Klawisze | Co robią |
|---|---|
| <kbd>↑</kbd> <kbd>↓</kbd> <kbd>Page Up</kbd> <kbd>Page Down</kbd> <kbd>Home</kbd> <kbd>End</kbd> | Przewijanie |
| <kbd>⌘</kbd><kbd>F</kbd> | Szukanie tekstu w pliku |
| <kbd>⌘</kbd><kbd>C</kbd>, <kbd>⌘</kbd><kbd>A</kbd> | Kopiowanie, zaznaczenie wszystkiego |
| <kbd>⌥</kbd><kbd>Z</kbd> | Zawijaj długie wiersze lub nie |
| <kbd>⌘</kbd><kbd>O</kbd> | Otwarcie pliku w edytorze |
| <kbd>⌥</kbd><kbd>⌘</kbd><kbd>R</kbd> | Pokazanie pliku w Finderze |
| <kbd>Space</kbd> lub <kbd>Esc</kbd> | Zamknięcie karty (przy wideo lub dźwięku <kbd>Space</kbd> odtwarza i wstrzymuje) |
| <kbd>Return</kbd> lub litera | Zamknięcie karty i przekazanie klawisza do programu |
| <kbd>⌘</kbd><kbd>W</kbd> | Zamknięcie karty podglądu (nie karty terminalu) |

## Otwieranie gdzie indziej

Przyciski w nagłówku karty zależą od pliku:

- **VS Code** (<kbd>⌘</kbd><kbd>O</kbd>) otwiera plik w edytorze, w danym wierszu. Przycisk zawsze ma tę nazwę, ale otwiera edytor wybrany w opcji **Edytor dla ⌘O** w Ustawieniach → **Inteligentne łącza**.
- **Otwórz w Podglądzie** dla obrazków i PDF-ów.
- **Otwórz w przeglądarce** dla stron internetowych.
- **Pokaż w Finderze** (<kbd>⌥</kbd><kbd>⌘</kbd><kbd>R</kbd>) dla każdego pliku i folderu: przycisk z tym napisem albo okrągły przycisk z folderem obok **✕**.
- **✕** zamyka kartę.

W wąskiej karcie przyciski mają symbole zamiast napisów. Zatrzymaj wskaźnik nad przyciskiem, aby przeczytać, co robi.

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

Sformatowany Markdown, strona internetowa, PDF lub wideo po zmianie pokazuje nową wersję i zostaje w tym samym miejscu.

Pliki powyżej 12 MB nie są śledzone. Otwórz kartę ponownie, aby zobaczyć nowe wiersze.

## Zamykanie karty

- Gdy karta ma klawisze, naciśnij <kbd>Esc</kbd> albo <kbd>⌘</kbd><kbd>W</kbd>. (Zanim klikniesz kartę, <kbd>⌘</kbd><kbd>W</kbd> jak zwykle zamyka okienko).
- Kliknij **✕**.
- Kliknij w dowolnym miejscu terminalu poza kartą. To kliknięcie tylko zamyka kartę; program go nie dostaje.

Jeśli masz niezachowane zmiany, karta najpierw pyta: **Niezachowane zmiany**, z przyciskami **Zachowaj**, **Odrzuć** i **Anuluj**. <kbd>Return</kbd> zachowuje, <kbd>Esc</kbd> anuluje. Zembil pyta tak samo, zanim zamkniesz okienko lub kartę, z której pochodzi plik, i zanim zakończysz działanie aplikacji.

Ukrycie panelu zachowuje kartę i twoje poprawki. Wracają, gdy panel znów zjedzie, a wideo, które było odtwarzane, jest wstrzymane.

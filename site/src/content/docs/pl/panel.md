---
title: Panel
description: Gdzie zjeżdża panel, jaki ma rozmiar i jak go zmienić.
section: terminal
order: 1
---

Panel to okno Zembila: tafla szkła, która wysuwa się z góry ekranu razem z twoimi kartami. Unosi się nad pozostałymi oknami, na każdym biurku (Space), także nad aplikacjami na pełnym ekranie.

## Pokazywanie i ukrywanie

- Naciśnij <kbd>F1</kbd> w dowolnej aplikacji. Naciśnij ponownie, aby ukryć panel. Jak użyć innego klawisza: [Klawisz globalny](/docs/global-key/).
- Albo kliknij element Zembila na pasku menu i wybierz **Pokaż Zembil** (**Ukryj Zembil**, gdy panel jest opuszczony). Kliknięcie elementu prawym przyciskiem otwiera klasyczne menu z pozycjami **Pokaż panel** i **Ukryj panel**.

Panel zostaje opuszczony, dopóki go nie ukryjesz. Kliknięcie innej aplikacji go nie ukrywa, a kliknięcie obok panelu trafia do okna pod spodem.

Pokazanie panelu nie robi z Zembila aktywnej aplikacji. Panel przejmuje klawiaturę, ale aplikacja, w której pracowałeś, zostaje na wierzchu i zachowuje swój pasek menu.

Gdy zamkniesz ostatnią kartę, panel znika razem z nią. Przy następnym opuszczeniu czeka na ciebie nowa karta.

## Na którym ekranie

Panel zjeżdża na ekranie, na którym jest wskaźnik. Aby przenieść go na inny ekran, ukryj go, przesuń tam wskaźnik i ponownie naciśnij <kbd>F1</kbd>.

Rozmiary są zapamiętywane jako część ekranu, więc to samo ustawienie pasuje zarówno do ekranu laptopa, jak i do dużego monitora.

## Góra, Środek albo Pełny

Panel ma trzy położenia. Każde z nich pamięta swój rozmiar i miejsce.

| Położenie | Gdzie jest | Rozmiar na początku |
|---|---|---|
| **Góra** | Wisi pod paskiem menu | Pełna szerokość, około dwóch trzecich wysokości |
| **Środek** | Na środku ekranu | 72% szerokości, 70% wysokości |
| **Pełny** | Wypełnia ekran pod paskiem menu | Cały |

Aby przełączyć, kliknij przycisk położenia na górnym pasku panelu (jego podpowiedź to **Położenie i rozmiar**). Otworzą się trzy małe ekrany: kliknij jeden albo przechodź między nimi klawiszami <kbd>←</kbd> i <kbd>→</kbd>. <kbd>Return</kbd> lub <kbd>Esc</kbd> je zamyka. Panel płynnie przesuwa się na nowe miejsce.

Położenie możesz też wybrać w Ustawieniach → **Panel**.

## Zmiana rozmiaru ręcznie

Wskaż lewą lub prawą krawędź, dolną krawędź albo dolny róg. Mała kropla szkła pokazuje, gdzie można chwycić. Przeciągnij ją.

- Przesuwa się strona, którą przeciągasz, a druga zostaje na miejscu, więc panel może stać po lewej albo po prawej stronie ekranu. Na środku ekranu lekko się zatrzymuje, dzięki czemu łatwo go wyśrodkować. Przytrzymaj <kbd>⌥</kbd>, aby przesuwać obie strony naraz. W położeniu **Środek** górna i dolna krawędź zawsze przesuwają się razem.
- Wysokość zmienia się o całe wiersze tekstu, więc żaden wiersz nie jest ucięty w połowie.
- Podczas przeciągania widać, ile kolumn i wierszy się mieści.
- Najmniejszy panel ma 28% ekranu w każdym kierunku i nigdy mniej niż 40 kolumn × 6 wierszy. Największy zajmuje cały ekran pod paskiem menu, bez Docka, jeśli jest zawsze widoczny.
- Przeciągnij dolną krawędź w położeniu **Pełny**, a panel przejdzie w położenie **Góra** przy tej samej szerokości.
- Kliknij dwukrotnie dolną krawędź, aby przełączyć na **Pełny**. Kliknij dwukrotnie ponownie, aby wrócić do położenia **Góra**.

## Ustawienia → Panel

Naciśnij <kbd>⌘</kbd><kbd>,</kbd> i wybierz **Panel**. Wszystko zmienia się od razu na twoich oczach.

![Sekcja Panel w ustawieniach: miniatura ekranu z panelem, wybór Góra, Środek i Pełny, suwaki Szerokość, Wysokość i Narożniki, trzy rodzaje tła i suwak Krycie](/img/docs/pl/settings-panel.webp "Ustawienia → Panel")

- **Położenie i rozmiar** to miniatura twojego ekranu z panelem. Obok podpisu widać, ile kolumn i wierszy się mieści. Przeciągaj krawędzie miniaturowego panelu, aby zmienić jego rozmiar, albo przeciągnij panel w górę lub w dół, aby przełączać między położeniami **Góra**, **Środek** i **Pełny**.
- **Położenie** przełącza między **Góra**, **Środek** i **Pełny**.
- **Szerokość** i **Wysokość** pokazują rozmiar w punktach na tym ekranie. Lekko przyciągają do połowy rozmiaru, pełnego rozmiaru i rozmiaru początkowego danego położenia.
- **Narożniki** ustawiają zaokrąglenie narożników panelu, od 14 do 34 pkt (na początku 26).

> [!TIP]
> Kliknij dwukrotnie suwak, aby przywrócić jego wartość początkową. Kliknij liczbę obok niego, aby wpisać wartość.

## Tło i krycie

**Tło** decyduje, co prześwituje przez panel:

- **Szkło**: przezroczyste szkło. Biurko prześwituje.
- **Rozmyte** (domyślnie): biurko prześwituje, ale jest rozmyte.
- **Kryjące**: własny kolor motywu. Nic nie prześwituje.

**Krycie** ustawia, w jakim stopniu tło motywu zakrywa szkło albo rozmycie, od 50% do 100% (na początku 80%). Niższe wartości przepuszczają więcej biurka. Przy tle **Kryjące** nie ma czego ustawiać, więc suwak znika.

**Kontrast tekstu** mówi, jak czytelny jest tekst, gdy za panelem jest najtrudniejsze tło: białe za ciemnym motywem, czarne za jasnym. Poniżej 7:1 pojawia się znak ostrzeżenia. Zwiększ **Krycie** albo wybierz **Kryjące**, aby tekst był łatwiejszy do czytania.

Motyw, czcionka i rozmiar tekstu są w Ustawieniach → **Wygląd**: zobacz [Motywy i wygląd](/docs/themes/).

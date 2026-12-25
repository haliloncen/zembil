---
title: Panel
description: Gdzie zjeżdża panel, jak duży jest oraz jak go przesunąć i zmienić jego rozmiar.
section: terminal
order: 1
---

Panel to okno Zembila: tafla szkła, która wysuwa się z góry ekranu razem z twoimi kartami. Unosi się nad pozostałymi oknami, na każdym biurku (Space), także nad aplikacjami na pełnym ekranie.

## Pokazywanie i ukrywanie

- Naciśnij <kbd>F1</kbd> w dowolnej aplikacji. Naciśnij ponownie, aby ukryć panel. Jak użyć innego klawisza: [Klawisz globalny](/docs/global-key/).
- Albo kliknij element Zembila na pasku menu i wybierz **Pokaż Zembil** (**Ukryj Zembil**, gdy panel jest opuszczony). Kliknięcie elementu prawym przyciskiem otwiera klasyczne menu z pozycjami **Pokaż panel** i **Ukryj panel**.

Panel zostaje opuszczony, dopóki go nie ukryjesz. Kliknięcie innej aplikacji go nie ukrywa, a kliknięcie obok panelu trafia do okna pod spodem.

Jeśli wolisz, żeby panel nie zawadzał, gdy przechodzisz do innej pracy, otwórz Ustawienia → **Panel** i wybierz, co ma się z nim dziać **Po przejściu do innej aplikacji**:

- **Zostaw otwarty** (wybrane na początku): panel zostaje tam, gdzie jest.
- **Zostaw widoczną krawędź**: panel odsuwa się na bok ekranu i zostaje tam jego wąski pasek. Kliknij ten pasek albo naciśnij <kbd>F1</kbd>, a panel wróci taki, jakim go zostawiono, i od razu możesz pisać. Na pasku nie da się odczytać niczego z twojego terminalu. Nad aplikacją na pełnym ekranie pasek nie zostaje.
- **Ukryj**: panel znika całkowicie, a <kbd>F1</kbd> przywraca go takim, jakim go zostawiono.

Przy Spotlight, pytaniach o hasło i własnych oknach Zembila panel zostaje na miejscu, nadal też możesz przeciągnąć do niego plik z innej aplikacji. Gdy sam ukryjesz panel, pasek nie zostaje.

Pokazanie panelu nie robi z Zembila aktywnej aplikacji. Panel przejmuje klawiaturę, ale aplikacja, w której pracowałeś, zostaje na wierzchu i zachowuje swój pasek menu.

Gdy zamkniesz ostatnią kartę, panel znika razem z nią. Przy następnym opuszczeniu czeka na ciebie nowa karta.

## Na którym ekranie

Panel zjeżdża na ekranie, na którym jest wskaźnik. Aby przenieść go na inny ekran, ukryj go, przesuń tam wskaźnik i ponownie naciśnij <kbd>F1</kbd>.

Rozmiary są zapamiętywane jako część ekranu, więc to samo ustawienie pasuje zarówno do ekranu laptopa, jak i do dużego monitora.

## Góra, Środek albo Pełny

Panel ma trzy położenia. Każde z nich pamięta swój rozmiar.

| Położenie | Gdzie jest | Rozmiar na początku |
|---|---|---|
| **Góra** | Wisi pod paskiem menu | Pełna szerokość, około dwóch trzecich wysokości |
| **Środek** | Na środku ekranu | 72% szerokości, 70% wysokości |
| **Pełny** | Wypełnia ekran pod paskiem menu | Cały |

Aby przełączyć, kliknij przycisk położenia na górnym pasku panelu (jego podpowiedź to **Położenie i rozmiar**). Otworzą się trzy małe ekrany: kliknij jeden albo przechodź między nimi klawiszami <kbd>←</kbd> i <kbd>→</kbd>. <kbd>Return</kbd> lub <kbd>Esc</kbd> je zamyka. Panel płynnie przesuwa się na nowe miejsce.

Położenie możesz też wybrać w Ustawieniach → **Panel**.

## Ręczne przesuwanie i zmiana rozmiaru

Panel może stać w dowolnym miejscu ekranu i mieć dowolny rozmiar. Przesuń go albo pociągnij za krawędź, a zachowa to miejsce i ten rozmiar, także po ukryciu panelu i po zamknięciu Zembila. Aby wrócić, wybierz **Góra**, **Środek** albo **Pełny**: każde z nich zawsze przywraca własne miejsce i rozmiar panelu, bez względu na to, co zmieniłeś ręcznie.

- **Przesuwanie**: chwyć pustą część górnego paska, obok kart albo tuż pod nimi, i przeciągnij. Środek ekranu lekko przyciąga panel, dzięki czemu łatwo go wyśrodkować. Panel o szerokości całego ekranu przesuwa się tylko w górę i w dół, a w położeniu **Pełny** nie ma miejsca na ruch: najpierw zmniejsz panel.
- **Zmiana rozmiaru**: przeciągnij dowolną krawędź albo róg. Mała kropla szkła pokazuje, gdzie można chwycić. Przesuwa się strona, którą przeciągasz, a przeciwna zostaje na miejscu. Przytrzymaj <kbd>⌥</kbd>, aby przesuwać obie naraz.
- Wysokość zmienia się o całe wiersze tekstu, więc żaden wiersz nie jest ucięty w połowie. Podczas zmiany rozmiaru widać, ile kolumn i wierszy się mieści.
- Najmniejszy panel ma 28% ekranu w każdym kierunku i nigdy mniej niż 40 kolumn × 6 wierszy. Największy zajmuje cały ekran pod paskiem menu, bez Docka, jeśli jest zawsze widoczny.
- Kliknij dwukrotnie górną lub dolną krawędź, aby przełączyć na **Pełny**. Kliknij ją dwukrotnie ponownie, aby przywrócić panel do poprzedniego stanu.

## Ustawienia → Panel

Naciśnij <kbd>⌘</kbd><kbd>,</kbd> i wybierz **Panel**. Wszystko zmienia się od razu na twoich oczach.

![Sekcja Panel w ustawieniach: miniatura ekranu z panelem, wybór Góra, Środek i Pełny, suwaki Szerokość, Wysokość i Narożniki, trzy rodzaje tła i suwak Krycie](/img/docs/pl/settings-panel.webp "Ustawienia → Panel")

- **Położenie i rozmiar** to miniatura twojego ekranu z panelem. Obok podpisu widać, ile kolumn i wierszy się mieści. Przeciągnij miniaturowy panel, aby przesunąć prawdziwy, albo przeciągaj jego krawędzie i rogi, aby zmienić rozmiar.
- **Położenie** ustawia panel w położeniu **Góra**, **Środek** albo **Pełny**. Żadne z nich nie jest wybrane, gdy panel stoi tam, gdzie go ręcznie ustawiłeś.
- **Szerokość** i **Wysokość** pokazują rozmiar w punktach na tym ekranie. Zmieniają też rozmiar wybranego położenia. Lekko przyciągają do połowy rozmiaru, pełnego rozmiaru i rozmiaru początkowego danego położenia.
- **Narożniki** ustawiają zaokrąglenie narożników panelu, od 14 do 34 pkt (na początku 26).
- **Po przejściu do innej aplikacji** (na początku **Zostaw otwarty**): zobacz [Pokazywanie i ukrywanie](#pokazywanie-i-ukrywanie) powyżej.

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

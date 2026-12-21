---
title: Motywy i wygląd
description: Wybierz jeden z 40 motywów, czcionkę i sposób nazywania kart.
section: look
order: 1
---

## Wybór motywu

Otwórz ustawienia (<kbd>⌘</kbd><kbd>,</kbd>, koło zębate po prawej stronie paska kart albo **Ustawienia** w panelu Zembila na pasku menu) i przejdź do sekcji **Wygląd**. Każdy motyw to mały, działający terminal; kliknij jeden, a wszystkie karty od razu go przyjmą. Domyślny jest Wombat.

![Ustawienia → Wygląd: galeria motywów, a pod nią czcionka, jej rozmiar, odstęp wierszy i Tytuł karty](/img/docs/pl/settings-appearance.webp "Ustawienia → Wygląd")

Galeria najpierw pokazuje dwanaście motywów: osiem ciemnych w grupie **Ciemne** i cztery jasne w grupie **Jasne**. **Więcej motywów** pokazuje wszystkie 40, **Mniej motywów** wraca do dwunastu. Jeśli wybrałeś motyw z dalszej części listy, zachowuje on miejsce wśród dwunastu, więc zawsze widzisz swój wybór.

| | Motywy |
|---|---|
| Ciemne, pierwsze osiem | Wombat, Grafit, Nord, Gruvbox Dark, Tokyo Night, Catppuccin Mocha, Rosé Pine, Dracula |
| Ciemne, w Więcej motywów | One Dark, Monokai Pro, GitHub Dark, Solarized Dark, Night Owl, Kanagawa, Everforest, Ayu Dark, Catppuccin Macchiato, Catppuccin Frappé, Rosé Pine Moon, Tokyo Night Storm, Monokai, Ayu Mirage, Material Ocean, SynthWave ’84, Cobalt2, Snazzy, Nightfox, Vesper |
| Jasne, pierwsze cztery | Gün, Kâğıt, Gruvbox Light, Buz |
| Jasne, w Więcej motywów | Catppuccin Latte, GitHub Light, One Light, Solarized Light, Rosé Pine Dawn, Tokyo Night Day, Ayu Light, Everforest Light |

Grafit, Gün, Kâğıt i Buz to własne motywy Zembila; ich nazwy to po turecku grafit, dzień, papier i lód. Pozostałe noszą nazwy nadane przez ich twórców.

## Jasny i ciemny

Motyw decyduje o czymś więcej niż kolory terminalu. Przy jasnym motywie cały panel robi się jasny: pasek kart, menu kart, panel agentów i karta podglądu. Kolor akcentu kontrolek to niebieski z motywu, więc też zmienia się razem z motywem. Wyjątkiem jest panel Zembila na pasku menu: tak jak sam pasek menu podąża za jasnym lub ciemnym wyglądem macOS. Tak samo okno ustawień: jest jasne albo ciemne zgodnie z ustawieniem macOS, a z motywu bierze tylko kolor akcentu kontrolek.

Programy często wypisują uwagi na marginesie bladym kolorem, który w niektórych motywach jest prawie niewidoczny. Zembil rozjaśnia takie kolory tylko na tyle, żeby dało się je przeczytać, a resztę motywu zostawia tak, jak narysował ją twórca.

## Czcionka

W części **Tekst** czcionki przesuwają się pod szklaną soczewką, każda zapisana własnymi literami. Przeciągaj je, przewijaj, używaj strzałek albo kliknij kartę czcionki; czcionka, która zatrzyma się w soczewce, jest tą, której używasz. Lista zawiera czcionki o stałej szerokości zainstalowane na twoim Macu. Zembil odczytuje ją przy pierwszym otwarciu ustawień, więc czcionka zainstalowana później pojawi się po zakończeniu i ponownym otwarciu Zembila.

| Suwak | Zakres | Domyślnie |
|---|---|---|
| **Rozmiar** | od 11 do 20 pkt | 14 pkt |
| **Odstęp wierszy** | od 1,1 do 1,8 rozmiaru czcionki | 1,4 |

Przeciągnij suwak albo kliknij jego liczbę i wpisz wartość. Kliknij dwukrotnie suwak, aby wrócić do wartości domyślnej.

## Tytuł karty

W części **Tytuł karty** wybierasz, jak nazywa się karta, której sam nie nazwałeś. Przykład po prawej stronie podpisu pokazuje wybór na karcie, w której działa `claude`.

| Wybór | Karta pokazuje |
|---|---|
| **Automatycznie** (domyślnie) | Temat sesji agenta albo inny działający w niej program, według jego własnego tytułu lub polecenia; folder, gdy nic nie działa |
| **Folder** | Nazwę folderu |
| **Ścieżka** | Ścieżkę folderu, skracaną od lewej, gdy jest mało miejsca |
| **Program** | Polecenie i folder, np. `pnpm dev · web`; sam folder, gdy nic nie działa |

Gdy dwie karty miałyby ten sam tytuł, Zembil dodaje część ścieżki folderu, żeby je odróżnić. Nazwa, którą sam nadasz karcie, zawsze wygrywa: [Zmiana nazwy karty](/docs/tabs/#zmiana-nazwy-karty).

## Tło i krycie

To, ile biurka prześwituje przez panel, nie jest ustawiane w sekcji **Wygląd**, lecz w Ustawieniach → **Panel**: **Tło** (**Szkło**, **Rozmyte** albo **Kryjące**) i **Krycie**, a pod nimi **Kontrast tekstu**. Zobacz [Tło i krycie](/docs/panel/#tło-i-krycie).

Jasny motyw na ciemnym biurku albo odwrotnie może utrudnić czytanie tekstu, gdy panel dużo przepuszcza. **Kontrast tekstu** wtedy cię ostrzeże.

> [!TIP]
> Jeśli włączysz opcję Zmniejsz przezroczystość w Ustawieniach systemowych → Dostępność → Monitor, panel będzie kryjący niezależnie od tego, co tam wybierzesz.

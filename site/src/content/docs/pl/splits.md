---
title: Podziały i układy
description: Podziel kartę na okienka, przechodź między nimi i wybierz gotowy układ.
section: terminal
order: 3
---

Karta może mieścić kilka terminali obok siebie albo jeden nad drugim. Każdy z nich to **okienko**. Nowe okienko startuje w folderze okienka, w którym byłeś.

![Karta podzielona na trzy okienka: jedno po lewej, dwa jedno nad drugim po prawej](/img/docs/split-layout.webp "Trzy okienka w jednej karcie.")

## Dzielenie

- <kbd>⌘</kbd><kbd>D</kbd> dzieli bieżące okienko w prawo.
- <kbd>⇧</kbd><kbd>⌘</kbd><kbd>D</kbd> dzieli je w dół.
- Przycisk podziału w prawym górnym rogu panelu robi to samo. Kliknij go, aby podzielić w prawo; przytrzymaj <kbd>⌥</kbd>, a zmieni się w **Podziel w dół**.
- Przeciągnij kartę na terminal, aby dołączyć ją do widocznej karty razem z jej podziałami. Zobacz [Przeciąganie i upuszczanie](#przeciąganie-i-upuszczanie) poniżej.

Każde okienko ma co najmniej 20 kolumn i 4 wiersze. Gdy nie ma miejsca na kolejne, Zembil wydaje sygnał dźwiękowy i nic się nie zmienia. Powiększ panel albo najpierw zamknij jakieś okienko.

## Przechodzenie między okienkami

| Klawisze | Co robią |
|---|---|
| <kbd>⌘</kbd><kbd>]</kbd> | Następne okienko |
| <kbd>⌘</kbd><kbd>[</kbd> | Poprzednie okienko |
| <kbd>⌥</kbd><kbd>⌘</kbd> i strzałka | Okienko po tej stronie |

Możesz też kliknąć okienko. Okienko, które ma klawiaturę, pokazuje dyskretny pasek na górze pośrodku.

> [!NOTE]
> Klawisze nawiasów działają według swojego miejsca na klawiaturze, a nie według znaku, który wpisują. Na tureckiej klawiaturze Q są to <kbd>Ü</kbd> i <kbd>Ğ</kbd>, więc <kbd>⌘</kbd><kbd>Ü</kbd> to następne okienko. Ustawienia → **Skróty** pokazują te klawisze tak, jak wyglądają na twojej klawiaturze.

## Zmiana rozmiaru okienek

- Przeciągnij linię między dwoma okienkami. Lekko przyciąga do środka i do innych linii podziału w jednej linii z nią; przytrzymaj <kbd>⌘</kbd> podczas przeciągania, aby to wyłączyć. Naciśnij <kbd>Esc</kbd> w trakcie przeciągania, aby wszystko przywrócić.
- <kbd>⌃</kbd><kbd>⌘</kbd> i strzałka przesuwa krawędź bieżącego okienka.
- Kliknij dwukrotnie linię podziału, aby równo rozdzielić jej wiersz lub kolumnę.
- <kbd>⌃</kbd><kbd>⌘</kbd><kbd>=</kbd> daje każdemu okienku karty tyle samo miejsca.

Gdy okienko osiągnie najmniejszy rozmiar, popycha następne, a gdy przeciągniesz w drugą stronę, wszystko wraca.

## Powiększanie jednego okienka

<kbd>⇧</kbd><kbd>⌘</kbd><kbd>↩</kbd> sprawia, że bieżące okienko wypełnia całą kartę. Naciśnij ponownie, aby przywrócić pozostałe. Gdy okienko jest powiększone, po poruszeniu wskaźnikiem w prawym górnym rogu pojawia się mała mapa układu; kliknij ją, aby wrócić.

Możesz też kliknąć dwukrotnie uchwyt okienka (patrz niżej).

## Uchwyt i znak zamknięcia

Przesuń wskaźnik na górę okienka, pośrodku, a pojawi się mały uchwyt ze znakiem zamknięcia po lewej. Karta z jednym okienkiem nie ma żadnego z nich.

- Kliknij znak zamknięcia, aby zamknąć to okienko.
- Przeciągnij uchwyt, aby przenieść okienko.
- Kliknij dwukrotnie uchwyt, aby powiększyć okienko.

<kbd>⌘</kbd><kbd>W</kbd> zamyka bieżące okienko. Jeśli to ostatnie okienko, zamyka się razem z nim karta. Jeśli działa w nim jeszcze polecenie, Zembil najpierw pyta: naciśnij ponownie <kbd>⌘</kbd><kbd>W</kbd> (albo ponownie kliknij znak zamknięcia) w ciągu kilku sekund, aby i tak je zamknąć.

## Przeciąganie i upuszczanie

Podczas przeciągania szklana płytka pokazuje, gdzie trafi okienko lub karta, a jej etykieta mówi, co się stanie.

**Przeciąganie karty** na terminal:

- Nad połową okienka: **Podziel w lewo**, **Podziel w prawo**, **Podziel w górę** albo **Podziel w dół**.
- Wzdłuż zewnętrznej krawędzi całego układu: **Podziel przy lewej krawędzi**, **Podziel przy prawej krawędzi**, **Podziel na samej górze** albo **Podziel na samym dole**.

Upuszczona karta dołącza do widocznej karty razem ze swoimi okienkami. Gdy podniesiesz widoczną kartę, panel pokazuje kartę, której używałeś przed nią, żebyś mógł upuścić na nią. Jeśli przeciągniesz jedyną kartę na nią samą, zostaje na miejscu, a w miejscu upuszczenia otwiera się nowa powłoka.

**Przeciąganie okienka** za uchwyt:

- Nad połową innego okienka: **Przenieś w lewo**, **Przenieś w prawo**, **Przenieś w górę** albo **Przenieś w dół**.
- Wzdłuż zewnętrznej krawędzi: **Przenieś do lewej krawędzi**, **Przenieś do prawej krawędzi**, **Przenieś na samą górę** albo **Przenieś na sam dół**.
- Nad środkiem innego okienka: **Zamień miejscami**.
- Na rząd kart: okienko staje się osobną kartą. Ostatnie okienko karty nie może jej w ten sposób opuścić.

Przeniesienia, które niczego by nie zmieniły, i podziały bez miejsca nie są proponowane. Upuść gdziekolwiek indziej, a okienko lub karta wróci na swoje miejsce.

## Gotowe układy

Osiem układów jednym ruchem nadaje widocznej karcie stały kształt:

| Klawisze | Układ |
|---|---|
| <kbd>⌥</kbd><kbd>⌘</kbd><kbd>1</kbd> | 2 kolumny |
| <kbd>⌥</kbd><kbd>⌘</kbd><kbd>2</kbd> | 3 kolumny |
| <kbd>⌥</kbd><kbd>⌘</kbd><kbd>3</kbd> | 4 ćwiartki |
| <kbd>⌥</kbd><kbd>⌘</kbd><kbd>4</kbd> | 3 u góry, 3 u dołu |
| <kbd>⌥</kbd><kbd>⌘</kbd><kbd>5</kbd> | Lewa połowa, 2 po prawej |
| <kbd>⌥</kbd><kbd>⌘</kbd><kbd>6</kbd> | Lewa połowa, 3 po prawej |
| <kbd>⌥</kbd><kbd>⌘</kbd><kbd>7</kbd> | Górna połowa, 2 u dołu |
| <kbd>⌥</kbd><kbd>⌘</kbd><kbd>8</kbd> | Górna połowa, 3 u dołu |

Możesz też kliknąć kartę prawym przyciskiem: obrazki z części **Układ** są na dole jej menu. Wskaż jeden, aby zobaczyć jego nazwę i klawisze. Układy, na które w panelu nie ma miejsca, są przygaszone, a ich klawisze dają tylko sygnał dźwiękowy.

Twoje okienka po kolei wypełniają miejsca układu, a puste miejsca dostają nowe powłoki. Jeśli masz więcej okienek niż miejsc, ostatnie miejsce dzielą między sobą pozostałe. Układ to tylko punkt wyjścia: potem możesz jak zwykle przeciągać, dzielić i zamykać.

Gdy przeciągasz kartę albo okienko, pojawia się półka **Gotowe układy**. Upuść na jedno z jej miejsc, aby ułożyć kartę w tym układzie, z przeciąganym elementem właśnie w tym miejscu.

## Zobacz też

- [Karty](/docs/tabs/)
- [Skróty klawiszowe](/docs/shortcuts/)
- [Panel agentów](/docs/agents-dashboard/) otwiera się jako osobne okienko obok twoich powłok.

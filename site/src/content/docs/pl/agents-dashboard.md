---
title: Panel agentów
description: "Zobacz, co zrobili twoi agenci: sesje, tokeny, modele i projekty, dziś albo na przestrzeni czasu."
section: agents
order: 2
---

## Otwieranie panelu

Naciśnij <kbd>⇧</kbd><kbd>⌘</kbd><kbd>A</kbd> albo kliknij przycisk z wykresem po prawej stronie paska kart. W panelu Zembila na pasku menu to kafelek **Agenci**, a w klasycznym menu ikony na pasku menu pozycja **Pokaż agentów**; oba przy okazji opuszczają panel.

Panel agentów otwiera się jako okienko po prawej stronie bieżącej karty, jak podział. Przeciągnij linię podziału, aby dać mu więcej lub mniej miejsca. Zamknij go tym samym klawiszem lub przyciskiem, znakiem zamknięcia okienka albo klawiszami <kbd>⌘</kbd><kbd>W</kbd>, gdy ma fokus.

Za pierwszym razem Zembil wczytuje każdy znaleziony plik sesji i pokazuje postęp („Wczytywanie plików: 120 z 2848”). Potem wczytuje tylko to, co się zmieniło, i to tylko wtedy, gdy widzisz panel agentów, a gdy go nie widzisz, nic.

## Karty

Na górze panelu agentów są jego własne karty: **Podsumowanie**, a potem po jednej dla każdego agenta, który ma sesję z ostatnich 30 dni albo działa teraz. Zembil zna Claude Code, Codex, OpenCode, Gemini CLI i Cursor. Mała kropka na karcie agenta oznacza, że jedna z jego sesji działa właśnie teraz.

Kliknij kartę albo, gdy panel agentów ma fokus, użyj <kbd>←</kbd> i <kbd>→</kbd> (<kbd>Home</kbd> i <kbd>End</kbd> dla pierwszej i ostatniej). Panel agentów otwiera się na karcie wybranej ostatnio.

## Podsumowanie

Podsumowanie zbiera wszystkich agentów razem.

![Karta Podsumowanie w panelu agentów: sumy z dziś, 30 dni i od początku, a pod nimi agenci obok siebie](/img/docs/pl/agents-summary.webp "Podsumowanie")

Na górze tabela zestawia obok siebie **Dziś**, **30 dni** i **Od początku**: **Tokeny**, **Wejście**, **Wyjście**, **Odczyt z cache**, **Zapis do cache**, **Trafienia cache**, **Sesje**, **Czas aktywności** oraz wartość **Szacunkowo**, gdy jest dostępna.

W części **Według agenta** wykres układa tokeny z każdego dnia według agentów, w ich kolorach, a każdy agent dostaje wiersz: swoje tokeny i udział w sumie, sesje, tokeny na sesję, trafienia cache i swoją szacunkową wartość. Przełącznik obok tytułu wybiera, jaki okres porównują wiersze: **Dziś**, **30 dni** (gdzie zaczyna się domyślnie) albo **Od początku**. Kliknij wiersz albo **Szczegóły ›**, aby otworzyć kartę tego agenta.

Niżej są sesje działające teraz, dla każdego agenta, oraz wartość szacunkowa.

## Jeden agent

Karta agenta pokazuje te same liczby tylko dla tego agenta.

![Karta Claude Code w panelu agentów: tokeny z dziś, trafienia cache, sesje działające teraz i ostatnie 30 dni](/img/docs/pl/agents-claude.webp "Karta Claude Code")

- Trzy kafelki: **Tokeny dzisiaj** (pod spodem świeże wejście i wyjście), **Trafienia cache** (z tym, co dziś zapisano do cache) i **Działa teraz** (z liczbą dzisiejszych sesji).
- Ta sama tabela **Dziś**, **30 dni** i **Od początku**.
- **Ostatnie 30 dni**: słupek dla każdego dnia, dzisiejszy podpisany **Dziś**, jeśli słowo się mieści. Pod spodem **Nowe** pokazuje we własnej skali tylko świeże wejście i wyjście, czyli tokeny, które nie pochodziły z cache. Stanowią niewielką część sumy i na pierwszym wykresie byłyby ledwo widoczne.
- **Działające sesje**: każda z folderem, czasem od rozpoczęcia, modelem i dzisiejszymi tokenami.
- **Modele** i **Projekty**: tokeny według modelu i według folderu projektu.
- **Najdłuższe sesje**: trzy sesje z ostatnich 30 dni z najdłuższym czasem aktywności. Każda pokazuje swój czas aktywności i to, jak długo trwała od początku do końca.
- Wartość szacunkowa.

Twoich zapisanych kont Claude nie ma w panelu agentów: ich karty są w Ustawieniach → **Konta Claude**. Zobacz [Konta Claude](/docs/claude-accounts/).

Karta Cursora jest krótsza. Cursor nie zapisuje w swoich plikach liczby tokenów, więc jego karta o tym informuje i pokazuje sesje, ich czas aktywności i te działające teraz, bez tokenów i bez wartości szacunkowej.

## Dziś, 30 dni i Od początku

- **Dziś** to dzisiejszy dzień według zegara twojego Maca, od północy.
- **30 dni** to dziś i 29 poprzednich dni, czyli dni z wykresu.
- **Od początku** to każda sesja w plikach, które Zembil wczytał, łącznie z plikami Claude Code, których już nie ma (patrz niżej).

Sesja liczy się w danym okresie, gdy ma w nim odpowiedź. **Czas aktywności** sumuje dla każdej sesji godziny, w których jej model odpowiadał, ale nigdy więcej niż czas od pierwszej do ostatniej odpowiedzi sesji. Dwóch agentów pracujących w tej samej godzinie liczy się jako dwie godziny.

## Jak liczone są tokeny

Każda odpowiedź modelu niesie cztery liczby, a Zembil je sumuje:

| | Co to jest |
|---|---|
| **Wejście** | To, co zostało wysłane do modelu na świeżo, nie z cache |
| **Wyjście** | To, co napisał model |
| **Zapis do cache** | Wejście, które model zapisał w swoim cache promptów |
| **Odczyt z cache** | Wejście, które model odczytał z powrotem z cache, co kosztuje znacznie mniej |

**Tokeny** to suma tych czterech. **Trafienia cache** to udział całego wejścia, który pochodził z cache.

Każda odpowiedź liczy się raz. Claude Code zapisuje odpowiedź w swoim pliku raz dla każdej jej części (tekst, wywołanie narzędzia, kolejne wywołanie narzędzia), w każdym wierszu z tymi samymi liczbami; Zembil liczy odpowiedź, a nie wiersze. Wiersze, które Claude Code kopiuje do rozgałęzionej sesji, nie są liczone ponownie; podobnie suma, którą subagent raportuje rodzicowi, bo liczony jest własny plik subagenta. Subagenci i agenci workflow mają własne pliki i są liczeni.

W przypadku Codex, który wlicza część z cache do wejścia, Zembil wyjmuje tę część, żeby cztery liczby znaczyły to samo dla każdego agenta.

## Dlaczego liczby różnią się od statystyk samego Claude Code

Karta Stats w `/usage` Claude Code i panel agentów Zembila liczą inaczej, więc ich sumy rzadko się zgadzają. Zembil czyta pliki sesji na twoim Macu i liczy każdą odpowiedź raz. Statystyki Claude Code:

- **Liczą każdą odpowiedź kilka razy.** Dodają każdy wiersz, w którym zapisano odpowiedź, po jednym na część. Tam, gdzie to zmierzono, wychodziło około 2,3 razy więcej niż rzeczywista liczba odpowiedzi.
- **Pomijają agentów workflow.** Zembil ich liczy.
- **Zachowują dni, których pliki zniknęły.** Claude Code usuwa pliki sesji po 30 dniach, chyba że zmienisz jego ustawienie `cleanupPeriodDays`, a ich sumy zachowuje w statystykach. Zembil zachowuje liczby z każdego wczytanego pliku Claude Code, więc jego **Od początku** nie maleje, gdy pliki znikają. Nie może jednak policzyć plików usuniętych, zanim je w ogóle wczytał, więc może brakować dni sprzed instalacji Zembila.

## Wartość szacunkowa

Wartość szacunkowa to koszt tokenów według cen katalogowych API danych modeli, z tabeli cen, której data jest podana w notatce pod spodem („Ceny katalogowe API z dnia 3 lis 2026”). Zapis do cache jest wyceniany na 1,25 ceny wejścia, gdy jest przechowywany przez 5 minut, i na 2 ceny wejścia, gdy jest przechowywany przez godzinę.

To nie jest twój rachunek. Subskrypcje, takie jak Claude Pro czy Max, są rozliczane inaczej, a ceny się zmieniają. Tabela zawiera tylko modele Claude: tokeny innych modeli są liczone, a notatka podaje, ile z nich nie ma znanej ceny.

## Co czyta Zembil

Zembil czyta własne pliki agentów w ich zwykłych miejscach i nic poza tym:

| Agent | Pliki |
|---|---|
| Claude Code | `~/.claude/projects` |
| Codex | `~/.codex/sessions` |
| OpenCode | `~/.local/share/opencode` |
| Gemini CLI | `~/.gemini/tmp` |
| Cursor | `~/.cursor/chats` |

Zembil pobiera z nich tylko liczby, czasy, nazwy modeli, identyfikatory sesji i nazwy folderów. Nigdy nie przechowuje ani nie pokazuje treści twoich wiadomości, a projekt jest pokazywany wyłącznie po nazwie folderu. Sesje przechowywane gdzie indziej, np. profil Claude Code w innym folderze (`CLAUDE_CONFIG_DIR`), nie są liczone.

Zembil przechowuje swój indeks tych liczb w `~/Library/Application Support/Zembil/agents-index.plist`, żeby nie wczytywać wszystkiego od nowa przy każdym uruchomieniu. Więcej w sekcji [Prywatność](/docs/privacy/).

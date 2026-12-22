---
title: Karty
description: Otwieraj, przenoś, nazywaj i zamykaj karty oraz sprawdzaj, co działa w każdej z nich.
section: terminal
order: 2
---

## Otwieranie karty

Naciśnij <kbd>⌘</kbd><kbd>T</kbd> albo kliknij **+** obok kart. Pozycja **Nowa karta** jest też w menu karty (prawy przycisk) i w panelu Zembila na pasku menu, który przy okazji pokazuje Zembila.

Nowa karta otwiera się zaraz za kartą, w której jesteś, w tym samym folderze co jej powłoka. Gdy Zembil nie zna tego folderu, karta startuje w twoim folderze domowym.

![Pasek z sześcioma kartami; każda ma mały znak tego, co w niej działa, np. agent, edytor albo obracający się pierścień podczas testów](/img/docs/tabs-strip.webp "Każda karta pokazuje, co w niej działa.")

## Przechodzenie między kartami

| Klawisze | Karta |
|---|---|
| <kbd>⌘</kbd><kbd>1</kbd> … <kbd>⌘</kbd><kbd>9</kbd> | Od pierwszej do dziewiątej karty |
| <kbd>⌃</kbd><kbd>⇥</kbd> lub <kbd>⇧</kbd><kbd>⌘</kbd><kbd>]</kbd> | Następna karta |
| <kbd>⌃</kbd><kbd>⇧</kbd><kbd>⇥</kbd> lub <kbd>⇧</kbd><kbd>⌘</kbd><kbd>[</kbd> | Poprzednia karta |

Przechodzenie do następnej i poprzedniej karty działa w kółko: po ostatniej karcie przychodzi pierwsza.

Im więcej kart otworzysz, tym są węższe. Gdy zrobiłyby się za wąskie, pasek kart zaczyna się przewijać. Przewijaj go kółkiem myszy albo gładzikiem; krawędzie zanikają tam, gdzie czekają kolejne karty. Pojawia się przycisk z liczbą kart: otwiera **Wszystkie karty**, listę wszystkich kart pogrupowanych według tego, co robią (**Czeka na Ciebie**, **Działa**, **Gotowe** i **Inne**). Przycisk dostaje znaczek, gdy niewidoczna karta czeka na ciebie albo zakończyła się błędem.

Panel Zembila na pasku menu też pokazuje twoje karty. Kliknij jedną, aby pokazać Zembila na tej karcie.

## Zmiana kolejności i wyciąganie kart

Przeciągnij kartę wzdłuż paska, aby ją przenieść; pozostałe karty się rozsuwają. Naciśnij <kbd>Esc</kbd> podczas przeciągania, aby odłożyć ją z powrotem.

Przeciągnij kartę w dół, poza pasek, a zamieni się w mały żeton podążający za wskaźnikiem. Upuść go na terminal, aby dołączyć do widocznej karty jako podział: [Podziały i układy](/docs/splits/). Jedynej karty nie można wyciągnąć.

## Zmiana nazwy karty

Kliknij dwukrotnie tytuł karty albo kliknij kartę prawym przyciskiem i wybierz **Zmień nazwę…**. Wpisz nazwę i naciśnij <kbd>Return</kbd>; <kbd>Tab</kbd> albo kliknięcie gdzie indziej też ją zachowuje. <kbd>Esc</kbd> zostawia stary tytuł.

Nazwa zostaje, dopóki nie zamkniesz karty, i używają jej też notch, lista **Wszystkie karty** oraz panel na pasku menu. Aby wrócić do tytułu automatycznego, wyczyść nazwę albo wybierz **Przywróć nazwę automatyczną** w menu karty.

Co pokazuje tytuł automatyczny (program, folder, ścieżkę), zależy od ciebie: [Tytuł karty](/docs/themes/#tytuł-karty).

## Co pokazuje karta

Po lewej stronie każdej karty jest mały znak:

- **Znak narzędzia**, gdy działa w niej narzędzie znane Zembilowi: Claude Code, Codex, npm, cargo, docker, kubectl, ssh, git, vim i wiele innych. Zobacz [Claude Code i inni agenci](/docs/ai-agents/).
- **Pierścień**, gdy program raportuje postęp (pierścień się wypełnia) albo gdy agent, np. Claude Code, pracuje (pierścień się obraca).
- **Znak zapytania**, gdy program czeka na ciebie, np. agent prosi o zgodę. Po prawej stronie karty widnieje słowo „czeka”.
- **Ptaszek** albo **krzyżyk**, gdy tura agenta lub polecenie zakończyły się dobrze albo błędem, a ty nie patrzyłeś na kartę. Polecenie liczy się tylko wtedy, gdy trwało co najmniej **Minimalny czas** (Ustawienia → **Wycięcie**, 10 sekund, jeśli tego nie zmienisz). Znak znika, gdy otworzysz kartę.

Kropka po prawej oznacza, że program zadzwonił dzwonkiem albo wysłał powiadomienie, gdy nie patrzyłeś na kartę. Karta z podziałem ma obok tytułu mały znak okienek, a jej znaki mówią w imieniu najpilniejszego okienka: najpierw tego, które czeka na ciebie, potem tego, które zakończyło się błędem, a potem tego, które pracuje.

Zatrzymaj wskaźnik nad kartą, aby zobaczyć cały tytuł, folder i działające w niej polecenie. Gdy w karcie działa agent, pierwszy wiersz podaje też jego nazwę.

## Zasoby

Mała tarcza na karcie pokazuje, jak mocno pracują jej programy. Zatrzymaj wskaźnik nad tarczą albo kliknij kartę prawym przyciskiem i wybierz **Zasoby…**, a otworzy się karta z informacjami:

- CPU z ostatniej minuty jako wykres i bieżąca wartość dużymi cyframi (**Bezczynny**, gdy nic nie pracuje);
- pamięć, ta sama wartość, którą pokazuje Monitor aktywności;
- GPU, gdy karta z niego korzysta;
- liczba procesów, działające polecenie i od kiedy działa oraz procesy, które zużywają najwięcej;
- po jednym wierszu na okienko, gdy karta ma podział.

![Karta zasobów: CPU z ostatniej minuty, pamięć, procesy i najbardziej zajęte z nich](/img/docs/pl/resources-card.webp "Zasoby…")

Karta zasobów zamyka się, gdy wskaźnik ją opuści. Kliknij tarczę, aby została otwarta; kliknij poza nią, kliknij ponownie tarczę albo naciśnij <kbd>Esc</kbd>, aby ją zamknąć.

Tarcza zwykle jest widoczna na karcie, w której jesteś, i na karcie pod wskaźnikiem. Karta, której programy przez 10 sekund zużywają mniej więcej cały rdzeń CPU albo ponad 4 GB pamięci, dostaje bursztynową tarczę, niezależnie od miejsca na pasku. Tarcza znów robi się szara, gdy przez 5 sekund zużycie zostaje poniżej 0,7 rdzenia i 3,2 GB. Na wąskich kartach tarcza pojawia się tylko wtedy, gdy jest bursztynowa, a na bardzo wąskich wcale; wtedy otwórz kartę zasobów z menu karty.

Zembil mierzy tylko wtedy, gdy widzisz panel: co 5 sekund, a gdy karta zasobów jest otwarta, co sekundę. Procesów działających jako administrator (`sudo`) nie da się zmierzyć; karta zasobów podaje, ile ich jest. Nie ma w niej przycisku zatrzymującego proces.

## Zamykanie kart

| Klawisze | Co się zamyka |
|---|---|
| <kbd>⌘</kbd><kbd>W</kbd> | Okienko, w którym jesteś; przy ostatnim okienku cała karta |
| <kbd>⌥</kbd><kbd>⌘</kbd><kbd>W</kbd> | Wszystkie inne karty |
| <kbd>⌃</kbd><kbd>⌘</kbd><kbd>W</kbd> | Karty po prawej |
| <kbd>⌃</kbd><kbd>⌥</kbd><kbd>⌘</kbd><kbd>W</kbd> | Karty po lewej |
| <kbd>⇧</kbd><kbd>⌘</kbd><kbd>W</kbd> | Wszystkie karty |

Możesz też kliknąć **✕**, które pojawia się na karcie pod wskaźnikiem, kliknąć kartę środkowym przyciskiem myszy albo użyć menu karty: **Zamknij kartę**, **Zamknij inne karty**, **Zamknij karty po prawej**, **Zamknij karty po lewej** i **Zamknij wszystkie karty**.

Jeśli w tym, co zamykasz, nadal działa polecenie, nic się jeszcze nie zamyka. Krótka notatka podaje nazwę polecenia, np. „„npm run dev” działa. Aby je zamknąć, naciśnij ponownie ⌘W.”. Powtórz to samo w ciągu kilku sekund, aby i tak zamknąć.

Gdy zamkniesz ostatnią kartę, panel się chowa, a przy następnym razie czeka na ciebie nowa karta.

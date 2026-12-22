---
title: Claude Code i inni agenci
description: Jak Zembil widzi Claude Code i innych agentów programistycznych i daje ci znać, kiedy cię potrzebują.
section: agents
order: 1
---

Uruchom Claude Code, Codex albo innego agenta programistycznego w karcie Zembila, ukryj panel i zajmij się czymś innym. Karta, notch i pasek menu powiedzą ci, kiedy agent pracuje, kiedy skończył i kiedy cię potrzebuje.

## Bez konfiguracji

W agencie nie trzeba niczego instalować ani konfigurować. Zembil rozpoznaje agenta po tym, co i tak widzi w karcie:

- po wpisanym poleceniu, także przez `npx` albo `pnpm dlx`;
- po programie działającym w karcie, gdy uruchomił go alias albo funkcja powłoki;
- po tytule okna, który ustawia agent.

To, co robi agent, Zembil odczytuje z postępu i powiadomień, które agent wysyła do terminalu, oraz ze znaków w jego tytule. Claude Code dodatkowo zgłasza swój stan bezpośrednio Zembilowi: pyta terminal, czy rozumie takie zgłoszenia, a Zembil odpowiada, że tak.

Gdy Zembil sprawdza program działający w karcie, odczytuje tylko jego nazwę i pierwsze dwa argumenty. Tekst pochodzący od agenta, np. pytanie, jest pokazywany jako zwykły tekst.

## Jacy agenci

Zembil zna Claude Code, Codex, OpenCode, Cursor Agent, Gemini CLI, Aider, Copilot CLI, Amp i Crush. Każdy dostaje mały znak na swojej karcie. Claude Code, Codex, OpenCode, Cursor i Gemini CLI mają własne znaki; pozostali dzielą wspólny znak agentów.

![Znaki Claude Code, Codex, Gemini CLI, OpenCode i Cursor, jasne na ciemnym tle](/img/docs/tool-marks.webp "Znaki to własne rysunki Zembila, a nie logo twórców.")

Zembil zna też codzienne narzędzia i daje im znaki: npm, pnpm, yarn, bun, deno, make, cargo, go, swift, gradle, pytest, vitest i jest; docker, docker compose, podman, kubectl, helm, k9s i terraform; git, lazygit i tig; ssh i mosh; vim, nvim, helix, nano, emacs, less, htop, btop i top.

## Co widzisz

Agent jest zawsze w jednym z tych stanów:

| Stan | Co mówi Zembil | Na karcie |
|---|---|---|
| Pracuje | Claude Code pracuje | Światełko krążące po pierścieniu |
| Czeka na ciebie | Claude Code czeka na zgodę, ma pytanie, czeka na zalogowanie albo czeka na Ciebie | Znak zapytania i słowo **czeka** |
| Gotowe | Claude Code skończył | Ptaszek |
| Błąd | Claude Code zgłosił błąd | Krzyżyk |
| Gotowy | Claude Code jest gotowy (otwarty, czeka na twoje następne polecenie) | Znak agenta |

Stan widzisz w trzech miejscach:

- **Na karcie.** Gdy tytuł karty jest ustawiony na **Automatycznie** (Ustawienia → **Wygląd**), karta pokazuje obok znaku agenta, czego dotyczy sesja, np. „Fix the login form”. Claude Code sam znajduje ten temat w rozmowie; jeśli nadasz sesji nazwę poleceniem `/rename`, zajmie ona jego miejsce. Dopóki nie ma tematu, na karcie widnieje „Claude Code”.
- **W notchu**, gdy panel jest ukryty. Wyspa pokazuje znak agenta i to, co robi. Wskaż wyspę, aby zobaczyć każdą kartę, w której coś się dzieje. Więcej w [Notch i maskotki](/docs/notch/).
- **Na pasku menu.** Element Zembila na pasku menu przyjmuje znak karty, która najbardziej cię potrzebuje. Kliknij go, aby zobaczyć każdą kartę z jej stanem obok, np. **działa**, **czeka na Ciebie** albo **gotowe**.

## Gdy agent cię potrzebuje

Gdy agent prosi o zgodę albo zadaje ci pytanie, a panel jest ukryty:

1. Wyspa otwiera kartę: znak agenta, na co czeka, i jego pytanie, jeśli agent je wysłał.
2. Zembil odtwarza dźwięk **Czeka na Ciebie**, chyba że go wyłączyłeś. Zobacz [Dźwięki](/docs/sounds/).
3. Kliknij **Otwórz kartę** na karcie wyspy. Panel zjedzie na tej karcie, z okienkiem agenta gotowym na twoją odpowiedź.

Karta zostaje otwarta przez czas ustawiony w opcji **Czas otwarcia** (Ustawienia → **Wycięcie**, na początku 5 sekund) oraz dopóki wskaźnik jest nad nią, a potem chowa się w notchu. Gdy **Czas otwarcia** jest ustawiony na **Wył.**, żadna karta nie otwiera się sama. Pytanie zawsze dociera do notcha, nawet gdy agent pracował krócej niż **Minimalny czas** (patrz niżej).

Odpowiadasz w samej karcie, tak jak bez Zembila.

> [!NOTE]
> Niektórzy agenci pytają tylko dzwonkiem terminalu albo na swoim własnym ekranie. Zembil nie potrafi odczytać takich pytań, więc ich karta nie przechodzi w stan **czeka**.

## Inne długie polecenia

Kompilacje, testy i wdrożenia dostają taką samą opiekę. Powłoka Zembila mówi mu, kiedy każde polecenie się zaczyna i kończy.

- Gdy polecenie działa, jego karta pokazuje obracający się pierścień. Program, który raportuje postęp, zamiast tego stopniowo wypełnia pierścień.
- Gdy kończy się polecenie, które trwało dłuższą chwilę, wyspa pokazuje, czy zakończyło się dobrze, czy błędem, i ile trwało.
- W przypadku testów Zembil liczy wyniki na podstawie wyjścia samego przebiegu, np. „214 passed” albo „3 failed”. Działa to z jest, vitest, pytest, cargo, go, deno, bun, mocha, XCTest, Swift Testing i gradle. Przebieg z nieudanymi testami liczy się jako błąd, nawet jeśli polecenie zakończyło się bez błędu.

Polecenia krótsze niż **Minimalny czas** (Ustawienia → **Wycięcie**, na początku 10 sekund) nigdy nie docierają do notcha, więc szybkie `ls` nie robi hałasu. Ustaw 0, aby widzieć każde polecenie.

Aby zobaczyć, ile tokenów zużyli twoi agenci, otwórz [Panel agentów](/docs/agents-dashboard/).

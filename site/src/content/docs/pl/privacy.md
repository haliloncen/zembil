---
title: Prywatność
description: Co Zembil odczytuje, co przechowuje i co opuszcza twojego Maca.
section: help
order: 1
---

Zembil to terminal, więc widzi, co wpisujesz i co wypisują twoje polecenia. To zostaje na twoim Macu. Ta strona wymienia wszystko, co Zembil odczytuje, przechowuje i wysyła.

## Bez śledzenia

Zembil nie ma analityki, telemetrii, wysyłania raportów o awariach, reklam ani rejestracji. Nie liczy, jak go używasz, i nigdzie nie wysyła tego, co dzieje się w twoim terminalu.

## Bez specjalnych uprawnień

Zembil nie prosi o dostęp do Dostępności, Monitorowania wprowadzania ani Nagrywania ekranu. [Klawisz globalny](/docs/global-key/) działa bez nich.

Polecenia uruchamiane w Zembilu działają jako część Zembila. Dlatego gdy polecenie chce dostępu do folderu Biurko, Dokumenty lub Pobrane, do dysku sieciowego lub wymiennego, do sieci lokalnej, kamery, mikrofonu albo innej aplikacji, macOS pyta w imieniu Zembila, np. „Polecenie uruchomione w terminalu chce uzyskać dostęp do folderu Biurko.”. To, na co tam zezwolisz, dotyczy poleceń uruchamianych w Zembilu.

## Co idzie przez sieć

Tylko trzy rzeczy, a dwie ostatnie tylko wtedy, gdy sam o nie poprosisz.

**Uaktualnienia.** Raz dziennie Zembil pyta `zembil.halil.works`, czy jest nowsza wersja. Zapytanie mówi serwerowi, jaką wersję Zembila masz; opcjonalny profil systemu, który może wysyłać mechanizm uaktualnień (Sparkle), jest wyłączony. Nowa wersja jest pobierana z wydań Zembila na GitHubie, a Zembil sprawdza jej podpis, zanim ją rozpakuje. Możesz instalować uaktualnienia samodzielnie: zobacz [Uaktualnienia](/docs/updates/).

**Konta Claude**, tylko gdy je włączysz w Ustawieniach → **Konta Claude**. Zembil pyta wtedy Anthropic, używając własnego logowania każdego zapisanego konta:

- `api.anthropic.com` o limity użycia i plan każdego konta,
- `platform.claude.com`, aby odnowić logowanie zapisanego konta, które nie jest w użyciu, gdy odczytywane jest jego użycie albo zanim Zembil na nie przełączy.

Zembil nigdy nie odnawia logowania, którego używa Claude Code; Claude Code robi to sam. Gdy konta Claude są wyłączone, Zembil nie odczytuje żadnego logowania i nic nie wysyła do Anthropic. Zobacz [Konta Claude](/docs/claude-accounts/).

**Strony internetowe i pliki Markdown w karcie podglądu**, dopiero gdy klikniesz **Wczytaj**. Plik HTML lub Markdown otwarty w [karcie podglądu](/docs/preview-card/) nie może sam połączyć się z internetem. Gdy się do niego odwołuje, karta o tym mówi, a **Wczytaj** pozwala tej jednej stronie pobierać to, o co prosi, dopóki nie zamkniesz karty; plik Markdown pobiera tylko swoje obrazki.

Wszystko inne, co widzisz w Zembilu, np. notch, panel agentów i reszta karty podglądu, powstaje na twoim Macu.

## Co Zembil odczytuje na twoim Macu

- **To, co działa w terminalu**, żeby to pokazać i wiedzieć, co robi karta: tekst, działające polecenie, jego folder i moment zakończenia. Zembil uruchamia zsh z własną małą integracją, która to zgłasza; twoje pliki zsh są odczytywane jak zwykle i nie są zmieniane. Nic z tego nie trafia do logów. Na dysku jest zapisywane tylko po to, by następnym razem przywrócić twoje karty: zobacz niżej „Twoje karty i to, co pokazywały”.
- **Pliki sesji agentów**, na potrzeby [panelu agentów](/docs/agents-dashboard/), i tylko wtedy, gdy panel agentów jest na ekranie: Claude Code (`~/.claude/projects`), Codex (`~/.codex/sessions`), OpenCode (`~/.local/share/opencode`), Gemini CLI (`~/.gemini/tmp`) i Cursor Agent (`~/.cursor/chats`). Zembil wyciąga z nich tylko liczby: tokeny, czasy, nazwy modeli, identyfikatory sesji i foldery projektów. Pomija treść twoich rozmów: nigdy nie jest dekodowana, przechowywana ani pokazywana.
- **Lista działających procesów**, żeby pokazać, które sesje agentów działają teraz i ile zużywają polecenia karty (CPU, pamięć).
- **Pliki i foldery widoczne w terminalu**, gdy je wskażesz: czy istnieją i jakiego są rodzaju, a na potrzeby listy <kbd>⌘</kbd><kbd>Y</kbd> także kiedy ostatnio się zmieniły i najwyżej ich pierwsze 8 KB, żeby odróżnić tekst od innych plików. Reszta pliku jest odczytywana tylko wtedy, gdy otworzysz go w [karcie podglądu](/docs/preview-card/), a przy stronie internetowej lub pliku Markdown także to, z czego korzysta: pliki w folderze strony albo obrazki, do których odwołuje się tekst. Zobacz [Inteligentne ścieżki i łącza](/docs/smart-paths/).
- **Przy włączonych kontach Claude**: logowanie Claude Code w twoim pęku kluczy (albo w `~/.claude/.credentials.json`, jeśli Claude Code przechowuje je tam) oraz konto, na które jest zalogowany, w `~/.claude.json`, żeby zapisywać konta, a przy przełączeniu lub nowym logowaniu je zmieniać.

## Twój schowek

To, co kopiujesz samodzielnie, zaznaczając tekst lub przez <kbd>⌘</kbd><kbd>C</kbd>, trafia do schowka od razu. Program w terminalu może tylko o to poprosić, także program na innym komputerze przez ssh, jak robią to vim, tmux i Claude Code: Zembil pokazuje tekst z pytaniem **Skopiować ten tekst?** i nic nie zostaje skopiowane, dopóki nie klikniesz **Kopiuj**. Żaden program nie może odczytać twojego schowka przez Zembil.

## Co Zembil przechowuje

| Co | Gdzie |
|---|---|
| Twoje ustawienia | `~/Library/Preferences/works.halil.zembil.plist` |
| Przy włączonej opcji **Przywracaj karty po otwarciu Zembil** (na początku jest włączona): twoje karty oraz, od zakończenia Zembila do jego ponownego otwarcia, tekst, który pokazywały. Więcej niżej | `~/Library/Application Support/Zembil/Session` |
| Indeks panelu agentów: jak daleko odczytano każdy plik agenta i jego liczby, nigdy tekst | `~/Library/Application Support/Zembil/agents-index.plist` |
| Przy włączonych kontach Claude: nazwy, adresy e-mail, identyfikatory konta i jego organizacji w Anthropic, nazwa organizacji, plany, odczyty użycia, terminy wygaśnięcia logowań i kolejność kont. Po nowym logowaniu także krótki, jednokierunkowy znacznik logowania, które Claude Code miał wcześniej; nie da się z niego odtworzyć żadnego logowania. Nigdy samo logowanie | `~/Library/Application Support/Zembil/accounts.json` |
| Przy włączonych kontach Claude: historia kont (przełączenia z godziną, powodem i procentami), nigdy logowanie | `~/Library/Application Support/Zembil/accounts-history.json` |
| Przy włączonych kontach Claude: logowania twoich zapisanych kont oraz kopie znalezionych przez Zembila logowań, które nie należały do żadnego zapisanego konta | Twój pęk kluczy logowania, po jednym elemencie na logowanie pod `works.halil.zembil.accounts` |
| Kliknięcia ikon na pasku menu, by znajdować problemy z paskiem menu: czasy, miejsca na ekranie i decyzje Zembila, nigdy tytuł karty, ścieżka, konto ani wpisany tekst | `~/Library/Logs/Zembil/menubar.log`, najwyżej 64 KB i jeden starszy plik |
| Kopia obrazka, który przeciągasz do terminalu z innej aplikacji, np. z przeglądarki, żeby program w terminalu mógł go otworzyć | `ghostty-paste` w twoim folderze tymczasowym; kopie starsze niż jeden dzień znikają, gdy następnym razem przeciągniesz obrazek |
| Pobrane uaktualnienia do czasu ich instalacji | `~/Library/Caches/works.halil.zembil` |
| Pusty plik, który nie pozwala uruchomić drugiej kopii Zembila | `~/Library/Application Support/Zembil/running.lock` |

macOS może też przechowywać małą pamięć podręczną sieci dla sprawdzania uaktualnień w `~/Library/HTTPStorages/works.halil.zembil`. Zembil zapisuje w dzienniku systemowym macOS kilka wierszy o sobie, np. kiedy się uruchamia i jaki klawisz globalny zajął, nigdy to, co dzieje się w powłoce.

### Twoje karty i to, co pokazywały

Opcja **Przywracaj karty po otwarciu Zembil** w Ustawieniach → **Ogólne** jest na początku włączona. Gdy jest włączona, Zembil przechowuje w `~/Library/Application Support/Zembil/Session`:

- **Twoje karty**: ich kolejność i podziały, folder każdego okienka, nazwy nadane kartom oraz informację, w których okienkach działał Claude Code. Zembil zapisuje to chwilę po każdej zmianie i przy zakończeniu działania.
- **To, co pokazywały okienka**: przy zakończeniu działania Zembila tekst każdego okienka, z kolorami i z tym, do czego można było przewinąć wstecz. To najwyżej ostatnie 10 000 wierszy (4 MB) okienka i 32 MB łącznie. Ekran programu pełnoekranowego, np. vim, jest pomijany.

W tym tekście może być wszystko, co wypisały twoje polecenia, także hasło lub klucz. Pliki nie są zaszyfrowane, ale może je czytać tylko twoje konto użytkownika, a folder nie trafia do kopii zapasowych Time Machine.

Przy następnym otwarciu Zembil znów pokazuje tekst i usuwa te pliki. Lista kart zostaje, dopóki opcja jest włączona.

Jeśli nie chcesz, by cokolwiek z tego było przechowywane, wyłącz tę opcję: Zembil od razu usunie karty i tekst. Ten sam przełącznik jest w pytaniu, które Zembil zadaje, gdy kończysz jego działanie, a polecenia jeszcze pracują.

Jak usunąć wszystko, co Zembil przechowuje: zobacz [Odinstalowanie](/docs/uninstall/).

## Ta witryna

Ta witryna nie ma ciasteczek, skryptów śledzących ani czcionek internetowych i nie wczytuje niczego z innych serwerów. Tam, gdzie witryna pokazuje wideo, odtwarzacz YouTube wczytuje się z `youtube-nocookie.com` dopiero wtedy, gdy naciśniesz Odtwórz.

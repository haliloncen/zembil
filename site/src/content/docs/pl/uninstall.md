---
title: Odinstalowanie
description: Usuń Zembila i, jeśli chcesz, wszystko, co przechowywał.
section: help
order: 3
---

## Zakończ Zembila

Kliknij ikonę Zembila na pasku menu i wybierz **Zakończ** na dole panelu albo naciśnij <kbd>⌘</kbd><kbd>Q</kbd>, gdy ten panel jest otwarty. Możesz też kliknąć ikonę prawym przyciskiem lub z klawiszem Control i wybrać **Zakończ Zembil**.

Zembil nie ma menu aplikacji, więc <kbd>⌘</kbd><kbd>Q</kbd> w panelu terminalu go nie kończy.

Jeśli w twoich kartach nadal działają polecenia, Zembil najpierw pyta, bo zakończenie je zatrzyma. Wybierz **Zakończ mimo to** albo **Anuluj**, aby pozwolić im się skończyć.

## Wyłącz otwieranie po zalogowaniu

Jeśli włączyłeś **Otwórz po zalogowaniu**, wyłącz to w Ustawieniach → **Ogólne**, zanim usuniesz aplikację. Jeśli aplikacji już nie ma, otwórz Ustawienia systemowe → Ogólne → Rzeczy otwierane po zalogowaniu i rozszerzenia i usuń tam Zembila. Przycisk **Otwórz rzeczy otwierane po zalogowaniu…** w ustawieniach Zembila otwiera to samo miejsce.

## Usuń aplikację

Przeciągnij Zembila z folderu Programy do Kosza.

Jeśli zainstalowałeś go przez Homebrew, uruchom zamiast tego:

```sh
brew uninstall --cask zembil
```

W obu przypadkach twoje ustawienia, indeks panelu agentów i zapisane konta Claude zostają na Macu, więc Zembil znów je przejmie, jeśli zainstalujesz go później.

## Usuń wszystko, co przechowywał Zembil

Homebrew może też usunąć dane Zembila:

```sh
brew uninstall --cask --zap zembil
```

To przenosi do Kosza:

| Gdzie | Co |
|---|---|
| `~/Library/Application Support/Zembil` | Indeks panelu agentów oraz nazwy, adresy e-mail i ustawienia zapisanych kont Claude (bez logowań) |
| `~/Library/Preferences/<bundle id>.plist` | Twoje ustawienia |
| `~/Library/Caches/<bundle id>` i `~/Library/HTTPStorages/<bundle id>` | Pobrane uaktualnienia i to, co przechowuje sprawdzanie uaktualnień |

`<bundle id>` to identyfikator Zembila. To polecenie go pokazuje (jeśli już przeniosłeś Zembila do Kosza, wpisz `~/.Trash/Zembil.app` zamiast `/Applications/Zembil.app`):

```sh
plutil -extract CFBundleIdentifier raw /Applications/Zembil.app/Contents/Info.plist
```

Jeśli nie używałeś Homebrew, przenieś te same foldery i pliki do Kosza samodzielnie. W Finderze wybierz **Idź → Idź do folderu…** i wpisz ścieżkę.

`--zap` pomija dwie rzeczy. Usuń je ręcznie, jeśli chcesz się ich pozbyć:

- **Folder logów** `~/Library/Logs/Zembil`. Zawiera mały log twoich kliknięć ikon Zembila na pasku menu (najwyżej dwa pliki po 64 KB), przechowywany na potrzeby zgłoszeń błędów.
- **Twoje zapisane logowania Claude.** Są w pęku kluczy logowania, a nie w pliku. Zobacz niżej.

## Usuń zapisane logowania Claude

Gdy używasz [kont Claude](/docs/claude-accounts/), Zembil przechowuje w pęku kluczy kopię logowania każdego zapisanego konta oraz kopię każdego znalezionego logowania, które nie należało do żadnego zapisanego konta, żeby nigdy żadnego nie stracić.

- **Dopóki Zembil jest zainstalowany:** w Ustawieniach → **Konta Claude** kliknij kartę konta prawym przyciskiem, wybierz **Usuń konto**, a potem **Usuń**. Jego kopia w pęku kluczy też zostanie usunięta.
- **Później:** otwórz Dostęp do pęku kluczy (znajdziesz go przez Spotlight), wyszukaj `works.halil.zembil.accounts` i usuń znalezione elementy. To usuwa też kopie logowań, które nie należały do żadnego zapisanego konta.

> [!NOTE]
> Usunięcie Zembila nie wylogowuje cię z Claude Code. Claude Code pozostaje zalogowany na konto, którego używał ostatnio.

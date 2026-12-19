---
title: Instalacja Zembila
description: Pobierz Zembila z GitHuba albo przez Homebrew i otwórz go po raz pierwszy.
section: start
order: 1
---

## Czego potrzebujesz

Maca z czipem Apple i macOS 26 lub nowszym. Zembil jest darmowy i open source.

## Pobierz obraz dysku

1. Pobierz `Zembil-<version>.dmg` z [GitHub Releases](https://github.com/haliloncen/zembil/releases/latest).
2. Otwórz go i przeciągnij Zembila do folderu Programy w jego oknie.
3. Wysuń obraz dysku.

Zembil jest podpisany certyfikatem Developer ID i notaryzowany przez Apple, więc otwiera się jak każda inna aplikacja na Maca. Przy pierwszym otwarciu macOS może zapytać, czy chcesz otworzyć aplikację pobraną z internetu: wybierz **Otwórz**.

## Instalacja przez Homebrew

```sh
brew install --cask haliloncen/tap/zembil
```

Homebrew pobiera ten sam obraz dysku z GitHuba i umieszcza Zembila w folderze Programy.

> [!NOTE]
> Zembil sam się uaktualnia, więc `brew upgrade` go pomija, chyba że dodasz `--greedy`. Zobacz [Uaktualnienia](/docs/updates/).

## Otwórz Zembila

Otwórz Zembila z folderu Programy albo przez Spotlight. Za pierwszym razem panel zjeżdża z góry ekranu i zaczyna się krótki przewodnik: [Pierwsze uruchomienie i przewodnik](/docs/first-launch/).

Od tej pory naciskaj <kbd>F1</kbd>, aby pokazać i ukryć panel. Jeśli górny rząd klawiatury steruje jasnością i głośnością, naciśnij <kbd>fn</kbd><kbd>F1</kbd> albo wybierz inny klawisz: [Klawisz globalny](/docs/global-key/).

Naraz działa tylko jedna kopia Zembila. Gdy otworzysz go ponownie w trakcie działania, panel po prostu zjedzie w dół.

## Gdzie mieszka Zembil

Zembil nie ma ikony w Docku ani okna w przełączniku aplikacji. Mieszka na pasku menu, gdzie kliknięcie nietoperza otwiera panel Zembila na pasku menu, oraz w notchu, który pokazuje, co dzieje się w twoich kartach. Zobacz [Pasek menu](/docs/menu-bar/) i [Notch i maskotki](/docs/notch/).

## Uprawnienia

Zembil nie prosi o żadne specjalne uprawnienia. Klawisz globalny działa bez dostępu do Dostępności i Monitorowania wprowadzania i nie przestaje działać nawet wtedy, gdy klawiaturę przejmuje pole hasła.

Gdy polecenie uruchomione w Zembilu chce dostępu do folderu Biurko, Dokumenty lub Pobrane, do dysku wymiennego lub sieciowego, do sieci lokalnej, mikrofonu, kamery albo chce sterować inną aplikacją, macOS pyta ciebie i wymienia przy tym Zembila, bo polecenie działa w jego wnętrzu. Pytanie brzmi: „Polecenie uruchomione w terminalu chce uzyskać dostęp do…”. Jak w każdym terminalu, twoja odpowiedź obowiązuje dla wszystkich poleceń uruchamianych w Zembilu.

## Uruchamianie po zalogowaniu

Zembil nie uruchamia się sam po zalogowaniu, dopóki nie włączysz opcji **Otwórz po zalogowaniu** w Ustawieniach → **Ogólne**. Zobacz [Ustawienia](/docs/settings/).

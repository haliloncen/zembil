---
title: Uaktualnienia
description: Jak Zembil sprawdza dostępność uaktualnień, jak je instaluje i jak sprawdzić ręcznie.
section: app
order: 3
---

## Uaktualnienia automatyczne

Zembil szuka nowej wersji raz dziennie. Gdy ją znajdzie, pobiera ją w tle i instaluje przy następnym zakończeniu Zembila. Nie musisz nic robić, a Zembil nie pyta, czy może sprawdzać.

Każde uaktualnienie jest podpisane. Zembil sprawdza podpis, zanim cokolwiek rozpakuje, i odrzuca uaktualnienie, które się nie zgadza. Lista wersji pochodzi z `zembil.halil.works`, a samo uaktualnienie z wydań projektu na GitHubie.

## Gdy uaktualnienie jest gotowe

Gdy uaktualnienie się pobierze, notch informuje o tym przez minutę: **Zembil 1.0.1 jest gotowy** i „Instaluje się przy zamknięciu.”, z dwoma przyciskami: Gdy dźwięki są włączone, powiadomienie odtwarza własny dźwięk, Submarine (zobacz [Dźwięki](/docs/sounds/)).

- **Uruchom ponownie** kończy Zembila, instaluje uaktualnienie i ponownie otwiera Zembila.
- **Informacje o wersji** otwiera stronę wydania na GitHubie, żebyś mógł zobaczyć, co się zmieniło.

Kliknij samo powiadomienie, aby otworzyć okno Zembil — informacje. Jeśli panel jest w tym momencie opuszczony, powiadomienie czeka, aż go schowasz. Otwiera się w sekcji **Informacje** okna ustawień.

Nie musisz uruchamiać ponownie od razu. Dopóki nie zakończysz Zembila, uaktualnienie czeka w trzech miejscach:

- W panelu Zembila na pasku menu, jako wiersz z przyciskiem **Uruchom ponownie**.
- W klasycznym menu, które otwiera się po kliknięciu ikony na pasku menu prawym przyciskiem lub z klawiszem Control, jako **Uruchom ponownie, aby zainstalować Zembil 1.0.1**.
- W oknie Zembil — informacje, z przyciskiem **Uruchom ponownie** i tekstem „Zembil 1.0.1 zainstaluje się przy zamknięciu”.

![Panel Zembila na pasku menu z wierszem Zembil 1.0.1 jest gotowy i przyciskiem Uruchom ponownie](/img/docs/pl/menu-update.webp "Uaktualnienie czeka w panelu na pasku menu.")

Jeśli w twoich kartach nadal działają polecenia, gdy wybierzesz **Uruchom ponownie**, Zembil najpierw pyta: „2 polecenia nadal działają. Ponowne uruchomienie w celu instalacji uaktualnienia je zatrzyma.” Wybierz **Uruchom ponownie mimo to** albo **Anuluj**, aby pozwolić im się skończyć.

Przy pierwszym uruchomieniu nowej wersji notch mówi **Zembil zaktualizowany** i podaje nowy numer wersji.

## Sprawdzanie ręczne

Wybierz **Sprawdź uaktualnienia…**. Ta pozycja jest w trzech miejscach:

- na dole panelu Zembila na pasku menu;
- w klasycznym menu ikony na pasku menu;
- w oknie Zembil — informacje, pod numerem wersji.

Ręczne sprawdzenie używa standardowego okna uaktualnień, wspólnego dla wielu aplikacji na Maca: mówi, że Zembil jest aktualny, albo pokazuje nową wersję z informacjami o niej i proponuje instalację. Gdy uaktualnienie już czeka na zakończenie Zembila, panel na pasku menu pomija tę pozycję: jej miejsce zajmuje wiersz z przyciskiem **Uruchom ponownie**.

Okno Zembil — informacje mówi też, kiedy Zembil ostatnio sprawdzał („Sprawdzono 3 min temu”) albo że właśnie sprawdza. Otwórz je z dołu panelu na pasku menu, przez **Zembil — informacje** w klasycznym menu albo przez **Informacje** na pasku bocznym okna ustawień.

![Zembil — informacje: wersja, Sprawdź uaktualnienia… z czasem ostatniego sprawdzenia i przełącznik Pobieraj i instaluj automatycznie](/img/docs/pl/about-updates.webp "Zembil — informacje")

## Samodzielne instalowanie uaktualnień

Wyłącz **Pobieraj i instaluj automatycznie** w oknie Zembil — informacje, jeśli wolisz sam decydować, kiedy instalować. Zembil nadal szuka raz dziennie, ale niczego sam nie pobiera. Gdy znajdzie wersję, notch mówi **Dostępny jest Zembil 1.0.1** i „Zainstaluj, kiedy chcesz.”:

- **Pokaż uaktualnienie** otwiera okno uaktualnień z informacjami o wersji i przyciskiem instalacji.
- **Później** chowa powiadomienie. Panel Zembila na pasku menu zachowuje wiersz **Dostępny jest Zembil 1.0.1** z przyciskiem **Pokaż uaktualnienie**, a klasyczne menu pozycję o tej samej nazwie, na chwilę, gdy będziesz gotowy.

Ten przełącznik należy do systemu uaktualnień, a nie do ustawień Zembila, więc plik zapisywany przez **Eksport** na dole paska bocznego ustawień go nie zawiera.

## Homebrew

Jeśli zainstalowałeś Zembila przez Homebrew, nadal uaktualnia się sam, tak jak opisano tutaj. Dlatego `brew upgrade` go pomija; `brew upgrade --greedy` uaktualnia go także przez Homebrew. Oba sposoby instalują tę samą podpisaną aplikację.

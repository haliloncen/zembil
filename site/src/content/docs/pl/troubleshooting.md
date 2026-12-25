---
title: Rozwiązywanie problemów i FAQ
description: Odpowiedzi, gdy coś nie działa tak, jak się spodziewasz.
section: help
order: 2
---

## F1 nic nie robi

- **Górny rząd klawiatury steruje jasnością i dźwiękiem.** Na wielu Macach tak jest. Naciśnij <kbd>fn</kbd><kbd>F1</kbd> albo włącz **Używaj klawiszy F1, F2 itd. jako standardowych klawiszy funkcyjnych** w Ustawieniach systemowych → Klawiatura → Skróty klawiszowe… → Klawisze funkcyjne. Gdy twój Mac wymaga <kbd>fn</kbd>, Ustawienia → **Skróty** mówią o tym pod klawiszem: „Na tym Macu naciśnij go z klawiszem fn”.
- **Zembil używa F2.** Jeśli przy pierwszym otwarciu Zembila klawisz F1 miała już inna aplikacja, Zembil wziął F2 i o tym poinformował: „Zembil używa F2”. Naciśnij <kbd>F2</kbd> albo wybierz inny klawisz w Ustawieniach → **Skróty**.
- **Inna aplikacja też używa F1.** Zembil mówi wtedy „F1 jest używany przez inną aplikację” w notchu, w swoim panelu na pasku menu i w Ustawieniach → **Skróty**. F1 może otwierać obie aplikacje naraz. Kliknij **Użyj F2** (proponowane, chyba że F2 też jest zajęty) albo **Zmień skrót…**, aby nacisnąć własny klawisz.
- **System odrzucił klawisz.** Zembil mówi „Nie można zarejestrować F1” z numerem błędu. Wybierz inny klawisz w Ustawieniach → **Skróty**.
- **Zembil nie działa.** Poszukaj jego elementu na pasku menu. Jeśli go tam nie ma, otwórz Zembila z folderu Programy.

Niektóre aplikacje przechwytują klawisze w sposób niewidoczny dla innych aplikacji. Jeśli F1 nadal nic nie robi, wybierz inny klawisz. Więcej w [Klawisz globalny](/docs/global-key/).

## Panel zjeżdża na niewłaściwym ekranie

Panel zjeżdża na ekranie, na którym jest wskaźnik. Ukryj go, przesuń wskaźnik na wybrany ekran i ponownie naciśnij <kbd>F1</kbd>.

## Panel nie znika, gdy klikam gdzie indziej

To celowe: panel zostaje opuszczony, dopóki go nie ukryjesz, żebyś mógł obserwować polecenie, pracując w innej aplikacji. Naciśnij ponownie <kbd>F1</kbd> albo kliknij **Ukryj Zembil** w panelu na pasku menu. Jeśli wolisz, żeby panel sam usuwał się na bok, zobacz [Pokazywanie i ukrywanie](/docs/panel/#pokazywanie-i-ukrywanie).

Panel znika też, gdy zamkniesz jego ostatnią kartę. Przy następnym opuszczeniu czeka na ciebie nowa karta.

## Tekst na tle biurka jest trudny do czytania

Otwórz Ustawienia → **Panel**. Zwiększ **Krycie** albo ustaw **Tło** na **Kryjące**. **Kontrast tekstu** pod nimi pokazuje, jak czytelny jest tekst; poniżej 7:1 pojawia się znak ostrzeżenia. Zobacz [Panel](/docs/panel/).

## Notch nic nie pokazuje

- **Panel jest opuszczony.** Wyspa pokazuje, co robią twoje karty, gdy panel jest ukryty. Gdy panel jest opuszczony, pokazują to same karty.
- **Stan jest wyłączony.** Włącz **Pokazuj stan, gdy panel jest ukryty** w Ustawieniach → **Wycięcie**.
- **Polecenie było krótkie.** Polecenia krótsze niż **Minimalny czas** (na początku 10 sekund) nigdy nie docierają do notcha. Zmniejsz go w Ustawieniach → **Wycięcie**, nawet do 0.
- **Karty są wyłączone.** Gdy **Czas otwarcia** jest ustawiony na **Wył.**, żadna karta nie otwiera się sama: wynik pojawia się na chwilę w kilku słowach obok notcha. Wskaż wyspę, aby zobaczyć więcej.
- **Twój ekran nie ma notcha.** Zembil pokazuje wtedy małą kapsułę na pasku menu, o ile włączona jest opcja **Pokaż na pasku menu bez wycięcia**.

Więcej w [Notch i maskotki](/docs/notch/).

## Agent nie jest rozpoznawany

Zembil zna agentów wymienionych w [Claude Code i inni agenci](/docs/ai-agents/). Rozpoznaje ich po wpisanym poleceniu, programie działającym w karcie i tytule okna ustawianym przez agenta. Niektóre rzeczy ukrywają agenta:

- **Uruchamia go twój skrypt.** Zembil widzi skrypt, a nie agenta. Nadal może go rozpoznać po tytule okna, który ustawia agent, a Claude Code po jego własnych zgłoszeniach.
- **Działa w tmux lub screen albo na innym komputerze przez ssh.** Zembil widzi w karcie tmux, screen albo ssh, więc agent może nie zostać rozpoznany.
- **Nie ma go na liście.** Zembil i tak pokazuje, kiedy jego polecenie się zaczyna, jak długo działa i jak się kończy.

Jeśli karta pokazuje agenta, ale nigdy nie przechodzi w stan **czeka**: niektórzy agenci pytają tylko dzwonkiem terminalu albo na własnym ekranie, a Zembil nie potrafi odczytać takich pytań.

## Liczby w panelu agentów wyglądają na błędne

Suma tokenów w [panelu agentów](/docs/agents-dashboard/) Zembila zwykle różni się od statystyk (Stats) w `/usage` Claude Code. Obie mają rację, ale w odniesieniu do różnych rzeczy:

- **Claude Code liczy odpowiedź więcej niż raz.** Jego pliki zawierają jeden wiersz na każdą część odpowiedzi (trochę tekstu, wywołanie narzędzia), a każdy wiersz powtarza liczby odpowiedzi. Jego statystyki sumują każdy wiersz: w naszych pomiarach około 2,3 razy więcej niż rzeczywistych odpowiedzi. Zembil liczy każdą odpowiedź raz.
- **Claude Code pomija agentów workflow.** Zembil liczy też agentów uruchamianych przez workflow.
- **Claude Code usuwa stare zapisy rozmów, po 30 dniach, jeśli tego nie zmieniłeś, ale jego statystyki zachowują ich sumy.** Zembil liczy to, co znajduje w plikach na twoim Macu. Zachowuje liczby z plików, które Claude Code później usuwa, ale dni usunięte, zanim Zembil pierwszy raz je odczytał, nie wchodzą do jego **Od początku**.

Jeszcze dwie rzeczy:

- Koszt to wartość szacunkowa według cen katalogowych API. Subskrypcje nie są brane pod uwagę.
- Cursor nie zapisuje liczby tokenów na dysku, więc Zembil pokazuje tylko jego sesje i czas aktywności.

## Zembil nie otwiera się po zalogowaniu

- Sprawdź, czy **Otwórz po zalogowaniu** jest włączone w Ustawieniach → **Ogólne**.
- Jeśli widzisz **Czeka na Twoją zgodę w Ustawieniach systemowych.**, kliknij **Otwórz rzeczy otwierane po zalogowaniu…** i zezwól tam na Zembila.
- Po zalogowaniu Zembil uruchamia się po cichu: panel nie zjeżdża, na pasku menu pojawia się tylko jego element. Naciśnij <kbd>F1</kbd>, aby opuścić panel.
- macOS otwiera tę kopię Zembila, w której włączyłeś przełącznik. Jeśli teraz używasz innej kopii, wyłącz i ponownie włącz w niej przełącznik.

Więcej w [Ustawienia](/docs/settings/).

## Uaktualnienie się nie instaluje

Zembil szuka nowej wersji raz dziennie, pobiera ją w tle i instaluje, gdy zakończysz Zembila. Uaktualnienie czeka więc, aż go zakończysz:

- Notch mówi „Zembil 1.0.1 jest gotowy” (z numerem nowej wersji). Kliknij **Uruchom ponownie**, aby zainstalować je teraz. Jeśli działają polecenia, Zembil najpierw pyta, bo ponowne uruchomienie je zatrzyma.
- Gdy panel jest opuszczony, wyspa jest ukryta; powiadomienie przyjdzie, gdy schowasz panel. Panel Zembila na pasku menu też pokazuje uaktualnienie, z przyciskiem **Uruchom ponownie**.
- Jeśli **Pobieraj i instaluj automatycznie** jest wyłączone (w sekcji **Informacje**), notch mówi „Dostępny jest Zembil 1.0.1” z przyciskami **Pokaż uaktualnienie** i **Później**.

Aby sprawdzić ręcznie, kliknij **Sprawdź uaktualnienia…** w panelu Zembila na pasku menu albo w sekcji **Informacje**.

Jeśli zainstalowałeś Zembila przez Homebrew, nadal uaktualnia się sam. `brew upgrade` go pomija. Więcej w [Uaktualnienia](/docs/updates/).

## Czy Zembil jest darmowy?

Tak. Zembil jest open source na licencji Apache 2.0. Nazwa Zembil, ikona i maskotki nie są objęte licencją.

## Dlaczego nie ma go w Mac App Store?

Terminal musi uruchamiać twoją prawdziwą powłokę, a piaskownica App Store na to nie pozwala. Dlatego Zembil pochodzi z GitHuba, jest podpisany certyfikatem Developer ID i notaryzowany przez Apple, więc otwiera się jak każda inna aplikacja na Maca.

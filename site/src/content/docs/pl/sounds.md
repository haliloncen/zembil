---
title: Dźwięki
description: Krótkie dźwięki, gdy agent cię potrzebuje albo kończy się długie polecenie, oraz jak je zmienić lub wyciszyć.
section: look
order: 3
---

Zembil może odtworzyć krótki dźwięk, gdy coś się dzieje w karcie, na którą nie patrzysz: agent o coś pyta, kończy się długa kompilacja, testy kończą się błędem. Każdy dźwięk należy do wieści, które pokazuje też [notch](/docs/notch/), więc możesz odwrócić wzrok od ekranu i nadal wiedzieć, kiedy wrócić.

## Kiedy Zembil odtwarza dźwięk

| Zdarzenie | Kiedy | Dźwięk |
|---|---|---|
| **Czeka na Ciebie** | Agent prosi o zgodę lub odpowiedź | Glass |
| **Agent skończył** | Agent kończy swoją turę | Hero |
| **Długie polecenie zakończone** | Polecenie, które trwało co najmniej **Minimalny czas** notcha (domyślnie 10 sekund), kończy się dobrze | Bottle |
| **Błąd** | Takie długie polecenie albo agent kończy się błędem | Basso |
| **Dzwonek terminala** | Program dzwoni dzwonkiem lub wysyła powiadomienie | Tink |
| **Zmieniono konto** | [Konta Claude](/docs/claude-accounts/) zmieniły się same | Purr, domyślnie wyłączony |

Wszystkie to własne krótkie dźwięki macOS. **Zmieniono konto** pojawia się na liście tylko wtedy, gdy konta Claude są włączone, i odtwarza się tylko przy przełączeniu, którego Zembil dokonał sam (przy limicie albo z powrotem na konto wyżej w twojej kolejności), nigdy przy przełączeniu wykonanym przez ciebie. Gdy uaktualnienie jest gotowe, jego powiadomienie w notchu odtwarza własny dźwięk, Submarine, o ile **Odtwarzaj dźwięki** jest włączone. Nie ma wiersza na liście, a wyciszenie ucisza i je.

## Jedna chwila, jeden dźwięk

Zembil dba o to, by dźwięki były spokojne:

- **Tylko tam, gdzie nie patrzysz.** Jeśli karta jest przed tobą, Zembil milczy. Patrzenie oznacza: panel jest opuszczony i ma klawiaturę, karta jest tą widoczną na ekranie i jesteś przy jej najnowszym wierszu, a nie przewinięty wstecz.
- **Jeden dźwięk na serię.** Wieści, które przychodzą w ciągu pół sekundy, odtwarzają jeden dźwięk, najważniejszy: **Czeka na Ciebie**, potem **Błąd**, **Agent skończył**, **Długie polecenie zakończone**, **Zmieniono konto** i **Dzwonek terminala**. Sześć kompilacji, które kończą się razem, daje jeden dźwięk.
- **Bez powtórek.** Ta sama wieść z tej samej karty w ciągu 5 sekund odtwarza się raz. Między dźwiękami jest co najmniej 1,2 sekundy, a to samo zdarzenie odtwarza się najwyżej raz na 4 sekundy. Gdy drugi agent zapyta wkrótce po pierwszym, nadal go usłyszysz, 4 sekundy po pierwszym.
- **Dzwonek, który należy do wieści, nie brzmi dwa razy.** Wiele programów dzwoni dzwonkiem, gdy kończy pracę albo o coś pyta. Dzwonek w ciągu 2 sekund od innej wieści z tej samej karty jest traktowany jako jej część. Dlatego sam dzwonek odzywa się z opóźnieniem około 2 sekund.
- **Cichy start.** Nic nie gra przez pierwsze 8 sekund po uruchomieniu Zembila ani przez pierwsze 3 sekundy nowej karty lub okienka, więc pierwszy znak zachęty powłoki nie jest wieścią.

## Zmiana dźwięków

Otwórz ustawienia i wybierz **Dźwięki** na pasku bocznym (<kbd>⌘</kbd><kbd>5</kbd>). Prowadzi tam też kapsuła **Dźwięki** w prawym dolnym rogu obrazka notcha w sekcji **Wycięcie** (pokazuje **Wł.** albo **Wył.**). W tej sekcji są:

- **Odtwarzaj dźwięki**: główny przełącznik.
- **Głośność**: jak głośno, jako część głośności samego Maca. Domyślnie 60%. Zembil nigdy nie zmienia głośności Maca. Gdy puścisz suwak, raz usłyszysz nowy poziom.
- **Zdarzenia**: po jednym wierszu na zdarzenie, z przyciskiem odtwarzania, wybranym dźwiękiem i przełącznikiem.
- **Także gdy patrzę**: odtwarza dźwięki również dla karty, która jest przed tobą. Domyślnie wyłączone.
- **Domyślne dźwięki** w prawym górnym rogu: przywraca dźwięk i przełącznik każdego zdarzenia, głośność oraz **Także gdy patrzę** do stanu początkowego. Główny przełącznik zostaje bez zmian.

Kliknij dźwięk, aby wybrać inny z listy: **Brak dźwięku**, dźwięki macOS oraz **Twoje dźwięki**. Wybranie dźwięku odtwarza go raz i włącza zdarzenie; wybranie **Brak dźwięku** zostawia przełącznik bez zmian.

![Sekcja Dźwięki w oknie ustawień: Odtwarzaj dźwięki, Głośność i każde zdarzenie z jego dźwiękiem i przełącznikiem](/img/docs/pl/settings-sounds.webp "Ustawienia → Dźwięki")

## Własne dźwięki

Umieść pliki dźwiękowe w folderze `Sounds` swojej biblioteki (`~/Library/Sounds`) albo w `/Library/Sounds` dla wszystkich użytkowników Maca. Pojawią się na listach w grupie **Twoje dźwięki**. Zembil odczytuje pliki AIFF, WAV, CAF, MP3, M4A, SND i AU; wyświetla je według nazwy i odtwarza przez macOS, bez kopiowania.

Zembil odczytuje listę przy pierwszym otwarciu ustawień. Dźwięk dodany, gdy Zembil działa, pojawi się po zakończeniu i ponownym otwarciu Zembila.

Jeśli wybranego dźwięku później zabraknie, zdarzenie odtworzy zamiast niego swój dźwięk domyślny, a lista pokaże brakującą nazwę z dopiskiem „Brak na tym Macu”.

## Wyciszanie

Kliknij głośnik w prawym górnym rogu [panelu na pasku menu](/docs/menu-bar/), aby wyciszyć od razu wszystkie dźwięki; kliknij ponownie, aby je przywrócić. Klasyczne menu (kliknij ikonę Zembila prawym przyciskiem) ma tę samą opcję: **Wycisz dźwięki**, a w trakcie wyciszenia **Włącz dźwięki**. Obie włączają i wyłączają **Odtwarzaj dźwięki**, a wyciszenie zatrzymuje też odtwarzany dźwięk. Panel zostaje otwarty, więc widać, jak zmienia się głośnik.

> [!NOTE]
> Tryby skupienia i Nie przeszkadzać w macOS nie wyciszają dźwięków Zembila. macOS nie pozwala aplikacji takiej jak Zembil sprawdzić, czy włączony jest tryb skupienia, bez proszenia o dodatkowe uprawnienia. Zamiast tego użyj głośnika w panelu na pasku menu.

Zembil odtwarza dźwięki przez wyjście wybrane w Ustawieniach systemowych → Dźwięk → **Wyjście**. Opcja **Odtwarzaj efekty dźwiękowe przez** ich nie dotyczy.

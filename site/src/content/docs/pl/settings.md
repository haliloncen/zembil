---
title: Ustawienia
description: Otwieraj ustawienia, poruszaj się po nich i przenoś je na innego Maca.
section: app
order: 2
---

Ustawienia Zembila otwierają się we własnym oknie, z sekcjami na pasku bocznym po lewej. Nie ma przycisku Zapisz: każda zmiana działa od razu i widać ją w trakcie.

## Otwieranie ustawień

- Naciśnij <kbd>⌘</kbd><kbd>,</kbd>, gdy panel jest opuszczony.
- Albo kliknij koło zębate na górnym pasku panelu.
- Albo kliknij element Zembila na pasku menu i wybierz **Ustawienia**.

Okno ustawień jest niezależne: jego otwarcie nie opuszcza panelu, a panel chowa się i wraca według własnych reguł, gdy okno pozostaje otwarte. Okno otwiera się na ekranie, na którym pracujesz, w ostatnio wybranej sekcji, i pamięta swój rozmiar. Zembil nadal nie ma ikony w Docku; gdy okno schowa się za innymi aplikacjami, koło zębate, <kbd>⌘</kbd><kbd>,</kbd> lub **Ustawienia** znów wysuwają je na wierzch.

Zamknij je czerwonym przyciskiem, skrótem <kbd>⌘</kbd><kbd>W</kbd> lub klawiszem <kbd>Esc</kbd>. Okno jest jasne albo ciemne, tak jak ustawiony jest Mac; kolor akcentu elementów sterujących pochodzi z motywu terminala.

## Sekcje

Kliknij sekcję na pasku bocznym, poruszaj się po nim strzałkami albo naciśnij od <kbd>⌘</kbd><kbd>1</kbd> do <kbd>⌘</kbd><kbd>9</kbd>:

| ⌘ | Sekcja | Co w niej jest | Więcej |
|---|---|---|---|
| ⌘1 | **Wygląd** | Motyw, czcionka, rozmiar tekstu, odstęp wierszy, tytuł karty | [Motywy i wygląd](/docs/themes/) |
| ⌘2 | **Panel** | Położenie, rozmiar, narożniki, tło, krycie | [Panel](/docs/panel/) |
| ⌘3 | **Skróty** | Klawisz globalny i własne skróty aplikacji | [Klawisz globalny](/docs/global-key/), [Skróty klawiszowe](/docs/shortcuts/) |
| ⌘4 | **Wycięcie** | Co pokazuje wyspa, maskotki | [Notch i maskotki](/docs/notch/) |
| ⌘5 | **Dźwięki** | Dźwięk dla każdego zdarzenia, głośność | [Dźwięki](/docs/sounds/) |
| ⌘6 | **Inteligentne łącza** | Inteligentne ścieżki i łącza, podpowiedzi, ⌘-kliknięcie folderu, edytor dla ⌘O | [Inteligentne ścieżki i łącza](/docs/smart-paths/) |
| ⌘7 | **Konta Claude** | Przełączanie kont, karty kont, element na pasku menu, automatyczne przełączanie i jego reguły | [Konta Claude](/docs/claude-accounts/) |
| ⌘8 | **Ogólne** | Język, otwieranie po zalogowaniu | Poniżej |
| ⌘9 | **Informacje** | Wersja, uaktualnienia i podziękowania | [Uaktualnienia](/docs/updates/) |

U dołu paska bocznego, widoczne z każdej sekcji: **Eksport** i **Import** (zobacz niżej) oraz **Przewodnik**, który zaczyna przewodnik od nowa.

> [!TIP]
> <kbd>Tab</kbd> przechodzi między kontrolkami. Na suwaku strzałki go przesuwają, dwukrotne kliknięcie przywraca wartość początkową, a kliknięcie liczby pozwala wpisać wartość.

## Ogólne

![Sekcja Ogólne w oknie ustawień z opcjami Język i Otwórz po zalogowaniu](/img/docs/pl/settings-general.webp "Ustawienia → Ogólne")

- **Język**: **Systemowy** podąża za językiem twojego Maca; możesz też wybrać jeden z 20 języków Zembila. Nowy język pojawi się przy następnym otwarciu Zembila: Zembil nigdy nie uruchamia się ponownie sam, bo zakończenie przerwałoby polecenia działające w twoich kartach.
- **Otwórz po zalogowaniu**: uruchamia Zembila, gdy logujesz się na Macu. Zobacz niżej.

Opcji uaktualnień nie ma tutaj, są w sekcji **Informacje**: zobacz [Uaktualnienia](/docs/updates/).

## Otwórz po zalogowaniu

Włącz **Otwórz po zalogowaniu**, a Zembil uruchomi się, gdy zalogujesz się na Macu. Uruchamia się po cichu: nic nie pojawia się na ekranie, jego element czeka na pasku menu, a <kbd>F1</kbd> działa jak zwykle. Przełącznik jest wyłączony, dopóki go nie włączysz.

Przełącznik pokazuje to, co mówi macOS, a nie własne ustawienie Zembila. Jeśli usuniesz Zembila z rzeczy otwieranych po zalogowaniu w Ustawieniach systemowych, przełącznik też się wyłączy.

Czasem macOS chce, żebyś najpierw zezwolił na rzecz otwieraną po zalogowaniu. Wtedy przełącznik zostaje włączony i mówi **Czeka na Twoją zgodę w Ustawieniach systemowych.** Kliknij **Otwórz rzeczy otwierane po zalogowaniu…** i zezwól na Zembila na liście, która się otworzy. Wiersz znika, gdy tylko macOS zgłosi zgodę.

Jeśli macOS odrzuci zmianę, wiersz ze znakiem ostrzeżenia mówi **Nie można dodać Zembil do rzeczy otwieranych po zalogowaniu.** albo **Nie można usunąć Zembil z rzeczy otwieranych po zalogowaniu.** Spróbuj przełączyć ponownie.

## Przenoszenie ustawień na innego Maca

Wszystkie twoje ustawienia mieszczą się w jednym małym pliku, który możesz zabrać na innego Maca albo zachować jako kopię zapasową.

**Eksport:**

1. Kliknij **Eksport** na dole paska bocznego ustawień.
2. Wybierz, gdzie zapisać plik. Zembil proponuje nazwę z dzisiejszą datą, np. `Ustawienia Zembil 2026-12-18.json`.

**Import:**

1. Na drugim Macu kliknij **Import** i wybierz plik. Możesz też przeciągnąć plik z Findera na ustawienia: krawędź się podświetli, a na dole pojawi się **Upuść plik ustawień**.
2. Odczytanie pliku jeszcze niczego nie zmienia. Karta pokazuje, co plik by zmienił, np. **Motyw** Wombat → Nord, oraz wszystko, czego nie da się użyć na tym Macu.
3. Kliknij **Zastosuj**, aby przyjąć ustawienia z pliku, albo **Anuluj**, aby wszystko zostawić bez zmian. Zamknięcie ustawień też anuluje.

Po **Zastosuj** karta mówi, ile ustawień się zmieniło, a przycisk **Cofnij** zostaje na 20 sekund. **Cofnij** przywraca tylko to, co zmienił plik: ustawienie, które potem zmieniłeś ręcznie, zostaje tam, gdzie je ustawiłeś.

Plik zawiera twoje ustawienia i nic o tobie: żadnych folderów, nazw kart ani nazwy twojego Maca.

> [!NOTE]
> Gdy na drugim Macu brakuje czegoś, co wymienia plik, to ustawienie zostaje bez zmian, a karta o tym informuje. Na przykład czcionka, która nie jest tam zainstalowana, dźwięk, którego nie ma na tym Macu, albo klawisz globalny, którego system nie daje Zembilowi.

Zembil odczytuje tylko własne pliki ustawień. Odrzuca plik, który nim nie jest („To nie jest plik ustawień Zembil.”) albo jest większy niż 1 MB. Plik z nowszej wersji Zembila też działa: ustawienia znane tej wersji są wczytywane, a reszta jest pomijana.

## Czego się nie przenosi

Niektóre rzeczy należą do jednego Maca i tam zostają:

- **Język**
- **Otwórz po zalogowaniu**
- Twoje zapisane konta Claude i ich kolejność. Same ustawienia kont, np. reguły automatycznego przełączania, są przenoszone.
- Opcje uaktualnień w sekcji **Informacje**

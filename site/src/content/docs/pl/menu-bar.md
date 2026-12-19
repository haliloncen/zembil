---
title: Pasek menu
description: "Ikona Zembila na pasku menu: jej panel, jej menu i element kont."
section: app
order: 1
---

Zembil nie ma ikony w Docku. Jego domem jest nietoperz na pasku menu: stamtąd dotrzesz do wszystkiego, nawet gdy nie pamiętasz klawisza.

Ikona to zawsze nietoperz. Co słychać w twoich kartach (trwa długie polecenie, agent na ciebie czeka, kompilacja się nie powiodła), pokazuje [notch](/docs/notch/), a na ekranie bez notcha mała kapsuła na środku paska menu.

## Panel Zembila

Kliknij ikonę, a zawiśnie pod nią szklany panel. Od góry:

- **Nagłówek**: nazwa i wersja Zembila oraz klawisz, który pokazuje i ukrywa terminal („**F1** pokazuje i ukrywa”). Głośnik po prawej wycisza i przywraca [dźwięki](/docs/sounds/) Zembila. Kliknięcie go nie zamyka panelu.
- **Pokaż Zembil** opuszcza terminal; gdy jest opuszczony, przycisk mówi **Ukryj Zembil**.
- **Nowa karta** otwiera nową kartę i pokazuje Zembila. **Ustawienia** otwierają okno ustawień. **Agenci** otwierają [panel agentów](/docs/agents-dashboard/) na karcie wybranej ostatnio.
- **Karty**: każda otwarta karta z jej stanem po prawej, np. „działa”, „czeka na Ciebie”, „gotowe” albo „błąd”. Bieżąca karta jest pogrubiona. Kliknij wiersz, aby pokazać Zembila na tej karcie. Jeśli karta ma [okienka podziału](/docs/splits/), które też są zajęte, każde dostaje pod kartą własny, mniejszy wiersz. Gdy wierszy jest więcej niż 8, lista się przewija.
- **Konta Claude**, gdy ta funkcja jest włączona: aktywne konto z jego użyciem, np. „5 godz. 64% · tydzień 41%”. Kliknij, aby otworzyć panel kont. Zobacz [Konta Claude](/docs/claude-accounts/).
- **Na dole**: **Sprawdź uaktualnienia…**, **Informacje**, **Przewodnik** (uruchamia przewodnik ponownie) i **Zakończ**. **Informacje** otwierają sekcję Informacje w oknie ustawień.

![Panel Zembila pod ikoną na pasku menu: Pokaż Zembil, kafelki Nowa karta, Ustawienia i Agenci, trzy karty z ich stanami, użycie konta Claude, a na dole Sprawdź uaktualnienia…, Informacje, Przewodnik i Zakończ](/img/docs/pl/menu-panel.webp "Kliknij ikonę Zembila.")

Czasem górna część panelu mówi więcej:

- **Problem z klawiszem**: pomarańczowe ostrzeżenie zajmuje miejsce „F1 pokazuje i ukrywa”, np. „F1 jest używany przez inną aplikację”, z przyciskami **Użyj F2** i **Zmień skrót…**. Zobacz [Klawisz globalny](/docs/global-key/#gdy-inna-aplikacja-już-używa-tego-klawisza).
- **Czekające uaktualnienie** dostaje wiersz pod nagłówkiem: „Zembil 1.0.1 jest gotowy” z przyciskiem **Uruchom ponownie** albo, gdy automatyczna instalacja jest wyłączona, „Dostępny jest Zembil 1.0.1” z przyciskiem **Pokaż uaktualnienie**. Zobacz [Uaktualnienia](/docs/updates/).

Kliknij ponownie ikonę, kliknij gdziekolwiek indziej albo naciśnij <kbd>Esc</kbd>, aby zamknąć panel. Panel terminalu zostaje tam, gdzie był: otwarcie tego panelu nigdy sam z siebie go nie opuszcza.

## Klawiatura w panelu

Panel przejmuje klawiaturę, gdy tylko się otworzy, więc możesz używać go bez myszy:

| Klawisze | Co robią |
|---|---|
| <kbd>↑</kbd> <kbd>↓</kbd> | Przejście z wiersza do wiersza |
| <kbd>←</kbd> <kbd>→</kbd> | Przejście wzdłuż wiersza, np. po trzech kafelkach |
| <kbd>⇥</kbd> i <kbd>⇧</kbd><kbd>⇥</kbd> | Przejście po wszystkich elementach |
| <kbd>Return</kbd> lub <kbd>Space</kbd> | Wybór |
| <kbd>⌘</kbd><kbd>T</kbd> | Nowa karta |
| <kbd>⌘</kbd><kbd>,</kbd> | Ustawienia |
| <kbd>⌘</kbd><kbd>Q</kbd> | Zakończenie Zembila |
| <kbd>Esc</kbd> | Zamknięcie panelu |

Gdy panel się zamyka, klawiatura wraca tam, gdzie była. Klawisz przytrzymany, by zamknąć panel, np. <kbd>Esc</kbd>, nie trafia do terminalu za nim.

## Klasyczne menu

Kliknij ikonę prawym przyciskiem albo z klawiszem Control, aby otworzyć zwykłe menu z tymi samymi opcjami:

- **Pokaż panel** albo **Ukryj panel**, z klawiszem po nazwie, np. „Pokaż panel (F1)”
- **Ustawienia…**
- **Wycisz dźwięki** albo **Włącz dźwięki**
- **Pokaż agentów** (<kbd>⇧</kbd><kbd>⌘</kbd><kbd>A</kbd>)
- **Przewodnik po Zembil** i **Zembil — informacje**
- **Sprawdź uaktualnienia…**
- **Zakończ Zembil**

Karty z wieściami, te same, które pokazuje notch, są wymienione na górze. Problem z klawiszem albo czekające uaktualnienie dostają własny wiersz.

![Klasyczne menu ikony Zembila: Pokaż panel (F1), Ustawienia…, Pokaż agentów, Przewodnik po Zembil, Zembil — informacje i Zakończ Zembil](/img/docs/pl/menu-classic.webp "Kliknij ikonę Zembila prawym przyciskiem.")

## Element kont

Gdy włączysz konta Claude (Ustawienia → **Konta Claude** → **Przełączanie kont**), obok ikony Zembila pojawi się druga ikona. Pokazuje użycie konta Claude, którego Claude Code teraz używa, a kliknięcie otwiera panel kont. Aby ją ukryć, wyłącz **Pokaż na pasku menu** w tej samej sekcji; wiersz kont w panelu Zembila nadal otwiera panel kont. Wszystko na ten temat znajdziesz na stronie [Konta Claude](/docs/claude-accounts/).

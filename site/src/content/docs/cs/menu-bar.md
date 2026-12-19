---
title: Řádek nabídek
description: "Ikona Zembilu v řádku nabídek: její rozbalovací okno, její nabídka a položka účtů."
section: app
order: 1
---

Zembil nemá ikonu v Docku. Jeho domovem je netopýr v řádku nabídek: odtud se dostanete ke všemu, i když si nevzpomenete na klávesu.

Ikona je vždy netopýr. Jak se daří vašim panelům (běží dlouhý příkaz, agent na vás čeká, sestavení selhalo), ukazuje [výřez](/docs/notch/), na displeji bez výřezu malá kapsle uprostřed řádku nabídek.

## Rozbalovací okno Zembilu

Klikněte na ikonu a zavěsí se z ní skleněné okno. Odshora:

- **Záhlaví**: název a verze Zembilu a klávesa, která terminál zobrazí a skryje („**F1** zobrazí a skryje“). Reproduktor vpravo ztlumí a zapne [zvuky](/docs/sounds/) Zembilu. Okno přitom zůstane otevřené.
- **Zobrazit Zembil** vysune terminál; když je vysunutý, tlačítko ukazuje **Skrýt Zembil**.
- **Nový panel** otevře nový panel a zobrazí Zembil. **Nastavení** otevře okno nastavení. **Agenti** otevře [přehled agentů](/docs/agents-dashboard/) na kartě, kterou jste vybrali naposledy.
- **Panely**: všechny otevřené panely se stavem vpravo, například „běží“, „čeká na vás“, „hotovo“ nebo „selhalo“. Aktuální panel je tučně. Kliknutím na řádek zobrazíte Zembil s tímto panelem. Pokud má panel [podokna](/docs/splits/), která jsou také zaneprázdněná, každé dostane pod panelem vlastní menší řádek. Při více než 8 řádcích se seznam posouvá.
- **Účty Claude**, když je tato funkce zapnutá: aktivní účet s využitím, například „5 h 64 % · týden 41 %“. Kliknutím otevřete panel účtů. Viz [Účty Claude](/docs/claude-accounts/).
- **Dole**: **Zkontrolovat aktualizace…**, **O aplikaci**, **Prohlídka** (spustí prohlídku znovu) a **Ukončit**. **O aplikaci** otevře část O aplikaci v okně nastavení.

![Rozbalovací okno Zembilu pod ikonou v řádku nabídek: Zobrazit Zembil, dlaždice Nový panel, Nastavení a Agenti, tři panely se stavy, využití účtu Claude a dole Zkontrolovat aktualizace…, O aplikaci, Prohlídka a Ukončit](/img/docs/cs/menu-panel.webp "Klikněte na ikonu Zembilu.")

Někdy vám horní část okna řekne víc:

- **Problém s klávesou**: místo „F1 zobrazí a skryje“ se objeví oranžové varování, například „F1 používá jiná aplikace“, s tlačítky **Použít F2** a **Změnit zkratku…**. Viz [Globální klávesa](/docs/global-key/#když-klávesu-už-používá-jiná-aplikace).
- **Aktualizace**, která čeká, dostane řádek pod záhlavím: „Zembil 1.0.1 je připraven“ s tlačítkem **Restartovat**, nebo, když je automatická instalace vypnutá, „K dispozici je Zembil 1.0.1“ s tlačítkem **Zobrazit aktualizaci**. Viz [Aktualizace](/docs/updates/).

Okno zavřete dalším kliknutím na ikonu, kliknutím kamkoli jinam nebo klávesou <kbd>Esc</kbd>. Okno terminálu zůstane, kde bylo: otevření tohoto okna ho nikdy samo nevysune.

## Klávesnice v rozbalovacím okně

Okno si po otevření hned vezme klávesnici, takže ho můžete používat bez myši:

| Klávesy | Co dělají |
|---|---|
| <kbd>↑</kbd> <kbd>↓</kbd> | Přechod z řádku na řádek |
| <kbd>←</kbd> <kbd>→</kbd> | Pohyb po řádku, například mezi třemi dlaždicemi |
| <kbd>⇥</kbd> a <kbd>⇧</kbd><kbd>⇥</kbd> | Procházení všech položek |
| <kbd>Return</kbd> nebo <kbd>Space</kbd> | Výběr |
| <kbd>⌘</kbd><kbd>T</kbd> | Nový panel |
| <kbd>⌘</kbd><kbd>,</kbd> | Nastavení |
| <kbd>⌘</kbd><kbd>Q</kbd> | Ukončit Zembil |
| <kbd>Esc</kbd> | Zavřít okno |

Když se okno zavře, klávesnice se vrátí tam, kde byla. Klávesa, kterou podržíte k zavření okna, například <kbd>Esc</kbd>, se nedostane do terminálu za ním.

## Klasická nabídka

Klikněte na ikonu pravým tlačítkem nebo s klávesou Control a otevře se obyčejná nabídka se stejnými volbami:

- **Zobrazit okno** nebo **Skrýt okno**, s klávesou za názvem, tedy „Zobrazit okno (F1)“
- **Nastavení…**
- **Ztlumit zvuky** nebo **Zapnout zvuky**
- **Zobrazit agenty** (<kbd>⇧</kbd><kbd>⌘</kbd><kbd>A</kbd>)
- **Prohlídka Zembilu** a **O aplikaci Zembil**
- **Zkontrolovat aktualizace…**
- **Ukončit Zembil**

Nahoře jsou uvedené panely se zprávami, tytéž, které ukazuje výřez. Problém s klávesou nebo čekající aktualizace dostane vlastní řádek.

![Klasická nabídka ikony Zembilu: Zobrazit okno (F1), Nastavení…, Zobrazit agenty, Prohlídka Zembilu, O aplikaci Zembil a Ukončit Zembil](/img/docs/cs/menu-classic.webp "Klikněte na ikonu Zembilu pravým tlačítkem.")

## Položka účtů

Když zapnete účty Claude (Nastavení → **Účty Claude** → **Přepínání účtů**), objeví se vedle ikony Zembilu druhá ikona. Ukazuje využití účtu Claude, který Claude Code právě používá, a kliknutím na ni otevřete panel účtů. Chcete-li ji skrýt, vypněte **Zobrazit v řádku nabídek** ve stejné části; řádek účtů v rozbalovacím okně Zembilu panel účtů dál otevírá. Vše o ní najdete na stránce [Účty Claude](/docs/claude-accounts/).

---
title: Panely
description: Otevírejte, přesouvejte, přejmenovávejte a zavírejte panely a sledujte, co v každém běží.
section: terminal
order: 2
---

## Otevření panelu

Stiskněte <kbd>⌘</kbd><kbd>T</kbd> nebo klikněte na **+** vedle panelů. **Nový panel** najdete také v nabídce panelu po kliknutí pravým tlačítkem a v rozbalovacím okně Zembilu v řádku nabídek, které zároveň Zembil zobrazí.

Nový panel se otevře hned za panelem, ve kterém jste, ve stejné složce jako jeho shell. Když Zembil tu složku nezná, panel začne ve vaší domovské složce.

![Řada šesti panelů, každý s malou značkou toho, co v něm běží, třeba agent, editor nebo točící se kroužek u běžících testů](/img/docs/tabs-strip.webp "Každý panel ukazuje, co v něm běží.")

## Přecházení mezi panely

| Klávesy | Panel |
|---|---|
| <kbd>⌘</kbd><kbd>1</kbd> … <kbd>⌘</kbd><kbd>9</kbd> | První až devátý panel |
| <kbd>⌃</kbd><kbd>⇥</kbd> nebo <kbd>⇧</kbd><kbd>⌘</kbd><kbd>]</kbd> | Další panel |
| <kbd>⌃</kbd><kbd>⇧</kbd><kbd>⇥</kbd> nebo <kbd>⇧</kbd><kbd>⌘</kbd><kbd>[</kbd> | Předchozí panel |

Další a předchozí jdou dokola: po posledním panelu přijde první.

S každým dalším panelem se panely zužují. Kdyby už byly příliš úzké, řada se místo toho začne posouvat. Posouvejte ji kolečkem myši nebo trackpadem; tam, kde čekají další panely, okraje řady blednou. Objeví se tlačítko s počtem panelů: otevře **Všechny panely**, seznam všech panelů seskupených podle toho, co dělají (**Čeká na vás**, **Běží**, **Hotovo** a **Ostatní**). Když na vás čeká nebo selhal panel, který nevidíte, tlačítko dostane značku.

Panely najdete i v rozbalovacím okně Zembilu v řádku nabídek. Kliknutím na některý zobrazíte Zembil s tímto panelem.

## Změna pořadí a vytažení

Panel přesunete tažením po řadě; ostatní panely uhnou. Stisknutím <kbd>Esc</kbd> během tažení ho vrátíte zpět.

Když panel vytáhnete z řady dolů, stane se z něj malý štítek, který sleduje ukazatel. Pusťte ho na terminál a připojí se k zobrazenému panelu jako rozdělení: [Rozdělení a rozvržení](/docs/splits/). Jediný panel vytáhnout nelze.

## Přejmenování panelu

Dvakrát klikněte na název panelu, nebo na panel klikněte pravým tlačítkem a vyberte **Přejmenovat…**. Napište název a stiskněte <kbd>Return</kbd>; název uloží i <kbd>Tab</kbd> nebo kliknutí jinam. <kbd>Esc</kbd> ponechá starý název.

Název platí, dokud panel nezavřete, a používá ho i výřez, seznam **Všechny panely** a rozbalovací okno v řádku nabídek. K automatickému názvu se vrátíte, když název smažete, nebo když v nabídce panelu vyberete **Vrátit automatický název**.

Co automatický název ukazuje (program, složku, cestu), je na vás: [Název panelu](/docs/themes/#název-panelu).

## Co panel ukazuje

Vlevo na každém panelu je malá značka:

- **Značka nástroje**, dokud v panelu běží nástroj, který Zembil zná: Claude Code, Codex, npm, cargo, docker, kubectl, ssh, git, vim a mnoho dalších. Viz [Claude Code a další agenti](/docs/ai-agents/).
- **Kroužek**, když program hlásí svůj postup (kroužek se plní) nebo když pracuje agent jako Claude Code (kroužek se točí).
- **Otazník**, když na vás program čeká, například když agent žádá o schválení. Vpravo na panelu stojí slovo „čeká“.
- **Fajfka** nebo **křížek**, když tah agenta nebo příkaz skončil úspěšně nebo selhal, zatímco jste se na panel nedívali. Příkaz se počítá, jen když běžel aspoň **Min. doba** (Nastavení → **Výřez**, 10 sekund, pokud ji nezměníte). Značka zmizí, když panel otevřete.

Tečka vpravo znamená, že program zazvonil nebo poslal oznámení, zatímco jste se na panel nedívali. Panel s rozdělením má vedle názvu malou značku podokna a jeho značky mluví za nejnaléhavější podokno: nejdřív to, které na vás čeká, pak to, které selhalo, a pak to, které pracuje.

Podržte ukazatel nad panelem a uvidíte celý jeho název, složku a příkaz, který v něm běží. Když v panelu běží agent, první řádek uvádí i jeho název.

## Prostředky

Malý ukazatel na panelu ukazuje, jak usilovně jeho programy pracují. Podržte ukazatel myši nad ním, nebo klikněte na panel pravým tlačítkem a vyberte **Prostředky…**, a otevře se karta s těmito údaji:

- CPU za poslední minutu jako křivka a teď jako velké číslo (**Nečinný**, když nic nepracuje);
- paměť, stejné číslo, jaké ukazuje Monitor aktivity;
- GPU, když ho panel používá;
- počet procesů, běžící příkaz a od kdy běží, a procesy, které spotřebují nejvíc;
- jeden řádek pro každé podokno, když panel obsahuje rozdělení.

![Karta prostředků panelu: CPU za poslední minutu, paměť, procesy a ty nejvytíženější z nich](/img/docs/cs/resources-card.webp "Prostředky…")

Karta se zavře, když z ní ukazatel odjede. Kliknutím na ukazatel ji necháte otevřenou; zavřete ji kliknutím mimo, dalším kliknutím na ukazatel nebo klávesou <kbd>Esc</kbd>.

Ukazatel se obvykle zobrazuje na panelu, ve kterém jste, a na panelu pod ukazatelem myši. Panel, jehož programy 10 sekund spotřebovávají zhruba celé jádro CPU nebo víc než 4 GB paměti, dostane jantarový ukazatel, ať je v řadě kdekoli. Znovu zešedne, jakmile 5 sekund zůstanou pod 0,7 jádra a 3,2 GB. Na úzkých panelech se ukazatel zobrazí, jen když je jantarový, a na velmi úzkých vůbec; kartu pak otevřete z nabídky panelu.

Zembil měří, jen když okno vidíte: každých 5 sekund a každou sekundu, když je otevřená karta. Procesy spuštěné jako správce (`sudo`) změřit nelze; karta uvádí, kolik jich je. Karta nemá tlačítko pro zastavení procesu.

## Zavírání panelů

| Klávesy | Co se zavře |
|---|---|
| <kbd>⌘</kbd><kbd>W</kbd> | Podokno, ve kterém jste; u posledního podokna panel |
| <kbd>⌥</kbd><kbd>⌘</kbd><kbd>W</kbd> | Všechny ostatní panely |
| <kbd>⌃</kbd><kbd>⌘</kbd><kbd>W</kbd> | Panely vpravo |
| <kbd>⌃</kbd><kbd>⌥</kbd><kbd>⌘</kbd><kbd>W</kbd> | Panely vlevo |
| <kbd>⇧</kbd><kbd>⌘</kbd><kbd>W</kbd> | Všechny panely |

Můžete také kliknout na **✕**, které se na panelu objeví pod ukazatelem, kliknout na panel prostředním tlačítkem myši, nebo použít nabídku panelu po kliknutí pravým tlačítkem: **Zavřít panel**, **Zavřít ostatní panely**, **Zavřít panely vpravo**, **Zavřít panely vlevo** a **Zavřít všechny panely**.

Pokud v tom, co zavíráte, ještě běží příkaz, zatím se nic nezavře. Krátká poznámka příkaz pojmenuje, například „‚npm run dev‘ běží. Chcete-li ho ukončit, stiskněte znovu ⌘W.“ Pokud totéž zopakujete během několika sekund, zavře se i tak.

Když zavřete poslední panel, okno vyjede nahoru a příště v něm čeká nový panel.

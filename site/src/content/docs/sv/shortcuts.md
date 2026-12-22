---
title: Kortkommandon
description: Alla tangenter som Zembil känner till, på ett ställe.
section: app
order: 4
---

<!--
Writer notes (not shown on the page).
Sources in the app repository: preview/Sources/TerminalPreview/AppController.swift (handleShortcut); preview/Sources/TerminalPreview/AppController+Settings.swift; preview/Sources/SplitKit/SplitPreset.swift; docs/v2/smart.md; docs/v2/smartcard.md; docs/v2/zembilpanel.md; docs/v2/hotkey.md.
Checked against the code: handleShortcut (every panel key; digits, brackets and = by position; ⌘O and ⌘Y pass through to
SmartKit), once() (a held key does not repeat; with the settings open ⌘W only closes them), AppController+Tabs (close
rules, 4 s / 5 s second press, new tab after the current one), ChromeView.handleKey (what Esc closes, arrows in the tab
list and position menu), TabNameField (Return/Tab keep, Esc cancels), AppController+Menu (tab menu, close keys shown),
smart.md (⌘ gestures), smartcard.md (card and ⌘Y list keys), zembilpanel.md (menu bar panel keys), agents.md (dashboard
← → Home End), accounts.md (accounts panel keys). No main menu (accessory app): ⌘Q only in the menu bar panel.
-->

Zembils tangenter fungerar medan panelen är nedfälld och har tangentbordet. Tangenter som Zembil inte använder går vidare till terminalen och programmet som körs i den, så de vanliga terminaltangenterna, som <kbd>⌘</kbd><kbd>C</kbd> och <kbd>⌘</kbd><kbd>V</kbd> för kopiera och klistra in, fungerar som du väntar dig.

Att öppna, stänga, dela och välja layout upprepas inte medan du håller ned tangenterna: håller du ned <kbd>⌘</kbd><kbd>T</kbd> öppnas en flik, inte tio.

## Överallt

| Tangenter | Det här gör de |
|---|---|
| <kbd>F1</kbd> | Visa eller göm Zembil, från vilken app som helst. Det är standardvalet; du kan ändra det i Inställningar → **Kortkommandon** ([Den globala tangenten](/sv/docs/global-key/)). |

## Panelen

| Tangenter | Det här gör de |
|---|---|
| <kbd>⌘</kbd><kbd>,</kbd> | Öppna inställningsfönstret, eller ta fram det |
| <kbd>⇧</kbd><kbd>⌘</kbd><kbd>A</kbd> | Öppna [agentöversikten](/sv/docs/agents-dashboard/) bredvid dina rutor, eller stäng den |
| <kbd>Esc</kbd> | Stäng det som Zembil har öppet överst: ett fäst resurskort, fliklistan eller positionsmenyn. När inget av Zembils är öppet går <kbd>Esc</kbd> till terminalen. |

## Flikar

| Tangenter | Det här gör de |
|---|---|
| <kbd>⌘</kbd><kbd>T</kbd> | Ny flik, direkt efter den aktuella, i mappen för rutan du står i |
| <kbd>⌘</kbd><kbd>W</kbd> | Stäng rutan du står i; med den sista rutan, fliken. I agentöversikten stängs översikten |
| <kbd>⌥</kbd><kbd>⌘</kbd><kbd>W</kbd> | Stäng andra flikar |
| <kbd>⌃</kbd><kbd>⌘</kbd><kbd>W</kbd> | Stäng flikar till höger |
| <kbd>⌃</kbd><kbd>⌥</kbd><kbd>⌘</kbd><kbd>W</kbd> | Stäng flikar till vänster |
| <kbd>⇧</kbd><kbd>⌘</kbd><kbd>W</kbd> | Stäng alla flikar |
| <kbd>⌘</kbd><kbd>1</kbd> … <kbd>⌘</kbd><kbd>9</kbd> | Gå till flik 1 till 9 |
| <kbd>⌃</kbd><kbd>⇥</kbd> eller <kbd>⇧</kbd><kbd>⌘</kbd><kbd>]</kbd> | Nästa flik |
| <kbd>⌃</kbd><kbd>⇧</kbd><kbd>⇥</kbd> eller <kbd>⇧</kbd><kbd>⌘</kbd><kbd>[</kbd> | Föregående flik |
| <kbd>↩</kbd> eller <kbd>⇥</kbd> | Medan du byter namn på en flik: behåll namnet |
| <kbd>Esc</kbd> | Medan du byter namn på en flik: behåll det gamla namnet |

Om ett kommando fortfarande körs i det du stänger frågar Zembil först och stänger ingenting. Tryck på samma tangenter igen inom några sekunder för att stänga ändå. När du stänger den sista fliken fälls panelen upp och en ny flik väntar till nästa gång.

I inställningsfönstret stänger <kbd>⌘</kbd><kbd>W</kbd> eller <kbd>Esc</kbd> fönstret, och <kbd>⌘</kbd><kbd>1</kbd> till <kbd>⌘</kbd><kbd>9</kbd> väljer ett avsnitt.

## Delningar

| Tangenter | Det här gör de |
|---|---|
| <kbd>⌘</kbd><kbd>D</kbd> | Dela åt höger |
| <kbd>⇧</kbd><kbd>⌘</kbd><kbd>D</kbd> | Dela nedåt |
| <kbd>⌘</kbd><kbd>]</kbd> | Nästa ruta |
| <kbd>⌘</kbd><kbd>[</kbd> | Föregående ruta |
| <kbd>⌥</kbd><kbd>⌘</kbd> och en pil | Gå till rutan åt det hållet |
| <kbd>⌃</kbd><kbd>⌘</kbd> och en pil | Flytta kanten på rutan du står i |
| <kbd>⇧</kbd><kbd>⌘</kbd><kbd>↩</kbd> | Zooma rutan så att den fyller fliken, eller ta tillbaka de andra |
| <kbd>⌃</kbd><kbd>⌘</kbd><kbd>=</kbd> | Ge alla rutor lika mycket plats |
| <kbd>Esc</kbd> | Medan du drar i en avdelare: lägg tillbaka allt |

## Layouter

| Tangenter | Layout |
|---|---|
| <kbd>⌥</kbd><kbd>⌘</kbd><kbd>1</kbd> | 2 kolumner |
| <kbd>⌥</kbd><kbd>⌘</kbd><kbd>2</kbd> | 3 kolumner |
| <kbd>⌥</kbd><kbd>⌘</kbd><kbd>3</kbd> | 4 fjärdedelar |
| <kbd>⌥</kbd><kbd>⌘</kbd><kbd>4</kbd> | 3 upptill, 3 nedtill |
| <kbd>⌥</kbd><kbd>⌘</kbd><kbd>5</kbd> | Vänster halva, 2 till höger |
| <kbd>⌥</kbd><kbd>⌘</kbd><kbd>6</kbd> | Vänster halva, 3 till höger |
| <kbd>⌥</kbd><kbd>⌘</kbd><kbd>7</kbd> | Övre halva, 2 under |
| <kbd>⌥</kbd><kbd>⌘</kbd><kbd>8</kbd> | Övre halva, 3 under |

Mer om rutor och layouter: [Delningar och layouter](/sv/docs/splits/).

## Sökvägar, länkar och förhandsvisningskortet

De här fungerar medan **Smarta sökvägar och länkar** är på i Inställningar → **Smarta länkar** (det är på som standard). Utan <kbd>⌘</kbd> går alla klick och tangenter till programmet som vanligt. Mer: [Sökvägar och länkar](/sv/docs/smart-paths/) och [Förhandsvisningskortet](/sv/docs/preview-card/).

| Tangenter | Det här gör de |
|---|---|
| Håll ned <kbd>⌘</kbd> | Markera sökvägen eller länken under pekaren |
| <kbd>⌘</kbd>-klick | Öppna den: en webblänk i webbläsaren, en bild eller PDF i Förhandsvisning, en mapp i Finder, andra filer i förhandsvisningskortet |
| <kbd>⌘</kbd>-högerklick | Zembils meny för den (Snabbtitt, Visa i Finder, Kopiera sökväg med mera) |
| <kbd>⌥</kbd><kbd>⌘</kbd>-klick | En mapps förhandsvisningskort, när ⌘-klick öppnar mappar i Finder |
| <kbd>⌘</kbd><kbd>O</kbd> | Öppna filen under pekaren i din redigerare, på rätt rad |
| <kbd>⌘</kbd><kbd>Y</kbd> | Lista alla sökvägar och länkar på skärmen; tryck igen för att stänga listan |

I förhandsvisningskortet, när du har klickat i det:

| Tangenter | Det här gör de |
|---|---|
| <kbd>Space</kbd> eller <kbd>Esc</kbd> | Stäng kortet (för video och ljud: <kbd>Space</kbd> spelar och pausar) |
| <kbd>Space</kbd>, <kbd>←</kbd> <kbd>→</kbd>, <kbd>M</kbd> | För video och ljud: spela och pausa, hoppa 5 sekunder, stänga av ljudet |
| <kbd>↑</kbd> <kbd>↓</kbd>, <kbd>Page Up</kbd> <kbd>Page Down</kbd>, <kbd>Home</kbd> <kbd>End</kbd> | Rulla |
| <kbd>⌘</kbd><kbd>F</kbd> | Sök |
| <kbd>⌥</kbd><kbd>Z</kbd> | Bryt långa rader eller inte |
| <kbd>⌘</kbd><kbd>C</kbd>, <kbd>⌘</kbd><kbd>A</kbd> | Kopiera, markera allt |
| <kbd>⌘</kbd><kbd>O</kbd> | Öppna filen i din redigerare |
| <kbd>⌥</kbd><kbd>⌘</kbd><kbd>R</kbd> | Visa filen i Finder |
| <kbd>⌘</kbd><kbd>W</kbd> | Stäng kortet (före allt annat) |
| <kbd>⌘</kbd><kbd>S</kbd> | Spara, medan du redigerar |
| <kbd>⌘</kbd><kbd>Z</kbd>, <kbd>⇧</kbd><kbd>⌘</kbd><kbd>Z</kbd> | Ångra, gör om, medan du redigerar |
| <kbd>Esc</kbd> | Sluta redigera (Zembil frågar först om något inte är sparat) |

Innan du klickar i kortet tar det inga tangenter alls: <kbd>Space</kbd>, <kbd>Esc</kbd> och bokstäver går fortfarande till programmet. När kortet väl har tangenterna stänger <kbd>↩</kbd> och bokstäver det och går vidare till programmet.

I listan för <kbd>⌘</kbd><kbd>Y</kbd>:

| Tangenter | Det här gör de |
|---|---|
| <kbd>↑</kbd> <kbd>↓</kbd> | Välj en rad |
| <kbd>Space</kbd> | Visa eller göm förhandsvisningen av raden |
| <kbd>↩</kbd> | Öppna den |
| <kbd>Esc</kbd> | Stäng listan |

## Menyer och paneler

| Var | Tangenter |
|---|---|
| Fliklistan (**Alla flikar**, antalet flikar bredvid flikarna när alla inte får plats) | <kbd>↑</kbd> <kbd>↓</kbd> för att välja, <kbd>↩</kbd> för att gå dit, <kbd>Esc</kbd> för att stänga |
| Positionsmenyn (knappen till vänster om kugghjulet) | <kbd>←</kbd> <kbd>→</kbd> för att välja, <kbd>↩</kbd> eller <kbd>Esc</kbd> för att stänga |
| Agentöversikten, när den har tangentbordet (klicka i den först) | <kbd>←</kbd> <kbd>→</kbd> mellan dess flikar, <kbd>Home</kbd> och <kbd>End</kbd> för den första och den sista |
| Zembils [menyradspanel](/sv/docs/menu-bar/) | Pilar för att flytta, <kbd>⇥</kbd> och <kbd>⇧</kbd><kbd>⇥</kbd> genom allt, <kbd>↩</kbd> eller <kbd>Space</kbd> för att välja, <kbd>Esc</kbd> för att stänga; <kbd>⌘</kbd><kbd>T</kbd> ny flik, <kbd>⌘</kbd><kbd>,</kbd> inställningar, <kbd>⌘</kbd><kbd>Q</kbd> avsluta Zembil |
| Panelen [Claude-konton](/sv/docs/claude-accounts/) | <kbd>↑</kbd> <kbd>↓</kbd> mellan konton, <kbd>↩</kbd> eller <kbd>Space</kbd> för att öppna eller stänga ett kort, <kbd>→</kbd> öppnar och <kbd>←</kbd> stänger det, <kbd>⇥</kbd> genom kontrollerna, <kbd>Esc</kbd> för att gå tillbaka eller stänga |

Zembil har ingen appmeny. Om du vill avsluta använder du **Avsluta** i menyradspanelen (<kbd>⌘</kbd><kbd>Q</kbd> fungerar där), eller väljer **Avsluta Zembil** i menyn som visas när du högerklickar på Zembils symbol. Om kommandon fortfarande körs frågar Zembil först.

## Med musen

| Gör så här | Det här händer |
|---|---|
| Dubbelklicka på en flik | Byt namn på den |
| Högerklicka på en flik | Flikens meny, med de färdiga layouterna längst ned |
| Mittenklicka på en flik | Stäng den |
| <kbd>⌥</kbd>-klicka på delningsknappen | Dela nedåt i stället för åt höger |
| Dubbelklicka på en avdelare | Fördela dess rad eller kolumn jämnt |
| Dubbelklicka på en rutas handtag | Zooma rutan |

## Andra tangentbord än engelska

Siffertangenterna, hakparentestangenterna och <kbd>=</kbd> fungerar efter sin plats på tangentbordet, inte efter tecknet de skriver, så de fungerar med alla layouter. På ett svenskt tangentbord är <kbd>]</kbd> och <kbd>[</kbd> tangenterna <kbd>¨</kbd> och <kbd>Å</kbd>: <kbd>⌘</kbd><kbd>¨</kbd> är nästa ruta och <kbd>⇧</kbd><kbd>⌘</kbd><kbd>¨</kbd> nästa flik.

Bokstäver fungerar efter vad de skriver: <kbd>⌘</kbd><kbd>T</kbd> är tangenten som skriver T i din layout.

Inställningar → **Kortkommandon** listar de viktigaste tangenterna, med hakparentestangenterna och <kbd>=</kbd> som de ser ut på ditt tangentbord.

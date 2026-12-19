---
title: Delningar och layouter
description: Dela en flik i rutor, flytta mellan dem och välj en färdig layout.
section: terminal
order: 3
---

<!--
Writer notes (not shown on the page).
Sources in the app repository: docs/v2/split.md; preview/Sources/SplitKit; preview/Sources/SplitKit/SplitPreset.swift; preview/Sources/split-demo.
Pictures: split-layout (how to make them: site/PICTURES.md).
Checked against the code: AppController.handleShortcut (keys by position for ] [ =), AppController+Tabs (split/addPane in the
focused shell's folder, beep without room, closePane, mayClose 4 s, arrange, tab and pane drops, pane to the tab row),
AppController+Menu (Layout at the foot of the tab menu, ⌥⌘1-8 in order), ChromeView (split button, ⌥ turns it to Split Down),
SplitKitStrings (drop labels, preset names), split.md (20 × 4 minimum, 26 pt edge, magnet and ⌘, Esc puts back, double-click
divider, zoom map, handle and close mark, quiet bar).
-->

En flik kan rymma flera terminaler sida vid sida eller ovanför varandra. Var och en är en **ruta**. En ny ruta startar i mappen för rutan du stod i.

![En flik delad i tre rutor: en till vänster och två staplade till höger](/img/docs/split-layout.webp "Tre rutor i en flik.")

## Dela

- <kbd>⌘</kbd><kbd>D</kbd> delar rutan du står i åt höger.
- <kbd>⇧</kbd><kbd>⌘</kbd><kbd>D</kbd> delar den nedåt.
- Delningsknappen uppe till höger i panelen gör samma sak. Klicka för att dela åt höger; håll ned <kbd>⌥</kbd> så blir den **Dela nedåt**.
- Dra en flik till terminalen för att ansluta den till fliken på skärmen, med delningar och allt. Se [Dra och släpp](#dra-och-släpp) nedan.

Varje ruta behåller minst 20 kolumner och 4 rader. När det inte finns plats för en till piper Zembil och ingenting ändras. Gör panelen större eller stäng en ruta först.

## Flytta mellan rutor

| Tangenter | Det här gör de |
|---|---|
| <kbd>⌘</kbd><kbd>]</kbd> | Nästa ruta |
| <kbd>⌘</kbd><kbd>[</kbd> | Föregående ruta |
| <kbd>⌥</kbd><kbd>⌘</kbd> och en pil | Rutan åt det hållet |

Du kan också klicka på en ruta. Rutan som har tangentbordet visar en diskret list uppe i mitten.

> [!NOTE]
> Hakparentestangenterna fungerar efter sin plats på tangentbordet, inte efter tecknet de skriver. På ett svenskt tangentbord är de <kbd>Å</kbd> och <kbd>¨</kbd>, så <kbd>⌘</kbd><kbd>¨</kbd> är nästa ruta. Inställningar → **Kortkommandon** visar tangenterna som de ser ut på ditt tangentbord.

## Ändra storlek på rutor

- Dra i linjen mellan två rutor. Den fäster lätt mot mitten och mot andra avdelare i linje med den; håll ned <kbd>⌘</kbd> medan du drar för att stänga av det. Tryck på <kbd>Esc</kbd> under dragningen för att lägga tillbaka allt.
- <kbd>⌃</kbd><kbd>⌘</kbd> och en pil flyttar kanten på rutan du står i.
- Dubbelklicka på en avdelare för att fördela dess rad eller kolumn jämnt.
- <kbd>⌃</kbd><kbd>⌘</kbd><kbd>=</kbd> ger alla rutor i fliken lika mycket plats.

När en ruta når sin minsta storlek knuffar den nästa ruta framför sig, och de kommer tillbaka när du drar åt andra hållet.

## Zooma en ruta

<kbd>⇧</kbd><kbd>⌘</kbd><kbd>↩</kbd> låter rutan du står i fylla hela fliken. Tryck igen för att ta tillbaka de andra. Medan en ruta är zoomad visas en liten karta över layouten uppe till höger när du rör pekaren; klicka på den för att gå tillbaka.

Du kan också dubbelklicka på en rutas handtag (se nedan).

## Handtaget och stängningsmärket

Flytta pekaren till mitten av en rutas överkant så visas ett litet handtag, med ett stängningsmärke till vänster. En flik med bara en ruta har inget av dem.

- Klicka på stängningsmärket för att stänga rutan.
- Dra i handtaget för att flytta rutan.
- Dubbelklicka på handtaget för att zooma rutan.

<kbd>⌘</kbd><kbd>W</kbd> stänger rutan du står i. När det är den sista rutan stängs fliken med den. Om ett kommando fortfarande körs där frågar Zembil först: tryck på <kbd>⌘</kbd><kbd>W</kbd> igen (eller klicka på stängningsmärket igen) inom några sekunder för att stänga ändå.

## Dra och släpp

Medan du drar visar en glasplatta vart rutan eller fliken hamnar, och dess etikett säger vad som kommer att hända.

**Dra en flik** till terminalen:

- Över ena halvan av en ruta: **Dela åt vänster**, **Dela åt höger**, **Dela uppåt** eller **Dela nedåt**.
- Längs ytterkanten av hela layouten: **Dela längst till vänster**, **Dela längst till höger**, **Dela längst upp** eller **Dela längst ned**.

Fliken du släpper ansluter till fliken på skärmen med sina egna rutor. När du lyfter fliken som visas på skärmen visar panelen fliken du använde före den, så att du kan släppa på den. Om du drar den enda fliken till sig själv stannar den, och ett nytt skal öppnas där du släppte den.

**Dra en ruta** i dess handtag:

- Över halvan av en annan ruta: **Flytta åt vänster**, **Flytta åt höger**, **Flytta upp** eller **Flytta ned**.
- Längs ytterkanten: **Flytta längst till vänster**, **Flytta längst till höger**, **Flytta längst upp** eller **Flytta längst ned**.
- Över mitten av en annan ruta: **Byt plats**.
- Till flikraden: rutan blir en egen flik. Den sista rutan i en flik kan inte lämna den på det här sättet.

Förflyttningar som inte skulle ändra något, och delningar utan plats, erbjuds inte. Släpp någon annanstans så flyger rutan eller fliken tillbaka.

## Färdiga layouter

Åtta layouter ger fliken på skärmen en fast form i ett steg:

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

Du kan också högerklicka på en flik: bilderna under **Layout** finns längst ned i menyn. Peka på en för att se dess namn och tangenter. Layouter som inte får plats i panelen är nedtonade, och deras tangenter piper bara.

Dina rutor fyller layoutens platser i ordning, och tomma platser får nya skal. Om du har fler rutor än platser delar resten på den sista platsen. En layout är bara en startpunkt: efteråt kan du dra, dela och stänga som vanligt.

Medan du drar en flik eller en ruta visas en hylla med **Färdiga layouter**. Släpp på en av dess platser för att ordna fliken i den layouten, med det du drog på just den platsen.

## Relaterat

- [Flikar](/sv/docs/tabs/)
- [Kortkommandon](/sv/docs/shortcuts/)
- [Agentöversikten](/sv/docs/agents-dashboard/) öppnas som en egen ruta bredvid dina skal.

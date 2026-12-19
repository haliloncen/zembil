---
title: Första start och rundturen
description: Vad som händer första gången du öppnar Zembil och hur den korta rundturen visar dig runt.
section: start
order: 2
---

<!--
Writer notes (not shown on the page).
Sources in the app repository: docs/v2/tour.md; preview/Sources/TourKit; preview/Sources/tour-demo/main.swift.
Pictures: tour-first (how to make them: site/PICTURES.md).
Checked against the code: TourStrings.swift (every label), TourGuide.Timing (1 s settle, 3 s / 6 s idle, 8 s aside doubling
to 60 s, 3 h Later), TourTask.isOffered (the island task only with a notch or the capsule), AppController+Tour.swift
(bottom right, bottom left beside the settings, 14 pt inset), TourDirector.launch(atLogin:), StatusMenu (Zembil Tour),
ZembilMenuStrings.tour and SettingsKitStrings.tour ("Tour"). main.swift: accessory app, no Dock icon.
-->

## Första gången du öppnar Zembil

Zembil finns i menyraden. Det har ingen symbol i Dock och inget vanligt fönster: terminalen är en panel som fälls ned från skärmens överkant.

Första gången du öppnar Zembil fälls panelen ned av sig själv, en enda gång, och en liten glaslapp i det nedre högra hörnet säger **Välkommen till Zembil**. Den lappen är början på rundturen.

![Rundturens första lapp i panelens nedre högra hörn: Välkommen till Zembil, tryck på F1 för att gömma panelen, med fladdermusen hängande till vänster och en rad med punkter](/img/docs/sv/tour-first.webp "Rundturen börjar med tangenten som visar och gömmer Zembil.")

Sedan håller sig Zembil i bakgrunden. När det öppnas vid inloggning fälls panelen inte ned och ingen lapp visas; rundturen väntar tills du själv öppnar panelen. Om du vill att Zembil ska starta med din Mac slår du på **Öppna vid inloggning** i Inställningar → **Allmänt**.

> [!TIP]
> <kbd>F1</kbd> visar och gömmer panelen. Om en annan app redan använder F1 när Zembil startar för första gången tar Zembil <kbd>F2</kbd> i stället och berättar det för dig. Läs om hur du byter tangent i [Den globala tangenten](/sv/docs/global-key/).

## Rundturen

Rundturen lär ut genom att du gör saker. Varje lapp ber om en liten sak, och den bockas av när du faktiskt gör den i appen, inte när du klickar på lappen. Ett kort ”Snyggt.” eller ”Bra jobbat.” följer, och nästa lapp kommer när du är redo. En rad med punkter visar hur långt du har kommit.

| Lapp | Vad du gör |
|---|---|
| **Göm och ta fram** (allra första gången **Välkommen till Zembil**) | Tryck på den globala tangenten (<kbd>F1</kbd>) för att gömma panelen och tryck sedan igen. |
| **Öppna en ny flik** | Tryck på <kbd>⌘</kbd><kbd>T</kbd> eller klicka på **+** bredvid flikarna. |
| **Flytta en flik** | Dra en flik åt vänster eller höger längs raden. |
| **Dela vyn** | Dra en flik till terminalens högra kant eller tryck på <kbd>⌘</kbd><kbd>D</kbd>. |
| **Gör plats** | Dra i linjen mellan två rutor eller i panelens nederkant. |
| **Namnge en flik** | Dubbelklicka på en flik och skriv ett namn. |
| **Vad kostar en flik?** | Vila pekaren på den lilla mätaren i en flik. |
| **Notchen håller koll** | Göm panelen och klicka sedan på ön vid notchen. |
| **Öppna inställningarna** | Tryck på <kbd>⌘</kbd><kbd>,</kbd> eller klicka på kugghjulet. |
| **Välj ett tema** | Välj valfritt tema i inställningarna. |
| **Träffa de andra** | Välj en annan maskot eller gör den livligare. |

Det blir elva uppgifter på en Mac med notch. Om ingen av dina skärmar har notch heter uppgiften med ön **Menyraden håller koll**, och du ombeds klicka på kapseln mitt i menyraden i stället. Om du har stängt av den kapseln hoppas uppgiften över. Mer om ön: [Notchen och maskotarna](/sv/docs/notch/).

Om du gör en uppgift innan dess lapp kommer bockar rundturen av den i tysthet och hoppar över den. När allt är klart säger en sista lapp **Allt är klart**; klicka på **Stäng** eller fortsätt bara arbeta.

## Rundturen står aldrig i vägen

- Lappen tar aldrig tangentbordet och täcker aldrig det du skriver.
- Den försvinner så fort du skriver i ett skal eller ett kommando startar, och ingen lapp kommer medan ett kommando körs. Den kommer tillbaka efter en lugn stund: ungefär 8 sekunder första gången, längre för varje gång den fick vika undan, upp till en minut.
- Inställningarna öppnas i ett eget fönster, så anteckningen stannar där den är, nere till höger i panelen.
- Lappar visas bara medan panelen är nedfälld. Dina framsteg sparas, så rundturen fortsätter där du slutade, även efter att du har avslutat Zembil.

## Senare och Visa inte igen

Alla lappar utom den sista har två knappar:

- **Senare** gömmer rundturen i tre timmar, eller tills Zembil startar igen.
- **Visa inte igen** avslutar den för gott. Du kan fortfarande ta tillbaka den själv (se nedan).

## Gå rundturen igen

Vilket som helst av de här visar nästa lapp direkt:

- **Rundtur** längst ned i inställningarnas sidofält.
- **Rundtur** i sidfoten i Zembils menyradspanel (klicka på Zembils symbol i menyraden).
- **Rundtur i Zembil** i menyn som visas när du högerklickar eller Control-klickar på Zembils symbol.

Om du redan hade gjort alla uppgifter börjar rundturen om från början.

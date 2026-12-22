---
title: Smarta sökvägar och länkar
description: Öppna filer, mappar och länkar som visas i terminalen med ⌘-klick.
section: terminal
order: 4
---

<!--
Writer notes (not shown on the page).
Sources in the app repository: docs/v2/smart.md; docs/v2/smartcard.md (the ⌘Y list); preview/Sources/SmartKit (SmartKitStrings,
SmartRouter, SmartScope, Editors); preview/Sources/SettingsKit/Sections/GeneralSection.swift (SmartLinksRow, SmartChoiceRows).
Pictures: smart-list, settings-smart-links (how to make them: site/PICTURES.md).
-->

Kommandon och agenter skriver hela tiden ut filnamn, mappar och webbadresser. I Zembil kan du öppna dem precis där de står, med <kbd>⌘</kbd>. Utan <kbd>⌘</kbd> ändras ingenting: alla klick och tangenter går till programmet i terminalen som förut.

## ⌘-klicka på en sökväg eller länk

Håll ned <kbd>⌘</kbd> och för pekaren över en sökväg eller en webbadress. Zembil kontrollerar att filen eller mappen verkligen finns och markerar den sedan: en färgton med understrykning, pekaren blir en hand och en liten bricka i slutet av raden visar hela sökvägen och vad ett klick kommer att göra. Text som bara ser ut som en sökväg, eller en fil som inte finns, förblir omarkerad.

Klicka på den medan du fortfarande håller ned <kbd>⌘</kbd>:

| Det du klickar på | Det här händer |
|---|---|
| En webblänk (http eller https) | Den öppnas i webbläsaren i bakgrunden, så du stannar i terminalen. |
| En bild eller en PDF | Den öppnas i Förhandsvisning. |
| En mapp | Den öppnas i Finder (det kan du ändra, se [Mappar](#mappar)). |
| Andra filer | Den öppnas i [förhandsvisningskortet](/sv/docs/preview-card/), inne i terminalen. |
| En app, ett program eller ett projektpaket som `.xcodeproj` | Den visas bara i Finder, körs aldrig. |
| En länk av annat slag | Zembil frågar först: ”Öppna den här länken?”, med adressen och appen som skulle öppna den. |

En webblänk frågar också först när adressen kan lura dig: den innehåller ett användarnamn eller lösenord, namnet använder bokstäver som liknar andra, eller texten du ser nämner en annan webbplats än den som öppnas.

Länkar som kan köra kod, som `javascript:` eller `smb:`, öppnas aldrig: brickan säger ”öppnades inte: den här typen av länk kan köra kod”.

Zembil hittar sökvägar i många former: med radnummer (`src/app.ts:12:3`), inom citattecken eller Markdown, uppdelade över två rader, `file://`-adresser och sökvägarna `a/` och `b/` i en git-diff. Relativa sökvägar slås upp från mappen som ditt skal står i och från mappen för programmet som körs i det.

## Öppna en fil i din redigerare

Håll ned <kbd>⌘</kbd> över en fil och tryck på <kbd>O</kbd> (<kbd>⌘</kbd><kbd>O</kbd>). Filen öppnas i din redigerare på raden som terminalen nämnde.

Zembil känner till Visual Studio Code, Cursor, Zed, Sublime Text, Nova, BBEdit, Xcode och TextEdit. Det använder den du har valt under **Redigerare för ⌘O** i Inställningar → **Smarta länkar**; när den inte är installerad används den första i listan som är det. TextEdit öppnar filen utan att gå till raden.

På en länk går <kbd>⌘</kbd><kbd>O</kbd> till programmet i terminalen som vanligt.

## Menyn: ⌘-högerklick

Håll ned <kbd>⌘</kbd> och högerklicka på en markerad sökväg eller länk för att få dess meny. Vad den erbjuder beror på vad du klickade på:

- **En fil**: **Snabbtitt** (förhandsvisningskortet), **Öppna i Visual Studio Code på rad 12** (med din redigerares namn, och raden när terminalen nämnde en), **Visa i Finder**, **Kopiera sökväg**
- **En mapp**: **Snabbtitt**, **Öppna i Finder**, **Ny flik här**, **Kopiera sökväg**
- **En bild eller en PDF**: **Öppna i Förhandsvisning**, **Visa i Finder**, **Kopiera sökväg**
- **En app**: **Visa i Finder**, **Kopiera sökväg**
- **En länk**: **Öppna i webbläsare**, **Kopiera länk**

Om du har markerat text kommer **Kopiera** först. Använd pilarna och <kbd>Return</kbd> för att välja, <kbd>Esc</kbd> för att stänga. Ett vanligt högerklick, utan <kbd>⌘</kbd>, visar fortfarande terminalens vanliga meny.

## Allt på skärmen: ⌘Y

<kbd>⌘</kbd><kbd>Y</kbd> listar alla filer, mappar och länkar på skärmen vid terminalens högra kant, under **På skärmen**. Filer och mappar som ändrats under de senaste 10 minuterna kommer först under **Nyss ändrade**, sedan **Övriga** och sedan **Länkar**.

- <kbd>↑</kbd> och <kbd>↓</kbd> flyttar i listan.
- <kbd>Space</kbd> visar eller gömmer en förhandsvisning av den valda filen bredvid listan.
- <kbd>⌥</kbd><kbd>⌘</kbd><kbd>R</kbd> visar den valda filen i Finder.
- <kbd>Return</kbd> gör det viktigaste för den: kod- och textfiler öppnas i din redigerare, bilder och PDF:er i Förhandsvisning, länkar i webbläsaren, och mappar och andra filer visas i Finder.
- <kbd>Esc</kbd> eller <kbd>⌘</kbd><kbd>Y</kbd> igen stänger listan. Att skriva en bokstav stänger den också, och bokstaven går till programmet.

![Listan På skärmen vid terminalens högra kant, med filerna och länkarna som hittades på skärmen](/img/docs/sv/smart-list.webp "Listan för ⌘Y")

## Över ssh och i andra program

Zembil kontrollerar sökvägar på din Mac, så det är försiktigt där de kan höra till en annan dator:

- **ssh, mosh, et, kubectl, docker, podman, orb och limactl**: bara webblänkar markeras, och brickan nämner programmet, till exempel ”ssh · bara länkar”. Sökvägar där finns på den andra datorn. Samma sak gäller när ditt skal säger att dess mapp finns på en annan dator.
- **tmux**: bara fullständiga sökvägar (`/…` och `~/…`) markeras, eftersom Zembil inte kan avgöra vilken mapp en tmux-ruta står i.
- **Andra program framför**, som vim eller psql: sökvägar markeras med ”lokal:” i brickan, som en påminnelse om att de hittades på den här Macen.

Mappar på nätverksenheter kontrolleras aldrig, så sökvägar där markeras inte. En långsam disk håller aldrig upp terminalen: Zembil ger upp en kontroll som tar för lång tid.

## Tips vid pekning

När pekaren vilar på en sökväg eller länk en stund utan <kbd>⌘</kbd> stryker Zembil under den med en streckad linje. De första gångerna visas också ett litet tips, till exempel ”⌘-klicka för förhandsvisning · ⌘O öppnar i din redigerare” eller ”⌘-klicka för att öppna i Finder”. Efter de första fem tipsen av ett slag ser du högst ett om dagen, och när du väl har använt ⌘-klick på det slaget slutar dess tips. Inget annat ändras: pekaren och programmet beter sig som förut.

Välj hur mycket du ser i Inställningar → **Smarta länkar** → **Tips vid pekning**:

- **Av**: inga tips.
- **Bara linje**: den streckade linjen, inget tips.
- **Linje och tips** (standard).

## Mappar

Inställningar → **Smarta länkar** → **⌘-klick på mapp** avgör vad ett ⌘-klick på en mapp gör:

- **Öppnas i Finder** (standard): mappen öppnas i ett Finder-fönster. Om du vill se mappen i förhandsvisningskortet i stället <kbd>⌥</kbd><kbd>⌘</kbd>-klickar du på den.
- **Visar förhandsvisning**: mappens innehåll visas i [förhandsvisningskortet](/sv/docs/preview-card/), inne i terminalen.

En symbolisk länk till en mapp, som `/tmp`, räknas som en mapp.

![Avsnittet Smarta länkar i inställningarna, med Smarta sökvägar och länkar påslaget, Tips vid pekning, ⌘-klick på mapp och Redigerare för ⌘O](/img/docs/sv/settings-smart-links.webp "Inställningar → Smarta länkar")

## Stäng av funktionen

Stäng av **Smarta sökvägar och länkar** i Inställningar → **Smarta länkar**. Terminalen beter sig då precis som utan funktionen: <kbd>⌘</kbd> markerar ingenting, <kbd>⌘</kbd><kbd>O</kbd> och <kbd>⌘</kbd><kbd>Y</kbd> går till programmet och inga tips visas.

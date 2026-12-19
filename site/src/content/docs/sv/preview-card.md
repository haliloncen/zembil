---
title: Förhandsvisningskortet
description: Titta i en fil utan att lämna terminalen, och gör en snabb ändring.
section: terminal
order: 5
---

<!--
Writer notes (not shown on the page).
Sources in the app repository: docs/v2/smartcard.md; preview/Sources/SmartCardKit; preview/Sources/smart-demo/main.swift.
Pictures: smart-card (how to make them: site/PICTURES.md).
-->

När ett kommando eller en agent skriver ut namnet på en fil kan du titta i den utan att lämna terminalen. Förhandsvisningskortet öppnas inne i panelen, bredvid namnet du klickade på. Det täcker aldrig namnet och ändrar aldrig terminalens storlek.

## Öppna kortet

- <kbd>⌘</kbd>-klicka på en fil som ett kommando skrev ut: källkod, text, Markdown, en tabell, en logg. (Bilder och PDF:er öppnas i stället i Förhandsvisning, och webblänkar i webbläsaren.)
- En mapp öppnas i Finder när du <kbd>⌘</kbd>-klickar på den. Om du vill se vad som finns i den i kortet <kbd>⌥</kbd><kbd>⌘</kbd>-klickar du på den. Eller ställ in **⌘-klick på mapp** på **Visar förhandsvisning** i Inställningar → **Smarta länkar**, så visar ett vanligt <kbd>⌘</kbd>-klick kortet.
- <kbd>⌘</kbd>-högerklicka på en fil eller mapp och välj **Snabbtitt**. (För bilder och PDF:er erbjuder menyn i stället **Öppna i Förhandsvisning**.)
- <kbd>⌘</kbd><kbd>Y</kbd> listar alla sökvägar och länkar på skärmen. Tryck på <kbd>Space</kbd> för att se den valda i kortet.

![Förhandsvisningskortet bredvid terminalen, med en TypeScript-fil och knapparna Redigera och VS Code i rubriken](/img/docs/sv/smart-card.webp "Förhandsvisningskortet")

Hur sökvägar hittas och kontrolleras, och tipsen du ser när du pekar på en: [Smarta sökvägar och länkar](/sv/docs/smart-paths/).

## Vad kortet visar

| Fil | I kortet |
|---|---|
| Kod och text | Texten med radnummer, kod i färg. När kommandot nämnde en rad (`app.ts:45`) är den raden markerad. |
| Markdown, CSV och TSV | **Visning** visar den renderad (CSV och TSV som en tabell med upp till 1 000 rader). **Källa** visar texten. |
| Filer över 12 MB | De sista 5 000 raderna, eller de 5 000 raderna runt raden som nämndes. Skrivskyddad. |
| Bilder | Bilden, i kortets bredd. |
| PDF, ljud, video och andra filer | En förhandsvisning från Snabbtitt i macOS. |
| Mappar | De 12 nyaste objekten med storlek och ålder, sedan hur många fler det finns. Gömda filer utelämnas. Dubbelklicka på ett objekt för att öppna det i samma kort. |

Kortet bär terminalens tema och typsnitt.

## Storlek, radbrytning och plats

- **Bredd**: ett kort med text eller kod öppnas så brett som filens längsta rader behöver, upp till ungefär tre fjärdedelar av terminalen. Bilder, mappar och tabeller behåller sin egen storlek.
- **Långa rader**: den runda knappen med returpilen i rubriken, eller <kbd>⌥</kbd><kbd>Z</kbd> när kortet har tangenterna, stänger av och slår på radbrytning. Utan radbrytning hålls långa rader hela och du rullar i sidled. Zembil kommer ihåg valet till nästa kort.
- **Storlek**: dra i valfri kant eller hörn av kortet. Ett text- eller kodkort som du har ändrat storlek på behåller den storleken för nästa kort tills du avslutar Zembil.
- **Plats**: dra kortet i rubriken (inte i knapparna) för att flytta det. Det stannar där medan det är öppet; nästa kort placeras åter bredvid sitt namn.

## Det du skriver stannar i terminalen

Kortet tar inga tangenter förrän du klickar i det. Fram till dess går allt du skriver till programmet i terminalen, som förut, och kortets rubrik säger **Tangenter till terminalen**. Ett kort tar alltså aldrig en tangent som Claude Code eller ditt skal väntade på.

Klicka i kortet så säger rubriken **Mellanslag · Esc stänger**. (Ett smalt kort har inte plats för de orden.) Nu tillhör tangenterna kortet. Medan du inte redigerar gör de så här:

| Tangenter | Det här gör de |
|---|---|
| <kbd>↑</kbd> <kbd>↓</kbd> <kbd>Page Up</kbd> <kbd>Page Down</kbd> <kbd>Home</kbd> <kbd>End</kbd> | Rulla |
| <kbd>⌘</kbd><kbd>F</kbd> | Sök text i filen |
| <kbd>⌘</kbd><kbd>C</kbd>, <kbd>⌘</kbd><kbd>A</kbd> | Kopiera, markera allt |
| <kbd>⌥</kbd><kbd>Z</kbd> | Bryt långa rader eller inte |
| <kbd>⌘</kbd><kbd>O</kbd> | Öppna filen i din redigerare |
| <kbd>Space</kbd> eller <kbd>Esc</kbd> | Stäng kortet |
| <kbd>Return</kbd> eller en bokstav | Stäng kortet och skicka tangenten vidare till programmet |
| <kbd>⌘</kbd><kbd>W</kbd> | Stäng kortet (inte fliken) |

## Öppna den någon annanstans

Knapparna i kortets rubrik beror på filen:

- **VS Code** (<kbd>⌘</kbd><kbd>O</kbd>) öppnar filen i din redigerare, på raden. Knappen behåller det namnet, men den öppnar redigeraren som valts under **Redigerare för ⌘O** i Inställningar → **Smarta länkar**.
- **Öppna i Förhandsvisning** för bilder och PDF:er.
- **Visa i Finder** för mappar, ljud, video och andra filer som inte är text.
- **✕** stänger kortet.

## Redigera och spara

För en snabb rättelse behöver du ingen redigerare:

1. Klicka på **Redigera** eller dubbelklicka på en rad. Markören hamnar på den raden.
2. Skriv. En punkt bredvid filens namn betyder att det finns osparade ändringar.
3. Tryck på <kbd>⌘</kbd><kbd>S</kbd> eller klicka på **Spara**.

<kbd>⌘</kbd><kbd>Z</kbd> ångrar och <kbd>⇧</kbd><kbd>⌘</kbd><kbd>Z</kbd> gör om. Ingenting sparas förrän du trycker på <kbd>⌘</kbd><kbd>S</kbd>. <kbd>Esc</kbd> avslutar redigeringen och frågar först när något inte är sparat.

Filer över 12 MB är skrivskyddade.

## När en agent ändrar filen

Agenter skriver ofta till filen du tittar på. Kortet hänger med:

- **Inga osparade ändringar:** kortet följer filen på disken och blinkar till på den första raden som ändrades (**Uppdaterad · rad 12**).
- **Osparade ändringar:** kortet säger **Ändrad på disken** och erbjuder **Läs in igen**. Läs in igen laddar den nya versionen, och <kbd>⌘</kbd><kbd>Z</kbd> tar tillbaka dina egna ändringar om du vill ha dem.
- **Du trycker på Spara ändå:** Zembil skriver inte över den nyare filen. Kortet säger **Inte sparad: nyare version på disken**. Läs in igen och gör sedan din ändring på nytt.
- **Filen raderades eller flyttades:** kortet säger **Filen finns inte längre**.

Filer över 12 MB följs inte. Öppna kortet igen för att se nya rader.

## Stäng kortet

- När kortet har tangenterna trycker du på <kbd>Space</kbd>, <kbd>Esc</kbd> eller <kbd>⌘</kbd><kbd>W</kbd>. (Innan du klickar i kortet stänger <kbd>⌘</kbd><kbd>W</kbd> rutan, som vanligt.)
- Klicka på **✕**.
- Klicka var som helst i terminalen utanför kortet. Det klicket stänger bara kortet; programmet får det inte.

Om du har osparade ändringar frågar kortet först: **Osparade ändringar**, med **Spara**, **Släng** och **Avbryt**. <kbd>Return</kbd> sparar, <kbd>Esc</kbd> avbryter. Zembil frågar på samma sätt innan du stänger rutan eller fliken som filen kom från, och innan du avslutar.

Att gömma panelen behåller kortet och dina ändringar. De är tillbaka när panelen fälls ned.

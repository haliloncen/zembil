---
title: Teman och utseende
description: Välj ett av 40 teman, ett typsnitt och vad dina flikar ska heta.
section: look
order: 1
---

<!--
Writer notes (not shown on the page).
Sources in the app repository: docs/v2/settings.md (Appearance); preview/Sources/SettingsKit/Model/ThemeCatalog.swift; preview/Sources/SettingsKit (Appearance section).
Pictures: settings-appearance (how to make them: site/PICTURES.md).
Checked in the code (v2-pack9): 40 themes, 28 dark and 12 light (ThemeCatalog + ThemeCatalog+More; dark = background luminance ≤ 0.4);
the closed gallery shows 8 dark and 4 light, a chosen theme from further down takes the last place of its group; default Wombat;
Palette.readable lifts colour 8 to 4:1 and the others to 3:1 (colour 0 stays); font list = installed fixed-pitch families, made once
when the settings are first opened (lazy settingsView); Size 11–20 pt (14), Line spacing 1.1–1.8 (1.4); tab titles SessionKit/TabTitle;
Background, Opacity, Corners and Text contrast are in the Panel section (PanelSection.swift): Blurred by default, Opacity 50–100 % (80 %),
Corners 14–34 pt (26), contrast warning below 7:1 (Contrast.comfortable); Reduce Transparency makes the sheet opaque (SheetView.effectiveMode).
-->

## Välj ett tema

Öppna inställningarna (<kbd>⌘</kbd><kbd>,</kbd>, kugghjulet till höger om flikraden eller **Inställningar** i Zembils menyradspanel) och gå till **Utseende**. Varje tema är en liten levande terminal; klicka på ett så tar alla flikar det direkt. Wombat är standard.

![Inställningar → Utseende: temagalleriet, sedan typsnittet, dess storlek, radavstånd och Fliktitel](/img/docs/sv/settings-appearance.webp "Inställningar → Utseende")

Galleriet visar först tolv teman: åtta mörka under **Mörka** och fyra ljusa under **Ljusa**. **Fler teman** visar alla 40, **Färre teman** går tillbaka till de tolv. Om du har valt ett tema längre ned behåller det en plats bland de tolv, så att du alltid ser ditt val.

| | Teman |
|---|---|
| Mörka, de första åtta | Wombat, Grafit, Nord, Gruvbox Dark, Tokyo Night, Catppuccin Mocha, Rosé Pine, Dracula |
| Mörka, under Fler teman | One Dark, Monokai Pro, GitHub Dark, Solarized Dark, Night Owl, Kanagawa, Everforest, Ayu Dark, Catppuccin Macchiato, Catppuccin Frappé, Rosé Pine Moon, Tokyo Night Storm, Monokai, Ayu Mirage, Material Ocean, SynthWave ’84, Cobalt2, Snazzy, Nightfox, Vesper |
| Ljusa, de första fyra | Gün, Kâğıt, Gruvbox Light, Buz |
| Ljusa, under Fler teman | Catppuccin Latte, GitHub Light, One Light, Solarized Light, Rosé Pine Dawn, Tokyo Night Day, Ayu Light, Everforest Light |

Grafit, Gün, Kâğıt och Buz är Zembils egna; namnen är turkiska för grafit, dag, papper och is. De andra behåller namnen som deras skapare gav dem.

## Ljust och mörkt

Temat bestämmer mer än terminalens färger. Med ett ljust tema blir hela panelen ljus: flikraden, flikmenyerna, agentöversikten och förhandsvisningskortet. Kontrollernas accentfärg är temats egen blå, så den ändras också med temat. Zembils menyradspanel är undantaget: den följer macOS eget ljusa eller mörka utseende, precis som menyraden. Det gäller också inställningsfönstret: det är ljust eller mörkt som macOS är inställt, och bara reglagens accentfärg kommer från temat.

Program skriver ofta sidonoteringar i en blek färg som vissa teman gör nästan osynlig. Zembil lyfter sådana färger precis så mycket att du kan läsa dem och låter resten av temat vara som skaparen ritade det.

## Typsnitt

Under **Text** passerar typsnitten under en glaslins, vart och ett skrivet med sina egna bokstäver. Dra i dem, rulla, använd piltangenterna eller klicka på ett kort; typsnittet som stannar i linsen är det du använder. Listan innehåller de jämnbreda typsnitt som är installerade på din Mac. Zembil läser in den första gången du öppnar inställningarna, så ett typsnitt som du installerar senare visas efter att du har avslutat Zembil och öppnat det igen.

| Reglage | Intervall | Standard |
|---|---|---|
| **Storlek** | 11 till 20 pt | 14 pt |
| **Radavstånd** | 1,1 till 1,8 gånger teckenstorleken | 1,4 |

Dra i ett reglage, eller klicka på dess siffra och skriv ett värde. Dubbelklicka på ett reglage för att gå tillbaka till standardvärdet.

## Fliktitel

Under **Fliktitel** väljer du vad en flik ska heta när du inte har namngett den själv. Exemplet till höger om rubriken visar valet på en flik där `claude` körs.

| Val | Fliken visar |
|---|---|
| **Automatiskt** (standard) | Vad en agents session handlar om, eller vad som annars körs i den, med dess egen titel eller dess kommando; mappen när inget körs |
| **Mapp** | Mappens namn |
| **Sökväg** | Mappens sökväg, förkortad från vänster när det är ont om plats |
| **Program** | Kommandot och mappen, till exempel `pnpm dev · web`; bara mappen när inget körs |

När två flikar skulle få samma titel lägger Zembil till en del av mappens sökväg för att skilja dem åt. Ett namn som du själv ger en flik vinner alltid: [Byt namn på en flik](/sv/docs/tabs/#byt-namn-på-en-flik).

## Bakgrund och opacitet

Hur mycket av skrivbordet som syns genom panelen ställs inte in under **Utseende** utan i Inställningar → **Panel**: **Bakgrund** (**Glas**, **Suddig** eller **Ogenomskinlig**) och **Opacitet**, med **Textkontrast** under dem. Se [Bakgrund och opacitet](/sv/docs/panel/#bakgrund-och-opacitet).

Ett ljust tema över ett mörkt skrivbord, eller tvärtom, kan göra texten svårläst när panelen släpper igenom mycket. **Textkontrast** varnar dig då.

> [!TIP]
> Om du slår på Minska genomskinlighet i Systeminställningar → Hjälpmedel → Skärm är panelen ogenomskinlig vad du än väljer där.

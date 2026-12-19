---
title: Inställningar
description: Öppna inställningarna, hitta rätt i dem och flytta dem till en annan Mac.
section: app
order: 2
---

<!--
Writer notes (not shown on the page).
Sources in the app repository: docs/v2/settingswindow.md; docs/v2/settings.md; preview/Sources/SettingsKit; preview/Sources/LoginItemKit; preview/Sources/LocaleKit.
Pictures: settings-general (how to make them: site/PICTURES.md).
-->

Zembils inställningar öppnas i ett eget fönster, med avsnitten i ett sidofält till vänster. Det finns ingen Spara-knapp: varje ändring gäller direkt, och du ser den medan du gör den.

## Öppna inställningarna

- Tryck på <kbd>⌘</kbd><kbd>,</kbd> medan panelen är nedfälld.
- Eller klicka på kugghjulet i panelens översta list.
- Eller klicka på Zembils objekt i menyraden och välj **Inställningar**.

Inställningsfönstret står för sig självt: det fäller inte ned panelen, och panelen göms och kommer tillbaka efter sina egna regler medan fönstret är öppet. Fönstret öppnas på skärmen du arbetar på, med avsnittet du valde senast, och kommer ihåg sin storlek. Zembil har fortfarande ingen symbol i Dock; hamnar fönstret bakom andra appar tar kugghjulet, <kbd>⌘</kbd><kbd>,</kbd> eller **Inställningar** fram det igen.

Stäng det med den röda knappen, <kbd>⌘</kbd><kbd>W</kbd> eller <kbd>Esc</kbd>. Fönstret är ljust eller mörkt som din Mac är inställd; reglagens accentfärg kommer från ditt terminaltema.

## Avsnitten

Klicka på ett avsnitt i sidofältet, flytta dig där med piltangenterna eller tryck på <kbd>⌘</kbd><kbd>1</kbd> till <kbd>⌘</kbd><kbd>9</kbd>:

| ⌘ | Avsnitt | Vad som finns där | Mer |
|---|---|---|---|
| ⌘1 | **Utseende** | Tema, typsnitt, textstorlek, radavstånd, fliktitel | [Teman och utseende](/sv/docs/themes/) |
| ⌘2 | **Panel** | Position, storlek, hörn, bakgrund, opacitet | [Panelen](/sv/docs/panel/) |
| ⌘3 | **Kortkommandon** | Den globala tangenten och appens egna kortkommandon | [Den globala tangenten](/sv/docs/global-key/), [Kortkommandon](/sv/docs/shortcuts/) |
| ⌘4 | **Notch** | Vad ön visar, maskotarna | [Notchen och maskotarna](/sv/docs/notch/) |
| ⌘5 | **Ljud** | Ett ljud för varje händelse, volymen | [Ljud](/docs/sounds/) |
| ⌘6 | **Smarta länkar** | Smarta sökvägar och länkar, tips, ⌘-klick på en mapp, redigeraren för ⌘O | [Smarta sökvägar och länkar](/docs/smart-paths/) |
| ⌘7 | **Claude-konton** | Kontobyte, kontokorten, menyradsobjektet, automatiskt byte och dess regler | [Claude-konton](/docs/claude-accounts/) |
| ⌘8 | **Allmänt** | Språk, öppna vid inloggning | Nedan |
| ⌘9 | **Om** | Version, uppdateringar och tack | [Uppdateringar](/docs/updates/) |

Längst ned i sidofältet, synliga från varje avsnitt: **Exportera** och **Importera** (se nedan) och **Rundtur**, som startar rundturen igen.

> [!TIP]
> <kbd>Tab</kbd> flyttar mellan kontrollerna. På ett reglage flyttar piltangenterna det, ett dubbelklick återställer startvärdet och ett klick på siffran låter dig skriva in ett värde.

## Allmänt

![Avsnittet Allmänt i inställningsfönstret, med Språk och Öppna vid inloggning](/img/docs/sv/settings-general.webp "Inställningar → Allmänt")

- **Språk**: **System** följer din Macs språk, eller välj ett av Zembils 20 språk. Det nya språket visas nästa gång Zembil öppnas: Zembil startar aldrig om av sig självt, eftersom ett avslut skulle stoppa kommandona som körs i dina flikar.
- **Öppna vid inloggning**: starta Zembil när du loggar in på din Mac. Se nedan.

Valen för uppdateringar finns inte här utan under **Om**: se [Uppdateringar](/sv/docs/updates/).

## Öppna vid inloggning

Slå på **Öppna vid inloggning** så startar Zembil när du loggar in på din Mac. Det startar i tysthet: ingenting visas på skärmen, objektet väntar i menyraden och <kbd>F1</kbd> fungerar som vanligt. Reglaget är av tills du slår på det.

Reglaget visar vad macOS säger, inte en egen inställning i Zembil. Om du tar bort Zembil från inloggningsobjekten i Systeminställningar slås reglaget av även här.

Ibland vill macOS att du först tillåter ett inloggningsobjekt. Då förblir reglaget på och säger **Väntar på ditt godkännande i Systeminställningar.** Klicka på **Öppna Inloggningsobjekt…** och tillåt Zembil i listan som öppnas. Raden försvinner så fort macOS rapporterar godkännandet.

Om macOS vägrar ändringen säger en rad med en varningssymbol **Det gick inte att lägga till Zembil i inloggningsobjekt.** eller **Det gick inte att ta bort Zembil från inloggningsobjekt.** Prova reglaget igen.

## Flytta dina inställningar till en annan Mac

Alla dina inställningar ryms i en liten fil som du kan ta med till en annan Mac eller spara som säkerhetskopia.

**Exportera:**

1. Klicka på **Exportera** längst ned i inställningarnas sidofält.
2. Välj var filen ska sparas. Zembil föreslår ett namn med dagens datum, till exempel `Zembil-inställningar 2026-12-18.json`.

**Importera:**

1. På den andra Macen klickar du på **Importera** och väljer filen. Eller dra filen från Finder till inställningarna: kanten lyser upp och foten säger **Släpp inställningsfilen**.
2. När filen läses in ändras ingenting än. Ett kort visar vad filen skulle ändra, till exempel **Tema** Wombat → Nord, och allt som inte kan användas på den här Macen.
3. Klicka på **Verkställ** för att ta filens inställningar, eller på **Avbryt** för att låta allt vara som det är. Att stänga inställningarna avbryter också.

Efter **Verkställ** säger kortet hur många inställningar som ändrades, och **Ångra** finns kvar i 20 sekunder. **Ångra** återställer bara det som filen ändrade: en inställning som du ändrade för hand efteråt förblir där du satte den.

Filen innehåller dina inställningar och ingenting om dig: inga mappar, inga fliknamn, inget namn på din Mac.

> [!NOTE]
> När den andra Macen saknar något som filen nämner förblir den inställningen som den är, och kortet säger det. Till exempel ett typsnitt som inte är installerat där, ett ljud som inte finns på den Macen eller en global tangent som systemet inte ger Zembil.

Zembil läser bara sina egna inställningsfiler. Det vägrar en fil som inte är en sådan (”Det här är ingen inställningsfil för Zembil.”) eller som är större än 1 MB. En fil från en nyare version av Zembil fungerar också: de inställningar som den här versionen känner till läses in och resten hoppas över.

## Det här följer inte med

Vissa saker hör till en Mac och stannar där:

- **Språk**
- **Öppna vid inloggning**
- Dina sparade Claude-konton och deras ordning. Själva kontoinställningarna, som reglerna för autobyte, följer med.
- Valen för uppdateringar under **Om**

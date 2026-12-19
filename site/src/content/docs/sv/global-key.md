---
title: Den globala tangenten
description: Visa och göm Zembil från vilken app som helst med F1, eller välj en annan tangent.
section: start
order: 3
---

<!--
Writer notes (not shown on the page).
Sources in the app repository: docs/v2/hotkey.md; preview/Sources/HotKeyKit (GlobalHotKey, HotKeyCombo, HotKeyCapture,
HotKeyLaunch, HotKeyKitStrings); preview/Sources/SettingsKit/Sections/ShortcutSection.swift; TerminalPreview/AppController+HotKey.swift.
Pictures: settings-shortcuts (how to make them: site/PICTURES.md).
-->

Zembil har en tangent som fungerar överallt: <kbd>F1</kbd>. Tryck på den i vilken app som helst så fälls terminalpanelen ned från skärmens överkant. Tryck igen så försvinner panelen.

## Tryck på F1

<kbd>F1</kbd> visar panelen om den är gömd och gömmer den om den visas. Det fungerar oavsett vilken app som ligger framför.

Tangenten kräver ingen behörighet: Zembil ber inte om åtkomst till Hjälpmedel eller Indataövervakning. Den fortsätter också att fungera medan en annan app har ett lösenordsfält öppet, då macOS döljer tangentbordet för de flesta appar.

Menyradspanelen påminner dig om tangenten under Zembils namn (”**F1** visar och döljer”), och den klassiska menyn visar den efter **Visa panelen**, till exempel ”Visa panelen (F1)”. Se [Menyraden](/sv/docs/menu-bar/).

> [!NOTE]
> Så länge <kbd>F1</kbd> är Zembils tangent får appen framför den inte. Vissa appar använder <kbd>F1</kbd> för Hjälp. Om du behöver den där väljer du en annan tangent nedan.

## F1 ändrar ljusstyrkan i stället

På många Mac-tangentbord styr den översta raden ljusstyrka, volym och så vidare, och F-tangenterna kräver <kbd>fn</kbd>. Du kan göra något av följande:

- Tryck på <kbd>fn</kbd><kbd>F1</kbd>. På nyare tangentbord är <kbd>fn</kbd> tangenten med jordgloben.
- Eller låt den översta raden skicka F-tangenter: Systeminställningar → Tangentbord → **Kortkommandon…** → **Funktionstangenter**, och slå på **Använd F1, F2 osv. som vanliga funktionstangenter**.

När din Mac kräver <kbd>fn</kbd> står det under tangenten i Zembils inställningar: ”Tryck med fn på den här Macen”.

## Välj en annan tangent

1. Öppna inställningarna: <kbd>⌘</kbd><kbd>,</kbd> medan panelen är nedfälld, eller **Inställningar** i menyradspanelen.
2. Gå till **Kortkommandon**.
3. Under **Visa och göm panelen** klickar du på den stora tangenten (”Klicka för att ändra”).
4. När det står ”Tryck på det nya kortkommandot” trycker du på tangenterna du vill använda.

Den nya tangenten fungerar direkt och sparas.

![Avsnittet Kortkommandon i inställningarna: den stora F1-tangenten under Visa och göm panelen, och under den listan med appens egna kortkommandon](/img/docs/sv/settings-shortcuts.webp "Inställningar → Kortkommandon")

Vilka tangenter du kan använda:

- **F1 till F20** fungerar ensamma eller med <kbd>⌘</kbd>, <kbd>⌥</kbd>, <kbd>⌃</kbd> eller <kbd>⇧</kbd>.
- **Alla andra tangenter** kräver <kbd>⌘</kbd>, <kbd>⌥</kbd> eller <kbd>⌃</kbd>, till exempel <kbd>⌃</kbd><kbd>⌥</kbd><kbd>Space</kbd>. En tangent som en bokstav eller <kbd>Space</kbd>, ensam eller bara med <kbd>⇧</kbd>, skulle göra att den tangenten slutade skriva överallt, så Zembil säger nej till den, till exempel: ”Mellanslag fungerar inte ensam – lägg till ⌘, ⌥ eller ⌃”.

Medan Zembil väntar på den nya tangenten gör den gamla ingenting. Om du vill avbryta utan att ändra något trycker du på <kbd>Esc</kbd>, klickar på **Avbryt** eller klickar på den stora tangenten igen.

Om du har valt en annan tangent tar **Använd F1** ovanför den stora tangenten dig tillbaka till standardvalet.

Om macOS inte godtar en tangent står det under tangenten, till exempel ”⌃⌥Mellanslag kunde inte registreras (fel -50). Prova en annan tangent.”, och Zembil fortsätter att vänta på en annan.

Listan under **I appen** visar Zembils övriga kortkommandon. Dem kan du inte ändra; alla finns på [Kortkommandon](/sv/docs/shortcuts/).

## När en annan app redan använder tangenten

macOS låter två appar ta samma tangent. Ett tryck kan då öppna båda apparna, eller bara den andra. Därför kontrollerar Zembil om en annan app redan har tangenten innan Zembil tar den.

Om det är så tar Zembil tangenten ändå, så att den fortfarande fungerar där den kan, och berättar det för dig:

- **I notchen**, i 30 sekunder: ”F1 används av en annan app”, med **Använd F2** och **Ändra kortkommando…**. Ett klick på kortet öppnar kortkommandoinställningarna.
- **I Inställningar → Kortkommandon**: samma mening i orange under tangenten, med samma två knappar.
- **I menyradspanelen**: en varning i stället för ”F1 visar och döljer”, med samma två knappar. Den klassiska menyn visar ”F1 används av en annan app. Välj ett annat kortkommando…”.

Knapparna:

- **Använd F2** byter direkt till <kbd>F2</kbd> och behåller den. Zembil erbjuder det bara så länge ingen annan app veterligen har <kbd>F2</kbd>.
- **Ändra kortkommando…** öppnar Inställningar → Kortkommandon och väntar på en ny tangent.

Så länge tangenten är delad visar Zembil den inte i sina menyer eller i notchen, eftersom den kanske inte gör det som står. När den andra appen avslutas ber Zembil om tangenten igen. Om den nu är ledig försvinner varningarna och tangenten visas i menyerna igen.

Om notchen inte kan visa varningen (du har stängt av **Visa status när panelen är gömd** i Inställningar → **Notch**, eller din skärm saknar notch och kapseln i menyraden är avstängd) visar panelen den en gång högst upp i terminalen nästa gång den fälls ned.

> [!NOTE]
> Zembil kan bara se appar som tar tangenten som ett kortkommando på det vanliga sättet. Det kan inte se en app som bevakar tangentbordet på andra sätt, och det kan inte avgöra när den översta raden på tangentbordet är inställd på att styra ljusstyrkan (se ovan). Om tangenten också öppnar något annat och Zembil inte säger något väljer du en annan tangent i Inställningar → Kortkommandon.

## När Zembil startar på F2

Första gången Zembil startar försöker det med <kbd>F1</kbd>. Om en annan app redan har <kbd>F1</kbd> tar Zembil <kbd>F2</kbd> i stället, behåller den och säger det en gång i notchen: ”Zembil använder F2” och ”En annan app använder F1”, med **Ändra kortkommando…**. Om <kbd>F2</kbd> också är upptagen stannar Zembil på <kbd>F1</kbd>, delad, och erbjuder bara **Ändra kortkommando…**.

Tidiga förhandsversioner av Zembil använde <kbd>F2</kbd>. Den första starten av en version med <kbd>F1</kbd> flyttar en ensam <kbd>F2</kbd> till <kbd>F1</kbd>, en gång. Andra tangenter som du har valt förblir som de är. Om du vill ha tillbaka <kbd>F2</kbd> väljer du den i inställningarna: flytten körs aldrig igen. Om en annan app har <kbd>F1</kbd> just då stannar Zembil på <kbd>F2</kbd> och säger ”Zembil stannar på F2”.

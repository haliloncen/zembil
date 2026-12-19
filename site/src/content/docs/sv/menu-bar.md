---
title: Menyraden
description: "Zembils symbol i menyraden: dess panel, dess meny och kontoobjektet."
section: app
order: 1
---

<!--
Writer notes (not shown on the page).
Sources in the app repository: docs/v2/zembilpanel.md; preview/Sources/ZembilMenuKit (ZembilMenuStrings, ZembilStatusItem,
ZembilClassicMenu, ZembilMenuView.handleKey); preview/Sources/TerminalPreview (StatusMenu, AppController.perform);
preview/Sources/zembilmenu-demo/main.swift.
Pictures: menu-panel, menu-classic (how to make them: site/PICTURES.md).
-->

Zembil har ingen symbol i Dock. Dess hem är fladdermusen i menyraden: därifrån når du allt, även när du inte kommer ihåg en tangent.

Symbolen är alltid fladdermusen. Hur det går för dina flikar (ett långt kommando körs, en agent väntar på dig, ett bygge misslyckas) visar [notchen](/docs/notch/), eller på en skärm utan notch den lilla kapseln mitt i menyraden.

## Zembil-panelen

Klicka på symbolen så hänger en glaspanel ned från den. Uppifrån:

- **Rubriken**: Zembils namn och version, och tangenten som visar och döljer terminalen (”**F1** visar och döljer”). Högtalaren till höger stänger av och slår på Zembils [ljud](/sv/docs/sounds/). Panelen förblir öppen när du klickar.
- **Visa Zembil** fäller ned terminalen; medan den är nedfälld säger knappen **Göm Zembil**.
- **Ny flik** öppnar en ny flik och visar Zembil. **Inställningar** öppnar inställningsfönstret. **Agenter** öppnar [agentöversikten](/sv/docs/agents-dashboard/), på fliken du valde senast.
- **Flikar**: alla öppna flikar med sitt läge till höger, till exempel ”körs”, ”väntar på dig”, ”klar” eller ”misslyckades”. Den aktuella fliken står i fetstil. Klicka på en rad för att visa Zembil på den fliken. Om en flik har [delade rutor](/sv/docs/splits/) som också arbetar får var och en en egen mindre rad under fliken. Med fler än 8 rader rullar listan.
- **Claude-konton**, medan den funktionen är på: det aktiva kontot med dess användning, till exempel ”5 h 64% · vecka 41%”. Klicka på det för att öppna kontopanelen. Se [Claude-konton](/sv/docs/claude-accounts/).
- **Längst ned**: **Sök efter uppdateringar…**, **Om**, **Rundtur** (startar rundturen igen) och **Avsluta**. **Om** öppnar avsnittet Om i inställningsfönstret.

![Zembil-panelen under symbolen i menyraden: Visa Zembil, rutorna Ny flik, Inställningar och Agenter, tre flikar med sina lägen, ett Claude-kontos användning och längst ned Sök efter uppdateringar…, Om, Rundtur och Avsluta](/img/docs/sv/menu-panel.webp "Klicka på Zembils symbol.")

Ibland berättar panelens överdel mer:

- **Ett problem med tangenten**: en orange varning tar platsen för ”F1 visar och döljer”, till exempel ”F1 används av en annan app”, med **Använd F2** och **Ändra kortkommando…**. Se [Den globala tangenten](/sv/docs/global-key/#när-en-annan-app-redan-använder-tangenten).
- **En uppdatering** som väntar får en rad under rubriken: ”Zembil 1.0.1 är klar” med **Starta om nu**, eller, när automatisk installation är av, ”Zembil 1.0.1 finns” med **Visa uppdatering**. Se [Uppdateringar](/sv/docs/updates/).

Klicka på symbolen igen, klicka någon annanstans eller tryck på <kbd>Esc</kbd> för att stänga panelen. Terminalpanelen stannar där den var: att öppna den här panelen fäller aldrig ned den av sig självt.

## Tangentbordet i panelen

Panelen tar tangentbordet så fort den öppnas, så du kan använda den utan mus:

| Tangenter | Det här gör de |
|---|---|
| <kbd>↑</kbd> <kbd>↓</kbd> | Flytta från rad till rad |
| <kbd>←</kbd> <kbd>→</kbd> | Flytta längs en rad, till exempel de tre rutorna |
| <kbd>⇥</kbd> och <kbd>⇧</kbd><kbd>⇥</kbd> | Gå igenom alla objekt |
| <kbd>Return</kbd> eller <kbd>Space</kbd> | Välj |
| <kbd>⌘</kbd><kbd>T</kbd> | Ny flik |
| <kbd>⌘</kbd><kbd>,</kbd> | Inställningar |
| <kbd>⌘</kbd><kbd>Q</kbd> | Avsluta Zembil |
| <kbd>Esc</kbd> | Stäng panelen |

När panelen stängs går tangentbordet tillbaka dit det var. En tangent som du håller ned för att stänga panelen, som <kbd>Esc</kbd>, når inte terminalen bakom den.

## Den klassiska menyn

Högerklicka på symbolen, eller Control-klicka på den, för att få en enkel meny med samma val:

- **Visa panelen** eller **Göm panelen**, med tangenten efter, till exempel ”Visa panelen (F1)”
- **Inställningar…**
- **Stäng av ljud** eller **Slå på ljud**
- **Visa agenter** (<kbd>⇧</kbd><kbd>⌘</kbd><kbd>A</kbd>)
- **Rundtur i Zembil** och **Om Zembil**
- **Sök efter uppdateringar…**
- **Avsluta Zembil**

Flikarna med nyheter, samma som notchen visar, listas högst upp. Ett problem med tangenten eller en uppdatering som väntar får en egen rad.

![Den klassiska menyn för Zembils symbol: Visa panelen (F1), Inställningar…, Visa agenter, Rundtur i Zembil, Om Zembil och Avsluta Zembil](/img/docs/sv/menu-classic.webp "Högerklicka på Zembils symbol.")

## Kontoobjektet

När du slår på Claude-konton (Inställningar → **Claude-konton** → **Kontobyte**) visas en andra symbol bredvid Zembils. Den visar användningen för Claude-kontot som Claude Code använder just nu, och ett klick öppnar kontopanelen. Om du vill dölja den stänger du av **Visa i menyraden** i samma avsnitt; kontoraden i Zembil-panelen öppnar fortfarande kontopanelen. Allt om det finns på [Claude-konton](/sv/docs/claude-accounts/).

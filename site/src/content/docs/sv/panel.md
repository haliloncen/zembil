---
title: Panelen
description: Var panelen fälls ned, hur stor den är och hur du flyttar den och ändrar storleken.
section: terminal
order: 1
---

<!--
Writer notes (not shown on the page).
Sources in the app repository: docs/v2.md (panel); preview/Sources/PanelKit; preview/Sources/SettingsKit (Panel section).
Pictures: settings-panel (how to make them: site/PICTURES.md).
-->

Panelen är Zembils fönster: en glasskiva som fälls ned från skärmens överkant med dina flikar i. Den svävar ovanför dina andra fönster, på alla skrivbord (Spaces), även över appar i helskärm.

## Visa och göm

- Tryck på <kbd>F1</kbd> i vilken app som helst. Tryck igen för att gömma panelen. Om du vill använda en annan tangent, se [Den globala tangenten](/sv/docs/global-key/).
- Eller klicka på Zembils objekt i menyraden och klicka på **Visa Zembil** (**Göm Zembil** när panelen är nedfälld). Ett högerklick på objektet öppnar den klassiska menyn, med **Visa panelen** och **Göm panelen**.

Panelen förblir nedfälld tills du gömmer den. Den göms inte när du klickar i en annan app, och ett klick bredvid panelen går till fönstret under.

Vill du ha den ur vägen när du fortsätter någon annanstans öppnar du Inställningar → **Panel** och väljer vad den gör **När du byter till en annan app**:

- **Håll öppen** (valt från början): panelen står kvar där den är.
- **Låt en kant synas**: panelen glider till sidan av skärmen och en smal remsa av den blir kvar där. Klicka på remsan eller tryck på <kbd>F1</kbd>, så kommer panelen tillbaka som du lämnade den och du kan börja skriva direkt. Ingenting i din terminal går att läsa på remsan. Över en app i helskärm blir ingen remsa kvar.
- **Göm**: panelen försvinner helt, och <kbd>F1</kbd> tar fram den igen som du lämnade den.

Spotlight, lösenordsfrågor och Zembils egna fönster får inte panelen att försvinna, och du kan fortfarande dra in en fil från en annan app. När du gömmer panelen själv blir ingen remsa kvar.

Att visa panelen gör inte Zembil till den aktiva appen. Panelen tar tangentbordet, men appen du arbetade i ligger kvar framför och behåller sin menyrad.

Om du stänger den sista fliken försvinner panelen med den. En ny flik väntar nästa gång den fälls ned.

## Vilken skärm

Panelen fälls ned på den skärm där pekaren är. Om du vill flytta den till en annan skärm gömmer du den, flyttar pekaren dit och trycker på <kbd>F1</kbd> igen.

Storlekarna sparas som en andel av skärmen, så samma inställning passar både en bärbar skärm och en stor bildskärm.

## Överst, Mitten eller Helskärm

Panelen har tre positioner. Var och en minns sin egen storlek.

| Position | Var den sitter | Storlek från början |
|---|---|---|
| **Överst** | Hänger under menyraden | Full bredd, ungefär två tredjedelar av höjden |
| **Mitten** | Mitt på skärmen | 72 % av bredden, 70 % av höjden |
| **Helskärm** | Fyller skärmen under menyraden | Hela |

Om du vill byta klickar du på positionsknappen i panelens översta list (dess tips säger **Position och storlek**). Tre små skärmar öppnas: klicka på en, eller flytta mellan dem med <kbd>←</kbd> och <kbd>→</kbd>. <kbd>Return</kbd> eller <kbd>Esc</kbd> stänger dem. Panelen glider till sin nya plats.

Du kan också välja position i Inställningar → **Panel**.

## Flytta och ändra storlek för hand

Panelen kan stå var som helst på skärmen, i vilken storlek som helst. Flytta den eller dra i en kant, så förblir den som du lämnar den, även efter att du har gömt den eller avslutat Zembil. Om du vill gå tillbaka väljer du **Överst**, **Mitten** eller **Helskärm**: då får panelen alltid den positionens egen plats och storlek, vad du än har gjort för hand.

- **Flytta**: dra i den tomma delen av den översta listen, bredvid flikarna eller strax under dem. Mitt på skärmen fäster panelen, så att den är enkel att centrera. En panel som är lika bred som skärmen rör sig bara uppåt och nedåt, och i **Helskärm** finns inget utrymme att flytta panelen: gör panelen mindre först.
- **Ändra storlek**: dra i valfri kant eller valfritt hörn. En liten glasdroppe visar var du kan ta tag. Sidan du drar i rör sig och den motsatta sidan står kvar. Håll ned <kbd>⌥</kbd> för att flytta båda samtidigt.
- Höjden ändras i hela textrader, så ingen rad skärs mitt itu. Medan du ändrar storleken visar en mätare hur många kolumner och rader som får plats.
- Den minsta panelen är 28 % av skärmen i varje riktning och aldrig mindre än 40 kolumner × 6 rader. Den största är hela skärmen under menyraden, utom Dock om den alltid syns.
- Dubbelklicka på över- eller nederkanten för att byta till **Helskärm**. Dubbelklicka igen så blir panelen som den var innan.

## Inställningar → Panel

Tryck på <kbd>⌘</kbd><kbd>,</kbd> och välj **Panel**. Allt ändras direkt medan du tittar.

![Avsnittet Panel i inställningarna: en miniatyrskärm med panelen på, valet mellan Överst, Mitten och Helskärm, reglagen för Bredd, Höjd och Hörn, de tre bakgrunderna och reglaget för Opacitet](/img/docs/sv/settings-panel.webp "Inställningar → Panel")

- **Position och storlek** är en miniatyr av din skärm med panelen på. Bredvid rubriken ser du hur många kolumner och rader som får plats. Dra miniatyrpanelen för att flytta den riktiga, eller dra i dess kanter och hörn för att ändra storleken.
- **Position** flyttar panelen till **Överst**, **Mitten** eller **Helskärm**. Ingen av dem är vald så länge panelen står där du har placerat den för hand.
- **Bredd** och **Höjd** visar storleken i punkter på den här skärmen. De ändrar också storleken på den valda positionen. De dras lätt mot halv storlek, full storlek och positionens startstorlek.
- **Hörn** anger hur rundade panelens hörn är, från 14 till 34 pt (26 från början).
- **När du byter till en annan app** (**Håll öppen** från början): se [Visa och göm](#visa-och-göm) ovan.

> [!TIP]
> Dubbelklicka på ett reglage för att återställa det till startvärdet. Klicka på siffran bredvid för att skriva in ett värde.

## Bakgrund och opacitet

**Bakgrund** avgör vad som syns genom panelen:

- **Glas**: klart glas. Skrivbordet syns igenom.
- **Suddig** (standard): skrivbordet syns igenom, suddigt.
- **Ogenomskinlig**: temats egen färg. Ingenting syns igenom.

**Opacitet** anger hur mycket av temats bakgrund som täcker glaset eller suddigheten, från 50 % till 100 % (80 % från början). Lägre värden släpper igenom mer av skrivbordet. Med **Ogenomskinlig** finns inget att ställa in, så reglaget försvinner.

**Textkontrast** visar hur läsbar texten är med det svåraste tänkbara skrivbordet bakom: vitt bakom ett mörkt tema, svart bakom ett ljust. Under 7:1 får den en varningssymbol. Höj **Opacitet** eller välj **Ogenomskinlig** så blir texten lättare att läsa.

Tema, typsnitt och textstorlek finns i Inställningar → **Utseende**: se [Teman och utseende](/sv/docs/themes/).

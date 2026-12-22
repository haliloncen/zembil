---
title: Panelen
description: Var panelen fälls ned, hur stor den är och hur du ändrar storleken.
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

Att visa panelen gör inte Zembil till den aktiva appen. Panelen tar tangentbordet, men appen du arbetade i ligger kvar framför och behåller sin menyrad.

Om du stänger den sista fliken försvinner panelen med den. En ny flik väntar nästa gång den fälls ned.

## Vilken skärm

Panelen fälls ned på den skärm där pekaren är. Om du vill flytta den till en annan skärm gömmer du den, flyttar pekaren dit och trycker på <kbd>F1</kbd> igen.

Storlekarna sparas som en andel av skärmen, så samma inställning passar både en bärbar skärm och en stor bildskärm.

## Överst, Mitten eller Helskärm

Panelen har tre positioner. Var och en minns sin egen storlek och plats.

| Position | Var den sitter | Storlek från början |
|---|---|---|
| **Överst** | Hänger under menyraden | Full bredd, ungefär två tredjedelar av höjden |
| **Mitten** | Mitt på skärmen | 72 % av bredden, 70 % av höjden |
| **Helskärm** | Fyller skärmen under menyraden | Hela |

Om du vill byta klickar du på positionsknappen i panelens översta list (dess tips säger **Position och storlek**). Tre små skärmar öppnas: klicka på en, eller flytta mellan dem med <kbd>←</kbd> och <kbd>→</kbd>. <kbd>Return</kbd> eller <kbd>Esc</kbd> stänger dem. Panelen glider till sin nya plats.

Du kan också välja position i Inställningar → **Panel**.

## Ändra storlek för hand

Peka på vänster- eller högerkanten, nederkanten eller ett nedre hörn. En liten glasdroppe visar var du kan ta tag. Dra i den.

- Sidan du drar i rör sig och den andra står kvar, så panelen kan stå till vänster eller höger på skärmen. Mitt på skärmen fastnar den lätt, så att den är enkel att centrera. Håll ned <kbd>⌥</kbd> för att flytta båda sidorna samtidigt. I **Mitten** rör sig över- och nederkanten alltid tillsammans.
- Höjden ändras i hela textrader, så ingen rad skärs mitt itu.
- Medan du drar visar en mätare hur många kolumner och rader som får plats.
- Den minsta panelen är 28 % av skärmen i varje riktning och aldrig mindre än 40 kolumner × 6 rader. Den största är hela skärmen under menyraden, utom Dock om den alltid syns.
- Drar du i nederkanten på **Helskärm** blir den **Överst**, med samma bredd.
- Dubbelklicka på nederkanten för att byta till **Helskärm**. Dubbelklicka igen för att gå tillbaka till **Överst**.

## Inställningar → Panel

Tryck på <kbd>⌘</kbd><kbd>,</kbd> och välj **Panel**. Allt ändras direkt medan du tittar.

![Avsnittet Panel i inställningarna: en miniatyrskärm med panelen på, valet mellan Överst, Mitten och Helskärm, reglagen för Bredd, Höjd och Hörn, de tre bakgrunderna och reglaget för Opacitet](/img/docs/sv/settings-panel.webp "Inställningar → Panel")

- **Position och storlek** är en miniatyr av din skärm med panelen på. Bredvid rubriken ser du hur många kolumner och rader som får plats. Dra i miniatyrpanelens kanter för att ändra storleken, eller dra panelen uppåt eller nedåt för att flytta den mellan **Överst**, **Mitten** och **Helskärm**.
- **Position** byter mellan **Överst**, **Mitten** och **Helskärm**.
- **Bredd** och **Höjd** visar storleken i punkter på den här skärmen. De dras lätt mot halv storlek, full storlek och positionens startstorlek.
- **Hörn** anger hur rundade panelens hörn är, från 14 till 34 pt (26 från början).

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

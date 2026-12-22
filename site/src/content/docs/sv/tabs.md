---
title: Flikar
description: Öppna, flytta, byt namn på och stäng flikar, och se vad som körs i var och en.
section: terminal
order: 2
---

<!--
Writer notes (not shown on the page).
Sources in the app repository: docs/v2/tabs.md; docs/v2/resources.md; docs/v2/tools.md; preview/Sources/PanelKit (tab strip); preview/Sources/ResourceKit; preview/Sources/TerminalPreview/AppController.swift (handleShortcut).
Pictures: tabs-strip, resources-card (how to make them: site/PICTURES.md).
Checked in the code (v2-pack9): newTab opens in the focused shell's folder (OSC 7) or home, right after the current tab (AppController+Tabs);
⌘1–⌘9 select tab 1–9; ⌃⇥/⇧⌘] and ⌃⇧⇥/⇧⌘[ wrap around; the tab menu (AppController+Menu); a ring only for OSC 9;4 progress or an agent's
"working" report, ✓/✕ only for commands that ran at least the notch's Minimum time while the tab was not seen (SessionKit/TabActivity);
close asks again for running commands (4 s for ⌘W and clicks, 5 s for key groups, 10 s for menu items); resource gauge rules and the
heavy gate (ResourceKit/ResourceUse.swift HeavyGate: 0.9 core or 4 GB for 10 s, below 0.7 core and 3.2 GB for 5 s); looks every 5 s while
the panel shows, every second with the card open, none while hidden.
-->

## Öppna en flik

Tryck på <kbd>⌘</kbd><kbd>T</kbd> eller klicka på **+** bredvid flikarna. **Ny flik** finns också i en fliks högerklicksmeny och i Zembils menyradspanel, som då också visar Zembil.

Den nya fliken öppnas direkt efter fliken du står i, i samma mapp som dess skal. När Zembil inte känner till mappen startar fliken i din hemmapp.

![En flikrad med sex flikar, var och en med ett litet märke för vad som körs i den, till exempel en agent, en redigerare eller en snurrande ring för en testkörning](/img/docs/tabs-strip.webp "Varje flik visar vad som körs i den.")

## Flytta mellan flikar

| Tangenter | Flik |
|---|---|
| <kbd>⌘</kbd><kbd>1</kbd> … <kbd>⌘</kbd><kbd>9</kbd> | Första till nionde fliken |
| <kbd>⌃</kbd><kbd>⇥</kbd> eller <kbd>⇧</kbd><kbd>⌘</kbd><kbd>]</kbd> | Nästa flik |
| <kbd>⌃</kbd><kbd>⇧</kbd><kbd>⇥</kbd> eller <kbd>⇧</kbd><kbd>⌘</kbd><kbd>[</kbd> | Föregående flik |

Nästa och föregående går runt: efter den sista fliken kommer den första.

Flikarna blir smalare ju fler du öppnar. När de skulle bli för smala rullar raden i stället. Rulla den med mushjulet eller styrplattan; kanterna tonas ut där fler flikar väntar. En knapp med antalet flikar visas: den öppnar **Alla flikar**, en lista över alla flikar grupperade efter vad de gör (**Väntar på dig**, **Körs**, **Klar** och **Övriga**). Knappen får ett märke när en flik som du inte ser väntar på dig eller har misslyckats.

Zembils menyradspanel listar också dina flikar. Klicka på en för att visa Zembil på den fliken.

## Ordna om och dra ut

Dra en flik längs raden för att flytta den; de andra flikarna glider undan. Tryck på <kbd>Esc</kbd> medan du drar för att lägga tillbaka den.

Drar du en flik nedåt ut ur raden blir den en liten bricka som följer pekaren. Släpp den på terminalen så ansluter den till fliken på skärmen som en delning: [Delningar och layouter](/sv/docs/splits/). En flik som är ensam kan inte dras ut.

## Byt namn på en flik

Dubbelklicka på en fliks titel, eller högerklicka på fliken och välj **Byt namn…**. Skriv namnet och tryck på <kbd>Return</kbd>; <kbd>Tab</kbd> eller ett klick någon annanstans behåller det också. <kbd>Esc</kbd> behåller den gamla titeln.

Namnet finns kvar tills du stänger fliken, och notchen, listan **Alla flikar** och menyradspanelen använder det också. Om du vill gå tillbaka till den automatiska titeln tömmer du namnet eller väljer **Återgå till automatiskt namn** i flikens meny.

Vad den automatiska titeln visar (programmet, mappen, sökvägen) väljer du själv: [Fliktitel](/sv/docs/themes/#fliktitel).

## Vad en flik visar

Till vänster på varje flik finns ett litet märke:

- **Verktygets märke** medan ett verktyg som Zembil känner till körs i den: Claude Code, Codex, npm, cargo, docker, kubectl, ssh, git, vim och många fler. Se [Claude Code och andra agenter](/sv/docs/ai-agents/).
- **En ring** medan ett program rapporterar sina framsteg (ringen fylls) eller en agent som Claude Code arbetar (ringen snurrar).
- **Ett frågetecken** när ett program väntar på dig, till exempel en agent som ber om godkännande. Ordet ”väntar” står till höger på fliken.
- **En bock** eller **ett kryss** när en agents omgång eller ett kommando lyckades eller misslyckades medan du inte tittade på fliken. Ett kommando räknas bara om det pågick minst **Minsta tid** (Inställningar → **Notch**, 10 sekunder om du inte ändrar det). Märket försvinner när du öppnar fliken.

En punkt till höger betyder att ett program ringde eller skickade en notis medan du inte tittade på fliken. En flik som innehåller en delning visar ett litet rutmärke bredvid titeln, och dess märken talar för den mest brådskande rutan: en som väntar på dig kommer först, sedan en som misslyckades, sedan en som arbetar.

Vila pekaren på en flik för att se hela titeln, mappen och kommandot som körs i den. När en agent körs i fliken nämner den första raden även agenten.

## Resurser

En liten mätare på en flik visar hur hårt dess program arbetar. Vila pekaren på mätaren, eller högerklicka på fliken och välj **Resurser…**, så öppnas ett kort med:

- CPU under den senaste minuten som en linje, och just nu som en stor siffra (**Inaktiv** när inget arbetar);
- minne, samma siffra som Aktivitetskontroll visar;
- GPU, när fliken använder någon;
- antalet processer, kommandot som körs och sedan när, samt de processer som använder mest;
- en rad per ruta, när fliken innehåller en delning.

![Resurskortet för en flik: CPU under den senaste minuten, minne, processer och de mest belastande av dem](/img/docs/sv/resources-card.webp "Resurser…")

Kortet stängs när pekaren lämnar det. Klicka på mätaren för att hålla det öppet; klicka utanför, klicka på mätaren igen eller tryck på <kbd>Esc</kbd> för att stänga det.

Mätaren visas oftast på fliken du står i och på fliken under pekaren. En flik vars program använder ungefär en hel CPU-kärna, eller mer än 4 GB minne, i 10 sekunder får en bärnstensfärgad mätare, var den än ligger i raden. Den blir grå igen när de håller sig under 0,7 kärna och 3,2 GB i 5 sekunder. På smala flikar visas mätaren bara när den är bärnstensfärgad, och på mycket smala inte alls; öppna då kortet från flikens meny.

Zembil mäter bara medan du ser panelen: var 5:e sekund, och varje sekund medan ett kort är öppet. Processer som körs som administratör (`sudo`) kan inte mätas; kortet visar hur många de är. Kortet har ingen knapp för att stoppa en process.

## Stäng flikar

| Tangenter | Det här stängs |
|---|---|
| <kbd>⌘</kbd><kbd>W</kbd> | Rutan du står i; med den sista rutan, fliken |
| <kbd>⌥</kbd><kbd>⌘</kbd><kbd>W</kbd> | Alla andra flikar |
| <kbd>⌃</kbd><kbd>⌘</kbd><kbd>W</kbd> | Flikarna till höger |
| <kbd>⌃</kbd><kbd>⌥</kbd><kbd>⌘</kbd><kbd>W</kbd> | Flikarna till vänster |
| <kbd>⇧</kbd><kbd>⌘</kbd><kbd>W</kbd> | Alla flikar |

Du kan också klicka på **✕** som visas på en flik under pekaren, klicka på fliken med mittenknappen på musen eller använda flikens högerklicksmeny: **Stäng flik**, **Stäng andra flikar**, **Stäng flikar till höger**, **Stäng flikar till vänster** och **Stäng alla flikar**.

Om ett kommando fortfarande körs i det du stänger stängs ingenting än. En kort lapp nämner kommandot, till exempel ”’npm run dev’ körs. Tryck på ⌘W igen för att stänga det.” Gör samma sak igen inom några sekunder för att stänga ändå.

När du stänger den sista fliken fälls panelen upp, och en ny flik väntar till nästa gång.

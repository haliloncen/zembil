---
title: Het agentsdashboard
description: "Zie wat je agents hebben gedaan: sessies, tokens, modellen en projecten, vandaag of over langere tijd."
section: agents
order: 2
---

## Het dashboard openen

Druk op <kbd>⇧</kbd><kbd>⌘</kbd><kbd>A</kbd>, of klik op de grafiekknop rechts van de tabbladrij. In het menubalkpaneel van Zembil is het de tegel **Agents**, in het klassieke menu van het menubalksymbool **Toon agents**; beide laten ook het paneel naar beneden zakken.

Het dashboard opent als deelvenster rechts in het tabblad waarin je zit, zoals een splitsing. Sleep de scheidingslijn om het meer of minder ruimte te geven. Sluit het met dezelfde toets of knop, met het sluitteken van het deelvenster, of met <kbd>⌘</kbd><kbd>W</kbd> als het de focus heeft.

De eerste keer leest Zembil elk sessiebestand dat het vindt en toont het de voortgang ("Bestanden lezen: 120 van 2.848"). Daarna leest het alleen wat er veranderd is, zolang je het dashboard kunt zien, en niets als je het niet ziet.

## Tabbladen

Bovenaan het dashboard staan zijn eigen tabbladen: **Overzicht**, en dan één voor elke agent die in de afgelopen 30 dagen een sessie had of nu draait. Zembil kent Claude Code, Codex, OpenCode, Gemini CLI en Cursor. Een kleine stip op het tabblad van een agent betekent dat een van zijn sessies op dit moment draait.

Klik op een tabblad, of gebruik <kbd>←</kbd> en <kbd>→</kbd> als het dashboard de focus heeft (<kbd>Home</kbd> en <kbd>End</kbd> voor het eerste en het laatste). Het dashboard opent op het tabblad dat je het laatst koos.

## Overzicht

Het Overzicht zet alle agents bij elkaar.

![Het tabblad Overzicht van het agentsdashboard: totalen voor vandaag, 30 dagen en altijd, en daaronder de agents naast elkaar](/img/docs/nl/agents-summary.webp "Overzicht")

Bovenaan zet een tabel **Vandaag**, **30 dagen** en **Altijd** naast elkaar: **Tokens**, **Invoer**, **Uitvoer**, **Gelezen uit cache**, **Naar cache geschreven**, **Cachetreffers**, **Sessies**, **Actieve tijd**, en de **Schatting** als die er is.

Onder **Per agent** stapelt een grafiek de tokens van elke dag per agent, in de kleuren van de agents, en krijgt elke agent een rij: zijn tokens en zijn deel van het totaal, zijn sessies, tokens per sessie, cachetreffers en zijn schatting. De schakelaar naast de titel kiest welke periode de rijen vergelijken: **Vandaag**, **30 dagen** (daar begint hij) of **Altijd**. Klik op een rij, of op **Details ›**, om het tabblad van die agent te openen.

Daaronder volgen de sessies die nu draaien, voor elke agent, en de schatting.

## Eén agent

Het tabblad van een agent toont dezelfde getallen voor die agent alleen.

![Het tabblad Claude Code van het agentsdashboard: tokens vandaag, cachetreffers, sessies die nu draaien en de afgelopen 30 dagen](/img/docs/nl/agents-claude.webp "Het tabblad Claude Code")

- Drie tegels: **Tokens vandaag** (met de nieuwe invoer en de uitvoer eronder), **Cachetreffers** (met wat er vandaag naar de cache is geschreven) en **Nu actief** (met het aantal sessies van vandaag).
- Dezelfde tabel met **Vandaag**, **30 dagen** en **Altijd**.
- **Afgelopen 30 dagen**: een staaf voor elke dag, die van vandaag met **Vandaag** erbij waar het woord past. Daaronder toont **Nieuw** op een eigen schaal alleen de nieuwe invoer en de uitvoer, de tokens die niet uit de cache kwamen. Die zijn een klein deel van het totaal en zouden in de eerste grafiek nauwelijks te zien zijn.
- **Actieve sessies**: elk met zijn map, hoe lang geleden hij begon, zijn model en zijn tokens van vandaag.
- **Modellen** en **Projecten**: tokens per model en per projectmap.
- **Langste sessies**: de drie sessies van de afgelopen 30 dagen met de meeste actieve tijd. Bij elke sessie staat de actieve tijd en hoe lang hij duurde van begin tot eind.
- De schatting.

Je bewaarde Claude-accounts staan niet in het dashboard: hun kaarten staan in Instellingen → **Claude-accounts**. Zie [Claude-accounts](/docs/claude-accounts/).

Het tabblad van Cursor is korter. Cursor bewaart geen tokenaantallen in zijn bestanden, dus het tabblad zegt dat en toont de sessies, hun actieve tijd en de sessies die nu draaien, zonder tokens of schatting.

## Vandaag, 30 dagen en Altijd

- **Vandaag** is vandaag volgens de klok van je Mac, vanaf middernacht.
- **30 dagen** is vandaag en de 29 dagen daarvoor, de dagen van de grafiek.
- **Altijd** is elke sessie in de bestanden die Zembil heeft gelezen, ook Claude Code-bestanden die er nu niet meer zijn (zie hieronder).

Een sessie telt mee in een periode als ze in die periode een antwoord heeft. **Actieve tijd** telt per sessie de uren op waarin het model antwoordde, maar nooit meer dan de tijd van het eerste tot het laatste antwoord van de sessie. Twee agents die in hetzelfde uur bezig zijn, tellen als twee uur.

## Hoe tokens worden geteld

Elk antwoord van een model heeft vier getallen, en Zembil telt ze op:

| | Wat het is |
|---|---|
| **Invoer** | Wat nieuw naar het model is gestuurd, niet uit de cache |
| **Uitvoer** | Wat het model schreef |
| **Naar cache geschreven** | Invoer die het model in zijn promptcache zette |
| **Gelezen uit cache** | Invoer die het model terug uit de cache las, wat veel minder kost |

**Tokens** is de som van de vier. **Cachetreffers** is het deel van alle invoer dat uit de cache kwam.

Elk antwoord telt één keer. Claude Code schrijft een antwoord in zijn bestand één keer voor elk onderdeel (tekst, een toolaanroep, nog een toolaanroep), elke regel met dezelfde getallen; Zembil telt het antwoord, niet de regels. Regels die Claude Code naar een afgesplitste sessie kopieert, tellen niet nog een keer, en het totaal dat een subagent aan zijn ouder terugmeldt ook niet, omdat het eigen bestand van de subagent al geteld wordt. Subagents en workflowagents hebben hun eigen bestanden, en die worden geteld.

Bij Codex, dat het gecachete deel binnen de invoer telt, haalt Zembil het gecachete deel eruit, zodat de vier getallen voor elke agent hetzelfde betekenen.

## Waarom de getallen afwijken van Claude Code's eigen statistieken

Het tabblad Stats van `/usage` in Claude Code en het dashboard van Zembil tellen anders, dus hun totalen komen zelden overeen. Zembil leest de sessiebestanden op je Mac en telt elk antwoord één keer. De Stats van Claude Code:

- **Tellen elk antwoord meerdere keren.** Ze tellen elke regel op waarop een antwoord geschreven is, één per onderdeel. Waar dit gemeten is, kwam dat uit op ongeveer 2,3 keer het echte aantal antwoorden.
- **Laten workflowagents weg.** Zembil telt ze wel.
- **Houden dagen bij waarvan de bestanden weg zijn.** Claude Code verwijdert sessiebestanden na 30 dagen, tenzij je de instelling `cleanupPeriodDays` verandert, en bewaart hun totalen in zijn Stats. Zembil bewaart de getallen van elk Claude Code-bestand dat het heeft gelezen, dus zijn **Altijd** krimpt niet als de bestanden verdwijnen. Maar bestanden die verwijderd waren voordat Zembil ze ooit las, kan het niet tellen, dus dagen van voordat je Zembil installeerde, kunnen ontbreken.

## De schatting

De schatting is wat de tokens zouden kosten tegen de API-lijstprijzen van de modellen, volgens een prijstabel waarvan de datum in de notitie eronder staat ("API-lijstprijzen van 3 nov 2026"). Naar de cache geschreven tokens kosten 1,25 keer de invoerprijs als ze 5 minuten bewaard worden, en 2 keer als ze een uur bewaard worden.

Het is niet je rekening. Abonnementen zoals Claude Pro of Max worden anders gefactureerd, en prijzen veranderen. De tabel bevat alleen Claude-modellen: tokens van andere modellen worden wel geteld, en de notitie zegt hoeveel er geen bekende prijs hebben.

## Wat Zembil leest

Zembil leest de eigen bestanden van de agents op hun gewone plek, en verder niets:

| Agent | Bestanden |
|---|---|
| Claude Code | `~/.claude/projects` |
| Codex | `~/.codex/sessions` |
| OpenCode | `~/.local/share/opencode` |
| Gemini CLI | `~/.gemini/tmp` |
| Cursor | `~/.cursor/chats` |

Zembil haalt er alleen getallen, tijden, modelnamen, sessie-id's en mapnamen uit. Het bewaart of toont nooit de tekst van je berichten, en een project verschijnt alleen met de naam van zijn map. Sessies die ergens anders bewaard worden, zoals een Claude Code-profiel in een andere map (`CLAUDE_CONFIG_DIR`), worden niet geteld.

Zembil bewaart zijn index van deze getallen in `~/Library/Application Support/Zembil/agents-index.plist`, zodat het niet bij elke start alles opnieuw hoeft te lezen. Meer bij [Privacy](/docs/privacy/).

---
title: Privacy
description: Wat Zembil leest, wat het bewaart en wat je Mac verlaat.
section: help
order: 1
---

Zembil is een terminal, dus het ziet wat je typt en wat je opdrachten printen. Dat blijft op je Mac. Op deze pagina staat alles wat Zembil leest, bewaart en verstuurt.

## Geen tracking

Zembil heeft geen analytics, geen telemetrie, geen crashuploads, geen advertenties en geen account. Het houdt niet bij hoe je het gebruikt, en het stuurt niet door wat er in je terminal gebeurt.

## Geen speciale toestemmingen

Zembil vraagt niet om toegang tot Toegankelijkheid, Invoermonitoring of Schermopname. De [globale toets](/docs/global-key/) werkt zonder.

Opdrachten die je in Zembil uitvoert, draaien als deel van Zembil. Wil een opdracht dus bij je map Bureaublad, Documenten of Downloads, een netwerkschijf of verwisselbare schijf, je lokale netwerk, de camera, de microfoon of een andere app, dan vraagt macOS het in naam van Zembil, bijvoorbeeld "Een opdracht die je in de terminal hebt uitgevoerd, wil toegang tot je map Bureaublad." Wat je daar toestaat, geldt voor de opdrachten die je in Zembil uitvoert.

## Wat er over het netwerk gaat

Maar drie dingen, en de laatste twee alleen als je erom vraagt.

**Updates.** Eén keer per dag vraagt Zembil aan `zembil.halil.works` of er een nieuwere versie is. Het verzoek vertelt de server welke versie van Zembil je hebt; het optionele systeemprofiel dat de updater (Sparkle) kan meesturen, staat uit. Een nieuwe versie wordt gedownload van de releases van Zembil op GitHub, en Zembil controleert de handtekening voordat het hem uitpakt. Je kunt ervoor kiezen updates zelf te installeren: zie [Updates](/docs/updates/).

**Claude-accounts**, alleen zolang je ze hebt aangezet in Instellingen → **Claude-accounts**. Zembil vraagt Anthropic dan, met de eigen login van elk bewaard account:

- `api.anthropic.com` naar de gebruikslimieten en het abonnement van elk account,
- `platform.claude.com` om de login te vernieuwen van een bewaard account dat niet in gebruik is, als het gebruik ervan gemeten wordt of voordat Zembil ernaar wisselt.

Zembil vernieuwt nooit de login die Claude Code gebruikt; dat doet Claude Code zelf. Met Claude-accounts uit leest Zembil geen login en stuurt het niets naar Anthropic. Zie [Claude-accounts](/docs/claude-accounts/).

**Webpagina's en Markdown-bestanden in de voorvertoningskaart**, pas nadat je op **Laad** hebt geklikt. Een HTML- of Markdown-bestand dat je in de [voorvertoningskaart](/docs/preview-card/) opent, heeft uit zichzelf geen toegang tot internet. Verwijst het naar internet, dan zegt de kaart dat, en met **Laad** mag alleen deze pagina ophalen wat ze nodig heeft, tot je de kaart sluit; een Markdown-bestand haalt alleen zijn afbeeldingen op.

Al het andere dat je in Zembil ziet, zoals de notch, het dashboard en de rest van de voorvertoningskaart, wordt op je Mac gemaakt.

## Wat Zembil op je Mac leest

- **Wat er in de terminal draait**, om het te tonen en te weten wat een tabblad doet: de tekst, de opdracht die draait, de map ervan en wanneer hij eindigt. Zembil start zsh met een kleine eigen integratie die dit meldt; je eigen zsh-bestanden worden gewoon gelezen en niet veranderd. Niets hiervan wordt gelogd. Het wordt alleen naar schijf geschreven om je tabbladen de volgende keer terug te zetten: zie "Je tabbladen en wat ze toonden" hieronder.
- **De sessiebestanden van de agents**, voor het [agentsdashboard](/docs/agents-dashboard/), en alleen zolang het dashboard op het scherm staat: Claude Code (`~/.claude/projects`), Codex (`~/.codex/sessions`), OpenCode (`~/.local/share/opencode`), Gemini CLI (`~/.gemini/tmp`) en Cursor Agent (`~/.cursor/chats`). Zembil haalt er alleen getallen uit: tokens, tijden, modelnamen, sessie-id's en projectmappen. De tekst van je gesprekken slaat het over: die wordt nooit gedecodeerd, bewaard of getoond.
- **De lijst met draaiende processen**, om te laten zien welke agentsessies nu draaien en wat de opdrachten van een tabblad gebruiken (CPU, geheugen).
- **Bestanden en mappen die in de terminal verschijnen**, als je ze aanwijst: of ze bestaan en wat voor soort het is, en voor de lijst van <kbd>⌘</kbd><kbd>Y</kbd> wanneer ze het laatst veranderd zijn en hoogstens hun eerste 8 KB, om tekst van andere bestanden te onderscheiden. De rest van een bestand wordt alleen gelezen als je het in de [voorvertoningskaart](/docs/preview-card/) opent, en bij een webpagina of Markdown-bestand ook wat het gebruikt: bestanden in de map van de pagina, of de afbeeldingen die de tekst noemt. Zie [Slimme paden en links](/docs/smart-paths/).
- **Met Claude-accounts aan**: de login van Claude Code in je sleutelhanger (of in `~/.claude/.credentials.json`, als Claude Code hem daar bewaart) en het account waarmee het is ingelogd in `~/.claude.json`, om accounts te bewaren en ze bij een wissel of als je opnieuw inlogt te veranderen.

## Je klembord

Wat je zelf kopieert, door tekst te selecteren of met <kbd>⌘</kbd><kbd>C</kbd>, gaat meteen naar het klembord. Een programma in de terminal kan er alleen om vragen, ook een programma op een andere computer via ssh, zoals vim, tmux en Claude Code doen: Zembil toont je de tekst met de vraag **Deze tekst kopiëren?** en er wordt niets gekopieerd tot je op **Kopieer** klikt. Geen enkel programma kan via Zembil je klembord lezen.

## Wat Zembil bewaart

| Wat | Waar |
|---|---|
| Je instellingen | `~/Library/Preferences/works.halil.zembil.plist` |
| Met **Zet tabbladen terug als Zembil opent** aan (in het begin staat het aan): je tabbladen en, vanaf het moment dat Zembil stopt tot het weer opent, de tekst die ze toonden. Meer hieronder | `~/Library/Application Support/Zembil/Session` |
| De index van het dashboard: hoe ver elk agentbestand gelezen is en de getallen ervan, nooit tekst | `~/Library/Application Support/Zembil/agents-index.plist` |
| Met Claude-accounts aan: namen, e-mailadressen, de id's van Anthropic voor het account en de organisatie ervan, de naam van de organisatie, abonnementen, gebruiksmetingen, wanneer elke login verloopt en de volgorde van de accounts. Na opnieuw inloggen ook een kort, onomkeerbaar kenmerk van de login die Claude Code daarvoor had; daar is geen login van te maken. Er staat nooit een login in | `~/Library/Application Support/Zembil/accounts.json` |
| Met Claude-accounts aan: de geschiedenis van de accounts (wissels met tijd, reden en percentages), nooit een login | `~/Library/Application Support/Zembil/accounts-history.json` |
| Met Claude-accounts aan: de logins van je bewaarde accounts, en kopieën van gevonden logins die bij geen bewaard account hoorden | Je inlogsleutelhanger, één onderdeel per login onder `works.halil.zembil.accounts` |
| Klikken op de menubalksymbolen, om problemen met de menubalk te vinden: tijden, plekken op het scherm en wat Zembil besliste, nooit een tabbladtitel, pad, account of getypte tekst | `~/Library/Logs/Zembil/menubar.log`, hoogstens 64 KB en één ouder bestand |
| Een kopie van een afbeelding die je vanuit een andere app, zoals een browser, naar de terminal sleept, zodat het programma in de terminal hem kan openen | `ghostty-paste` in je tijdelijke map; kopieën ouder dan een dag verdwijnen als je de volgende keer een afbeelding naar de terminal sleept |
| Gedownloade updates tot ze geïnstalleerd zijn | `~/Library/Caches/works.halil.zembil` |
| Een leeg bestand dat voorkomt dat er een tweede exemplaar van Zembil start | `~/Library/Application Support/Zembil/running.lock` |

macOS kan ook een kleine webcache voor de updatecontrole bewaren in `~/Library/HTTPStorages/works.halil.zembil`. Zembil schrijft een paar regels over zichzelf naar het systeemlogboek van macOS, zoals wanneer het start en welke globale toets het nam, nooit wat er in een shell gebeurt.

### Je tabbladen en wat ze toonden

**Zet tabbladen terug als Zembil opent** in Instellingen → **Algemeen** staat in het begin aan. Zolang het aan staat, bewaart Zembil in `~/Library/Application Support/Zembil/Session`:

- **Je tabbladen**: hun volgorde en splitsingen, de map van elk deelvenster, de namen die je de tabbladen gaf, en in welke deelvensters Claude Code draaide. Zembil schrijft dit kort na elke verandering en als het stopt.
- **Wat je deelvensters toonden**: als Zembil stopt, de tekst van elk deelvenster, met de kleuren en alles waar je naar terug kon scrollen. Dat zijn hoogstens de laatste 10.000 regels (4 MB) van een deelvenster en 32 MB in totaal. Het scherm van een programma dat het hele deelvenster vult, zoals vim, wordt overgeslagen.

Deze tekst kan alles bevatten wat je opdrachten hebben geprint, ook een wachtwoord of een sleutel. De bestanden zijn niet versleuteld, maar alleen jouw gebruikersaccount kan ze lezen, en de map blijft buiten de reservekopieën van Time Machine.

De volgende keer dat Zembil opent, toont het de tekst weer en verwijdert het deze bestanden. De lijst met tabbladen blijft zolang de schakelaar aan staat.

Wil je hier niets van bewaren, zet de schakelaar dan uit: Zembil verwijdert de tabbladen en de tekst meteen. De vraag die Zembil stelt als je het stopt terwijl er opdrachten lopen, heeft dezelfde schakelaar.

Wil je alles verwijderen wat Zembil bewaart, zie dan [Verwijderen](/docs/uninstall/).

## Deze website

Deze site heeft geen cookies, geen trackers en geen weblettertypen, en laadt niets van andere servers. Waar de site een video toont, laadt de speler van YouTube pas vanaf `youtube-nocookie.com` als je op Afspelen drukt.

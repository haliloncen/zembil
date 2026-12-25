---
title: Claude-accounts
description: Bewaar meerdere Claude-accounts, wissel ertussen en zie hoeveel er van elke limiet over is.
section: agents
order: 3
---

Zembil kan de logins van meerdere Claude-accounts bewaren en Claude Code ertussen laten wisselen, met de hand of vanzelf vóór een gebruikslimiet. Het laat zien hoeveel van de 5-uurs- en weeklimiet van elk account gebruikt is, in de menubalk, in de notch en in het instellingenvenster.

## Aanzetten

Standaard staat het uit, en zolang het uit staat, leest Zembil hiervoor geen login, geen Claude-bestand en niets van het netwerk.

Open Instellingen (<kbd>⌘</kbd><kbd>,</kbd>) → **Claude-accounts** en zet **Accountwissel** aan. Verderop, na de kaarten van de accounts, geeft de schakelaar **In menubalk tonen** (standaard aan) de accounts een eigen onderdeel in de menubalk.

Staat het aan, dan verschijnen de accounts op drie plekken:

- **Het menubalkonderdeel**: klik erop voor het accountpaneel.
- **Het instellingenvenster**: in Instellingen → **Claude-accounts**, direct onder **Accountwissel**, een kaart voor elk account, met **Bewaar huidige login** en **Log in met nog een account** eronder. **In menubalk tonen** en de kaart **Automatisch wisselen** komen na de kaarten; scrol omlaag om ze te zien. **Toon accounts…** in het menu van de notch opent dit onderdeel.
- **De notch**: houd de aanwijzer op het eiland en het actieve account staat onderaan de lijst. Klik op die regel voor een menu met alle accounts, **Automatisch wisselen**, **Toon accounts…** en **Regels en volgorde…**.

![Het onderdeel Claude-accounts van het instellingenvenster: Accountwissel, een kaart voor elk van drie accounts met abonnement, gebruik over 5 uur en over de week en In auto-wissel, daarna Bewaar huidige login, Log in met nog een account, Volgorde wijzigen… en In menubalk tonen](/img/docs/en/settings-accounts.webp "Instellingen → Claude-accounts")

## Accounts toevoegen

- **Bewaar huidige login** bewaart het account waarop Claude Code op dit moment is ingelogd.
- **Log in met nog een account** opent een nieuw tabblad dat het inloggen van Claude Code uitvoert in een aparte, tijdelijke map, zodat je huidige login niet wordt aangeraakt. Zembil voorkomt dat de browser vanzelf opent: open de link die het tabblad print in de browser waarin het gewenste account is ingelogd. Is het inloggen klaar, dan bewaart Zembil het nieuwe account en verwijdert het de tijdelijke kopie.

Is Claude Code ingelogd op een account dat je niet hebt bewaard, dan zegt het paneel dat en biedt het **Bewaar** aan.

Alleen Claude-logins kunnen gewisseld worden. Gebruikt Claude Code een API-sleutel, dan laat Zembil je dat weten en laat het hem met rust.

## Wisselen

Klik op **Wissel** op de kaart van een account (open in het paneel eerst de kaart), of kies het account in het menu van de notch. Vanaf dan gebruikt Claude Code dat account.

![Het accountpaneel: bovenaan het actieve account met zijn gebruik, dan vier accounts op volgorde van prioriteit, de eerste opengeklapt met details](/img/docs/nl/accounts-list.webp "Het accountpaneel")

Een wissel, met de hand of automatisch, gebeurt meteen, ook terwijl Claude antwoordt. Claude Code pakt het nieuwe account binnen ongeveer 30 seconden op en gaat door; opnieuw starten hoeft niet.

Wat een wissel doet, stap voor stap:

1. Zembil controleert eerst of het gekozen account nog kan inloggen, door de login bij Anthropic te vernieuwen. Weigert Anthropic die, dan verandert er niets en staat er **Log opnieuw in** bij het account.
2. Het neemt dezelfde vergrendelingen die Claude Code voor zijn login gebruikt, zodat de twee nooit tegelijk schrijven.
3. Het bewaart de huidige login in de kopie van dat account in je sleutelhanger. Een login die bij geen bewaard account hoort, wordt ook bewaard, nooit weggegooid.
4. Het zet de login van het gekozen account waar Claude Code hem bewaart, en verandert alleen de accountgegevens in `~/.claude.json`. Elke andere byte van dat bestand blijft zoals hij was.
5. Het leest beide terug. Mislukt er iets, dan zet het de oude login terug.

Zembil vernieuwt nooit de login van het actieve account; dat doet Claude Code zelf, en twee programma's die dezelfde login vernieuwen, zouden elkaar in de weg zitten.

Na een wissel zegt de notch een paar seconden **Gewisseld naar …**. Klik erop om Instellingen → **Claude-accounts** te openen.

> [!NOTE]
> Draait claude-swap, dan wisselt Zembil helemaal niet en zegt het **claude-swap beheert de accounts**. Stop claude-swap om Zembil te laten wisselen.

## Vanzelf wisselen

Zet **Automatisch wisselen** aan in het paneel, op de kaart **Automatisch wisselen** in Instellingen → **Claude-accounts** of in het menu van de notch (standaard staat het uit). Bereikt het actieve account zijn grens, dan wisselt Zembil naar het volgende account dat:

- **Gebruiken bij auto-wissel** aan heeft (**In auto-wissel** op de kaarten in het instellingenvenster; bij elk account staat het in het begin aan),
- ingelogd is, met een login die niet verlopen is,
- een verse meting heeft, en
- duidelijk meer ruimte over heeft dan het actieve account.

De regels staan in het instellingenvenster: Instellingen → **Claude-accounts**, op de kaart **Automatisch wisselen**. **Regels ›** in het accountpaneel opent ze daar. **Regels en volgorde…** in het menu van de notch en **Volgorde wijzigen…** onder de kaarten in het instellingenvenster (vanaf twee accounts) openen het accountpaneel, waar je ook de volgorde instelt.

| Regel | Standaard | Wat hij doet |
|---|---|---|
| **5-uursgrens** | 90% | Verlaat een account als het 5-uursgebruik deze waarde bereikt (50 tot 99%). |
| **Weekgrens** | 95% | Verlaat een account als het weekgebruik deze waarde bereikt (50 tot 99%). |
| **Volgend account** | **Op prioriteit** | **Op prioriteit** neemt het hoogste account in de lijst dat nog ruimte heeft. **Meeste ruimte** neemt het account met de meeste ruimte. |
| **Terug naar prioriteit** | Aan | Als een hoger account reset en weer ruimte heeft, gaat het daarheen terug. |

Onder **Meer**:

| Regel | Standaard | Wat hij doet |
|---|---|---|
| **Minimale winst** | 10 punten | Het volgende account heeft minstens zoveel punten meer ruimte nodig (0 tot 30). |
| **Pauze tussen wissels** | 5 min | Minstens zo lang tussen twee automatische wissels, tenzij een account aan zijn limiet zit (geen tot 30 minuten). |
| **Metingen gelden** | 20 min | Een oudere meting telt als onbekend tot het account opnieuw is gemeten (5 tot 60 minuten). |

Het paneel vertelt je ook wat er als volgende zou gebeuren, bijvoorbeeld "Zou bij 95% van de week naar Privé wisselen". De kaart **Automatisch wisselen** in de instellingen zegt hetzelfde.

Goed om te weten:

- **Prioriteit is de volgorde van de lijst.** Sleep een accountkaart in het paneel omhoog of omlaag om die te veranderen.
- **Een grens telt alleen voor de limieten die een account heeft.** Sommige accounts hebben geen 5-uurslimiet of geen weeklimiet; die tonen **Geen limiet van 5 uur** of **Geen weeklimiet** in plaats van een balk.
- **Teruggaan volgt alleen op een automatische wissel, en alleen met Op prioriteit.** Wissel je met de hand, of log je zelf in Claude Code in op een ander account, dan laat Zembil je daar.
- **Zit elk account aan zijn limiet**, dan blijft Zembil waar het is en meldt het dat in de notch, met hoe lang het duurt tot het eerste account weer ruimte heeft.

### Als een account niet bruikbaar is

Voor elke wissel controleert Zembil de login van het account bij Anthropic. Zo komt Claude Code bij automatisch wisselen nooit terecht op een login die niet meer werkt.

- **De login van het account is verlopen:** Zembil gaat meteen door naar het volgende geschikte account en laat je dat weten: "Gewisseld naar Personal · Work moet opnieuw inloggen".
- **De controle mislukt om een andere reden**, bijvoorbeeld omdat er geen verbinding is of de server het te druk heeft: Zembil probeert hetzelfde account na twee seconden nog een keer en gaat dan door naar het volgende. Later komt het op dat account terug, eerst na 30 seconden en uiteindelijk hooguit na 10 minuten.
- **De login van het actieve account verloopt of werkt niet meer:** Zembil verlaat ook dat account, zonder te wachten tot het een grens bereikt. Zitten alle andere accounts over hun grens, dan neemt het het account met de meeste ruimte dat nog niet aan zijn limiet zit. Log je zelf uit met `/logout`, dan verandert Zembil niets.
- **Geen enkel ander account is bruikbaar:** Zembil blijft waar het is en zegt **Geen ander account kon worden gebruikt**.

## Hoe lang een login meegaat

Een Claude-login verloopt ongeveer 30 dagen nadat je inlogt. Claude Code gebruiken maakt dat niet langer; alleen opnieuw inloggen doet dat ([Anthropic legt het hier uit](https://code.claude.com/docs/en/authentication#check-when-a-stored-login-ends)).

Daarom zegt de kaart van elk account, in het instellingenvenster en in het accountpaneel, hoe lang de login nog meegaat, bijvoorbeeld **Login: nog 24 dagen**. Houd de aanwijzer op deze regel om de datum te zien. Claude kan de login een paar dagen eerder beëindigen. Zegt een login niet wanneer hij verloopt, dan staat er **Login: einde onbekend** op de kaart; de datum verschijnt nadat je de volgende keer inlogt.

- **In de laatste 3 dagen** wordt de regel een waarschuwing met een knop **Login vernieuwen…**. (Open in de lijst van het paneel de kaart om de knop te zien.) Die opent een nieuw tabblad waarin je voor dat account inlogt, net als **Log in met nog een account**. De notch zegt het je ook, één keer: **Login: nog 3 dagen**, met de naam van het account. Over een account dat niet actief is en waarbij **Gebruiken bij auto-wissel** uit staat, zegt hij niets.
- **Je kunt ook eerder inloggen.** Klik in het instellingenvenster met rechts op de kaart van het account en kies **Login vernieuwen…**. Is het het actieve account, dan geeft Zembil de nieuwe login meteen door aan Claude Code.
- **Is een login verlopen**, dan zegt de kaart **Login verlopen** en toont hij **Log opnieuw in**. Je kunt pas naar dat account wisselen als je hebt ingelogd.

Verloopt de login van het actieve account, dan gaat **Automatisch wisselen** naar een account waarvan de login nog geldig is. Kan geen enkel account het overnemen, dan zegt de notch **Login verlopen; geen ander account beschikbaar**. Staat **Automatisch wisselen** uit, dan zegt hij **Login verlopen; moet opnieuw inloggen**.

## Geschiedenis

Het accountpaneel houdt een geschiedenis bij van wat er met je accounts gebeurde: na een nacht waarin agents doorwerkten, zie je wat automatisch wisselen deed. Klik in het accountpaneel op de klok aan het eind van de regel **Regels ›**; **Terug** of <kbd>Esc</kbd> brengt je terug naar de accounts. Is er geen account bewaard, dan staat de klok bovenin het paneel.

**Geschiedenis** toont, nieuwste eerst, onder **Vandaag**, **Gisteren** en eerdere datums:

- elke wissel, **Handmatig** of **Automatisch**, met de reden (bijvoorbeeld ‘5-uurslimiet op 95%’) en het 5-uurs- en weekgebruik van de accounts op dat moment,
- wissels die mislukten, en waarom,
- logins die buiten Zembil veranderden, zoals `/login` in een terminal (**Buiten Zembil gewijzigd**),
- toegevoegde of verwijderde accounts, geweigerde logins en de momenten waarop elk account aan zijn limiet zat.

![De pagina Geschiedenis van het accountpaneel: handmatige en automatische wissels onder Vandaag, Gisteren en een eerdere dag, elk met de tijd, de twee accounts, de reden en het gebruik op dat moment; onderaan 30 dagen bewaard, hooguit 1000 items en Wis…](/img/docs/nl/accounts-history.webp "Geschiedenis")

Items blijven 30 dagen bewaard, hooguit 1000; de oudste gaan eerst. De eerste 100 staan er, en **Toon ouder** voegt er 100 aan toe. **Wis…** onderaan de pagina vraagt het op de pagina zelf en wist dan de hele geschiedenis.

## Het menubalkonderdeel

Het onderdeel van de accounts toont een poppetje in een ring; het verlichte deel van de ring is het gebruik van het actieve account. Onder **Menubalk toont** in het paneel kies je wat ernaast komt:

| Keuze | Wat het onderdeel toont |
|---|---|
| **Auto** (standaard) | Wat het account heeft: beide getallen boven elkaar, of de ene limiet die het heeft |
| **5 u** | Het 5-uursgetal |
| **Week** | Het weekgetal |
| **5 u + week** | Beide getallen, boven elkaar |
| **Balken** | Een piepklein balkje voor elke limiet |
| **Symbool** | Alleen het symbool |

**Accountnaam tonen** zet de naam van het actieve account vóór de getallen; een account dat je nooit een andere naam gaf, toont daar zijn initialen. Het onderdeel wordt amber als het actieve account zijn grens bereikt, en rood bij 100% of als de login verlopen is. In het paneel wordt het gebruik amber binnen 15 punten van de grens en koraalrood op de grens.

![Het accountonderdeel in de menubalk in elk van zijn vormen](/img/docs/nl/accounts-menubar.webp "Het menubalkonderdeel")

Wil je het onderdeel verbergen, zet dan **In menubalk tonen** uit in Instellingen → **Claude-accounts**. Alles blijft bereikbaar via de notch en het instellingenvenster. **Menubalk toont** en **Accountnaam tonen** staan ook in dat onderdeel.

## Namen

In het begin heet een account naar zijn e-mailadres, het deel vóór de @. Wil je het een naam geven die je herkent, klik dan met rechts op de kaart in het paneel of in het instellingenvenster en kies **Wijzig naam** (of klik op het potlood naast het e-mailadres in een opengeklapte kaart in het paneel), of dubbelklik op de naam op een kaart in het instellingenvenster. Typ de naam en druk op <kbd>↩</kbd>. Een lege naam gaat terug naar de standaardnaam.

Wil je een account verwijderen, klik dan met rechts op de kaart in Instellingen → **Claude-accounts** en kies **Verwijder account** en daarna **Verwijder**. De kopie in je sleutelhanger verdwijnt mee.

## Hoe vaak Zembil de limieten meet

**Meetinterval** in het paneel bepaalt hoe vaak het gebruik van het actieve account gemeten wordt: 3 (de standaard), 5, 10 of 15 minuten. Anthropic beantwoordt maar ongeveer 30 gebruiksverzoeken per account per uur, dus Zembil meet nooit vaker dan elke 3 minuten. **Vernieuwen** meet opnieuw, maar niet eerder dan na datzelfde interval. Accounts die je niet gebruikt, worden minder vaak gemeten, tenzij automatisch wisselen een verse meting van ze nodig heeft.

Antwoordt Anthropic met "te veel verzoeken", dan wacht Zembil vanzelf langer voordat het opnieuw vraagt. Een account waarvan de login verlopen is, toont **Log opnieuw in** en wordt niet gemeten tot je dat doet.

## Waar de gegevens staan

- **Logins**: Zembil bewaart zijn kopieën in je inlogsleutelhanger, één eigen onderdeel per bewaard account, en nooit in een eigen bestand.
- **Al het andere** (namen, e-mailadressen, abonnementen, de laatste metingen, wanneer elke login verloopt, de volgorde en de stand van de regels) staat in `~/Library/Application Support/Zembil/accounts.json`, alleen door jou leesbaar. Er staat geen token of wachtwoord in.
- **De geschiedenis** staat in `~/Library/Application Support/Zembil/accounts-history.json`, alleen door jou leesbaar: accountnamen, tijden, percentages en redenen. Er staat geen token of wachtwoord in.
- **Instellingenbestanden** die je exporteert, bevatten de aan/uit-schakelaar en de regels, nooit de accounts.
- **Netwerk**: Zembil vraagt Anthropic naar het gebruik en het abonnement van elk bewaard account, en vernieuwt de login van een bewaard account als het dat account meet of ernaar wisselt. Verder niets.

Meer bij [Privacy](/docs/privacy/).

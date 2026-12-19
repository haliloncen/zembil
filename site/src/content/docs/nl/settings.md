---
title: Instellingen
description: Open de instellingen, vind je weg erin, en neem ze mee naar een andere Mac.
section: app
order: 2
---

De instellingen van Zembil openen in een eigen venster, met de onderdelen in een navigatiekolom links. Er is geen knop Bewaar: elke wijziging werkt meteen, en je ziet het terwijl je het doet.

## De instellingen openen

- Druk op <kbd>⌘</kbd><kbd>,</kbd> terwijl het paneel open is.
- Of klik op het tandwiel in de bovenbalk van het paneel.
- Of klik op het onderdeel van Zembil in de menubalk en kies **Instellingen**.

Het instellingenvenster staat op zichzelf: openen haalt het paneel niet tevoorschijn, en het paneel verdwijnt en komt terug volgens zijn eigen regels terwijl het venster open blijft. Het venster opent op het scherm waar je aan werkt, op het onderdeel dat je het laatst koos, en onthoudt zijn grootte. Zembil heeft nog steeds geen Dock-symbool; ligt het venster achter andere apps, dan halen het tandwiel, <kbd>⌘</kbd><kbd>,</kbd> of **Instellingen** het weer naar voren.

Sluit het met de rode knop, met <kbd>⌘</kbd><kbd>W</kbd> of met <kbd>Esc</kbd>. Het venster is licht of donker zoals je Mac is ingesteld; de accentkleur van de bedieningselementen komt uit je terminalthema.

## De onderdelen

Klik op een onderdeel in de navigatiekolom, ga er met de pijltjestoetsen doorheen of druk op <kbd>⌘</kbd><kbd>1</kbd> tot <kbd>⌘</kbd><kbd>9</kbd>:

| ⌘ | Onderdeel | Wat erin staat | Meer |
|---|---|---|---|
| ⌘1 | **Weergave** | Thema, lettertype, tekstgrootte, regelafstand, tabbladtitel | [Thema's en weergave](/docs/themes/) |
| ⌘2 | **Paneel** | Positie, grootte, hoeken, achtergrond, dekking | [Het paneel](/docs/panel/) |
| ⌘3 | **Sneltoetsen** | De globale toets en de eigen sneltoetsen van de app | [De globale toets](/docs/global-key/), [Toetscombinaties](/docs/shortcuts/) |
| ⌘4 | **Notch** | Wat het eiland toont, de mascottes | [De notch en de mascottes](/docs/notch/) |
| ⌘5 | **Geluiden** | Een geluid per gebeurtenis, het volume | [Geluiden](/docs/sounds/) |
| ⌘6 | **Slimme links** | Slimme paden en links, hints, ⌘-klik op een map, de editor voor ⌘O | [Slimme paden en links](/docs/smart-paths/) |
| ⌘7 | **Claude-accounts** | Accountwissel, de accountkaarten, het menubalkonderdeel, automatisch wisselen en de regels ervan | [Claude-accounts](/docs/claude-accounts/) |
| ⌘8 | **Algemeen** | Taal, openen bij inloggen | Hieronder |
| ⌘9 | **Over** | Versie, updates en dankwoord | [Updates](/docs/updates/) |

Onderaan de navigatiekolom, vanuit elk onderdeel in zicht: **Exporteer** en **Importeer** (zie hieronder) en **Rondleiding**, die de rondleiding opnieuw start.

> [!TIP]
> <kbd>Tab</kbd> gaat langs de bedieningselementen. Op een schuifregelaar verschuiven de pijltoetsen hem, zet een dubbelklik hem terug op zijn beginwaarde, en kun je na een klik op het getal een waarde typen.

## Algemeen

![Het onderdeel Algemeen van het instellingenvenster, met Taal en Open bij inloggen](/img/docs/nl/settings-general.webp "Instellingen → Algemeen")

- **Taal**: **Systeem** volgt de taal van je Mac, of kies een van de 20 talen van Zembil. De nieuwe taal verschijnt de volgende keer dat Zembil opent: Zembil herstart nooit vanzelf, omdat stoppen de opdrachten in je tabbladen zou stoppen.
- **Open bij inloggen**: Zembil starten als je inlogt op je Mac. Zie hieronder.

De keuzes voor updates staan niet hier maar bij **Over**: zie [Updates](/docs/updates/).

## Open bij inloggen

Zet **Open bij inloggen** aan en Zembil start als je inlogt op je Mac. Het start stil: er verschijnt niets op het scherm, het onderdeel wacht in de menubalk, en <kbd>F1</kbd> werkt zoals altijd. De schakelaar staat uit tot je hem aanzet.

De schakelaar toont wat macOS zegt, niet een eigen instelling van Zembil. Verwijder je Zembil uit de inlogonderdelen in Systeeminstellingen, dan gaat de schakelaar hier ook uit.

Soms wil macOS dat je een inlogonderdeel eerst toestaat. De schakelaar blijft dan aan en zegt **Wacht op je toestemming in Systeeminstellingen.** Klik op **Open inlogonderdelen…** en sta Zembil toe in de lijst die opent. De regel verdwijnt zodra macOS de toestemming meldt.

Weigert macOS de wijziging, dan zegt een regel met een waarschuwingsteken **Kan Zembil niet aan inlogonderdelen toevoegen.** of **Kan Zembil niet uit inlogonderdelen verwijderen.** Probeer de schakelaar nog een keer.

## Je instellingen naar een andere Mac meenemen

Al je instellingen passen in één klein bestand dat je naar een andere Mac kunt meenemen, of als reservekopie kunt bewaren.

**Exporteren:**

1. Klik onderaan de navigatiekolom van de instellingen op **Exporteer**.
2. Kies waar je het bestand bewaart. Zembil stelt een naam met de datum van vandaag voor, zoals `Zembil-instellingen 2026-12-18.json`.

**Importeren:**

1. Klik op de andere Mac op **Importeer** en kies het bestand. Of sleep het bestand vanuit Finder op de instellingen: de rand licht op en onderaan staat **Zet het instellingenbestand hier neer**.
2. Het bestand inlezen verandert nog niets. Een kaart toont wat het bestand zou veranderen, zoals **Thema** Wombat → Nord, en alles wat op deze Mac niet gebruikt kan worden.
3. Klik op **Pas toe** om de instellingen uit het bestand over te nemen, of op **Annuleer** om alles te laten zoals het is. De instellingen sluiten annuleert ook.

Na **Pas toe** zegt de kaart hoeveel instellingen er veranderd zijn, en blijft **Herstel** 20 seconden staan. **Herstel** zet alleen terug wat het bestand veranderde: een instelling die je daarna met de hand hebt verschoven, blijft waar je hem zette.

Het bestand bevat je instellingen en niets over jou: geen mappen, geen tabbladnamen, geen naam van je Mac.

> [!NOTE]
> Mist de andere Mac iets wat het bestand noemt, dan blijft die instelling zoals ze is en zegt de kaart dat. Bijvoorbeeld een lettertype dat daar niet is geïnstalleerd, een geluid dat niet op die Mac staat, of een globale toets die het systeem niet aan Zembil geeft.

Zembil leest alleen zijn eigen instellingenbestanden. Het weigert een bestand dat er geen is ("Dit is geen instellingenbestand van Zembil.") of dat groter is dan 1 MB. Een bestand uit een nieuwere versie van Zembil werkt ook: de instellingen die deze versie kent, worden gelezen, en de rest wordt overgeslagen.

## Wat niet meegaat

Sommige dingen horen bij één Mac en blijven daar:

- **Taal**
- **Open bij inloggen**
- Je bewaarde Claude-accounts en hun volgorde. De accountinstellingen zelf, zoals de regels voor automatisch wisselen, gaan wel mee.
- De keuzes voor updates bij **Over**

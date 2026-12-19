---
title: Geluiden
description: Korte geluiden als een agent je nodig heeft of een lange opdracht klaar is, en hoe je ze verandert of dempt.
section: look
order: 3
---

Zembil kan een kort geluid afspelen als er iets gebeurt in een tabblad waar je niet naar kijkt: een agent vraagt je iets, een lange build is klaar, een testrun mislukt. Elk geluid hoort bij nieuws dat de [notch](/docs/notch/) ook laat zien, dus je kunt van het scherm wegkijken en toch weten wanneer je terug moet komen.

## Wanneer Zembil een geluid afspeelt

| Gebeurtenis | Wanneer | Geluid |
|---|---|---|
| **Wacht op jou** | Een agent vraagt akkoord of een antwoord | Glass |
| **Agent klaar** | Een agent rondt zijn beurt af | Hero |
| **Lange opdracht voltooid** | Een opdracht die minstens de **Minimale tijd** van de notch liep (standaard 10 seconden), eindigt goed | Bottle |
| **Fout** | Zo'n lange opdracht, of een agent, eindigt met een fout | Basso |
| **Terminalbel** | Een programma laat de bel gaan of stuurt een melding | Tink |
| **Account gewisseld** | [Claude-accounts](/docs/claude-accounts/) vanzelf gewisseld | Purr, standaard uit |

Het zijn allemaal de eigen korte geluiden van macOS. **Account gewisseld** staat er alleen zolang Claude-accounts aanstaan, en het klinkt alleen bij een wissel die Zembil zelf deed (bij een limiet, of terug naar een account hoger in je volgorde), nooit bij een wissel die jij deed. Is er een update klaar, dan speelt de melding in de notch een eigen geluid, Submarine, zolang **Geluiden afspelen** aan staat. Ze heeft geen rij in de lijst, en dempen legt ook haar het zwijgen op.

## Eén moment, één geluid

Zembil houdt de geluiden rustig:

- **Alleen waar je niet kijkt.** Staat het tabblad voor je neus, dan blijft het stil. Kijken betekent: het paneel is open en heeft het toetsenbord, het tabblad is het zichtbare tabblad, en je staat bij de nieuwste regel, niet teruggescrold.
- **Eén geluid voor een golf.** Nieuws dat binnen een halve seconde binnenkomt, geeft één geluid, het belangrijkste: **Wacht op jou**, dan **Fout**, **Agent klaar**, **Lange opdracht voltooid**, **Account gewisseld** en **Terminalbel**. Zes builds die tegelijk klaar zijn, geven één geluid.
- **Geen herhalingen.** Hetzelfde nieuws uit hetzelfde tabblad binnen 5 seconden klinkt één keer. Tussen geluiden zit minstens 1,2 seconde, en dezelfde gebeurtenis klinkt hoogstens één keer per 4 seconden. Vraagt een tweede agent iets kort na de eerste, dan hoor je het nog steeds, 4 seconden na de eerste.
- **Een bel die bij nieuws hoort, hoor je niet twee keer.** Veel programma's laten de bel gaan als ze klaar zijn of iets vragen. Een bel binnen 2 seconden na ander nieuws uit hetzelfde tabblad telt als deel daarvan. Daarom klinkt een losse bel ongeveer 2 seconden later.
- **Een rustige start.** In de eerste 8 seconden nadat Zembil start, en in de eerste 3 seconden van een nieuw tabblad of deelvenster, klinkt er niets, dus de eerste prompt van een shell is geen nieuws.

## De geluiden veranderen

Open de instellingen en kies **Geluiden** in de navigatiekolom (<kbd>⌘</kbd><kbd>5</kbd>). Ook de capsule **Geluiden** rechtsonder in de afbeelding van de notch onder **Notch** (er staat **Aan** of **Uit** op) brengt je daar. Het onderdeel heeft:

- **Geluiden afspelen**: de hoofdschakelaar.
- **Volume**: hoe hard, als deel van het volume van je Mac. Standaard is het 60%. Zembil verandert nooit het volume van je Mac. Laat je de schuifregelaar los, dan hoor je het nieuwe niveau één keer.
- **Gebeurtenissen**: één rij per gebeurtenis, met een afspeelknop om het te horen, het gekozen geluid en een schakelaar.
- **Ook als ik kijk**: speelt ook geluiden af voor het tabblad voor je neus. Standaard uit.
- **Standaardgeluiden** rechtsboven: zet het geluid en de schakelaar van elke gebeurtenis, het volume en **Ook als ik kijk** terug zoals ze waren. De hoofdschakelaar blijft zoals hij is.

Klik op een geluid om een ander te kiezen uit de lijst: **Geen geluid**, de geluiden van macOS en **Jouw geluiden**. Kies je een geluid, dan klinkt het één keer en gaat de gebeurtenis aan; kies je **Geen geluid**, dan blijft de schakelaar zoals hij is.

![Het onderdeel Geluiden van het instellingenvenster: Geluiden afspelen, Volume, en elke gebeurtenis met zijn geluid en schakelaar](/img/docs/nl/settings-sounds.webp "Instellingen → Geluiden")

## Je eigen geluiden

Zet geluidsbestanden in de map `Sounds` van je Bibliotheek (`~/Library/Sounds`), of in `/Library/Sounds` voor iedereen op de Mac. Ze verschijnen in de lijsten onder **Jouw geluiden**. Zembil leest AIFF-, WAV-, CAF-, MP3-, M4A-, SND- en AU-bestanden; het toont ze op naam en speelt ze af met macOS, zonder ze te kopiëren.

Zembil leest de lijst als je de instellingen voor het eerst opent. Een geluid dat je toevoegt terwijl Zembil draait, verschijnt nadat je Zembil hebt gestopt en opnieuw hebt geopend.

Is een gekozen geluid later verdwenen, dan speelt de gebeurtenis in plaats daarvan het standaardgeluid, en toont de lijst de ontbrekende naam met "Niet op deze Mac".

## Dempen

Klik op de luidspreker rechtsboven in het [menubalkpaneel](/docs/menu-bar/) om alle geluiden in één keer te dempen; klik nog een keer om ze terug te halen. Het klassieke menu (klik met rechts op het Zembil-symbool) heeft dezelfde keuze: **Geluiden uitschakelen**, of **Geluiden inschakelen** als ze gedempt zijn. Beide zetten **Geluiden afspelen** uit en aan, en dempen stopt ook een geluid dat al klinkt. Het paneel blijft open, zodat je de luidspreker ziet veranderen.

> [!NOTE]
> Focus en Niet storen van macOS houden de geluiden van Zembil niet tegen. macOS laat een app als Zembil niet zien of er een Focus aanstaat zonder om extra toestemming te vragen. Gebruik in plaats daarvan de luidspreker in het menubalkpaneel.

Zembil speelt zijn geluiden af via de uitvoer die is gekozen in Systeeminstellingen → Geluid → **Uitvoer**. De keuze **Speel geluidseffecten af via** daar geldt niet voor deze geluiden.

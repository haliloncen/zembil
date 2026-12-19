---
title: Splitsingen en indelingen
description: Splits een tabblad in deelvensters, ga ertussen heen en weer, en kies een kant-en-klare indeling.
section: terminal
order: 3
---

Een tabblad kan meerdere terminals naast of boven elkaar bevatten. Elk daarvan is een **deelvenster**. Een nieuw deelvenster begint in de map van het deelvenster waarin je zat.

![Een tabblad gesplitst in drie deelvensters: één links, twee boven elkaar rechts](/img/docs/split-layout.webp "Drie deelvensters in één tabblad.")

## Splitsen

- <kbd>⌘</kbd><kbd>D</kbd> splitst het deelvenster waarin je zit naar rechts.
- <kbd>⇧</kbd><kbd>⌘</kbd><kbd>D</kbd> splitst het naar beneden.
- De splitsknop rechtsboven in het paneel doet hetzelfde. Klik erop om naar rechts te splitsen; houd <kbd>⌥</kbd> ingedrukt en hij wordt **Splits omlaag**.
- Sleep een tabblad op de terminal om het, met splitsingen en al, bij het zichtbare tabblad te voegen. Zie [Slepen en neerzetten](#slepen-en-neerzetten) hieronder.

Elk deelvenster houdt minstens 20 kolommen en 4 regels. Is er geen ruimte meer voor nog een, dan piept Zembil en verandert er niets. Maak het paneel groter, of sluit eerst een deelvenster.

## Tussen deelvensters wisselen

| Toetsen | Wat ze doen |
|---|---|
| <kbd>⌘</kbd><kbd>]</kbd> | Volgend deelvenster |
| <kbd>⌘</kbd><kbd>[</kbd> | Vorig deelvenster |
| <kbd>⌥</kbd><kbd>⌘</kbd> en een pijltoets | Het deelvenster aan die kant |

Je kunt ook op een deelvenster klikken. Het deelvenster met het toetsenbord toont bovenaan in het midden een rustig balkje.

> [!NOTE]
> De haaktoetsen werken op hun plek op het toetsenbord, niet op het teken dat ze typen. Op een Turks Q-toetsenbord zijn het <kbd>Ü</kbd> en <kbd>Ğ</kbd>, dus <kbd>⌘</kbd><kbd>Ü</kbd> is het volgende deelvenster. Instellingen → **Sneltoetsen** toont deze toetsen zoals ze op jouw toetsenbord staan.

## Deelvensters groter of kleiner maken

- Sleep de lijn tussen twee deelvensters. Hij klikt licht vast in het midden en bij andere scheidingslijnen die ermee in lijn liggen; houd tijdens het slepen <kbd>⌘</kbd> ingedrukt om dat uit te zetten. Druk tijdens het slepen op <kbd>Esc</kbd> om alles terug te zetten.
- <kbd>⌃</kbd><kbd>⌘</kbd> en een pijltoets verschuift de rand van het deelvenster waarin je zit.
- Dubbelklik op een scheidingslijn om de rij of kolom eerlijk te verdelen.
- <kbd>⌃</kbd><kbd>⌘</kbd><kbd>=</kbd> geeft elk deelvenster van het tabblad evenveel ruimte.

Bereikt een deelvenster zijn kleinste formaat, dan duwt het het volgende mee, en ze komen terug als je de andere kant op sleept.

## Eén deelvenster inzoomen

Met <kbd>⇧</kbd><kbd>⌘</kbd><kbd>↩</kbd> vult het deelvenster waarin je zit het hele tabblad. Druk nog een keer om de andere terug te halen. Zolang een deelvenster ingezoomd is, verschijnt rechtsboven een kleine kaart van de indeling als je de aanwijzer beweegt; klik erop om terug te gaan.

Je kunt ook dubbelklikken op de greep van een deelvenster (zie hieronder).

## De greep en het sluitteken

Beweeg de aanwijzer naar het midden bovenaan een deelvenster en er verschijnt een kleine greep, met links ervan een sluitteken. Een tabblad met maar één deelvenster heeft geen van beide.

- Klik op het sluitteken om dat deelvenster te sluiten.
- Sleep de greep om het deelvenster te verplaatsen.
- Dubbelklik op de greep om het deelvenster in te zoomen.

<kbd>⌘</kbd><kbd>W</kbd> sluit het deelvenster waarin je zit. Is het het laatste deelvenster, dan sluit het tabblad mee. Loopt daar nog een opdracht, dan vraagt Zembil het eerst: druk binnen een paar seconden nog een keer op <kbd>⌘</kbd><kbd>W</kbd> (of klik nog een keer op het sluitteken) om het toch te sluiten.

## Slepen en neerzetten

Tijdens het slepen laat een glasplaat zien waar het deelvenster of tabblad terechtkomt, en het label zegt wat er gaat gebeuren.

**Een tabblad slepen** op de terminal:

- Boven de helft van een deelvenster: **Splits links**, **Splits rechts**, **Splits omhoog** of **Splits omlaag**.
- Langs de buitenrand van de hele indeling: **Splits helemaal links**, **Splits helemaal rechts**, **Splits helemaal bovenaan** of **Splits helemaal onderaan**.

Het tabblad dat je neerzet, voegt zich met zijn eigen deelvensters bij het zichtbare tabblad. Pak je het zichtbare tabblad op, dan toont het paneel het tabblad dat je daarvoor gebruikte, zodat je daarop kunt neerzetten. Sleep je het enige tabblad op zichzelf, dan blijft het staan en opent er een nieuwe shell waar je het neerzette.

**Een deelvenster slepen** aan zijn greep:

- Boven de helft van een ander deelvenster: **Verplaats naar links**, **Verplaats naar rechts**, **Verplaats omhoog** of **Verplaats omlaag**.
- Langs de buitenrand: **Helemaal naar links**, **Helemaal naar rechts**, **Helemaal naar boven** of **Helemaal naar onderen**.
- Boven het midden van een ander deelvenster: **Wissel om**.
- Op de tabbladrij: het deelvenster wordt een eigen tabblad. Het laatste deelvenster van een tabblad kan het op deze manier niet verlaten.

Verplaatsingen die niets zouden veranderen, en splitsingen zonder ruimte, worden niet aangeboden. Laat je ergens anders los, dan vliegt het deelvenster of tabblad terug.

## Kant-en-klare indelingen

Acht indelingen zetten het zichtbare tabblad in één stap in een vaste vorm:

| Toetsen | Indeling |
|---|---|
| <kbd>⌥</kbd><kbd>⌘</kbd><kbd>1</kbd> | 2 kolommen |
| <kbd>⌥</kbd><kbd>⌘</kbd><kbd>2</kbd> | 3 kolommen |
| <kbd>⌥</kbd><kbd>⌘</kbd><kbd>3</kbd> | 4 kwarten |
| <kbd>⌥</kbd><kbd>⌘</kbd><kbd>4</kbd> | 3 boven, 3 onder |
| <kbd>⌥</kbd><kbd>⌘</kbd><kbd>5</kbd> | Linkerhelft, 2 rechts |
| <kbd>⌥</kbd><kbd>⌘</kbd><kbd>6</kbd> | Linkerhelft, 3 rechts |
| <kbd>⌥</kbd><kbd>⌘</kbd><kbd>7</kbd> | Bovenhelft, 2 onder |
| <kbd>⌥</kbd><kbd>⌘</kbd><kbd>8</kbd> | Bovenhelft, 3 onder |

Je kunt ook met de rechtermuisknop op een tabblad klikken: de plaatjes onder **Indeling** staan onderaan het menu. Wijs er een aan om de naam en de toetsen te zien. Indelingen waarvoor geen ruimte is in het paneel, zijn gedimd en hun toetsen piepen alleen.

Je deelvensters vullen de plekken van de indeling op volgorde, en lege plekken krijgen nieuwe shells. Heb je meer deelvensters dan plekken, dan delen de overige de laatste plek. Een indeling is alleen een begin: daarna kun je gewoon slepen, splitsen en sluiten.

Terwijl je een tabblad of deelvenster sleept, verschijnt een plank met **Vaste indelingen**. Zet het neer op een van de plekken om het tabblad in die indeling te zetten, met wat je sleepte op die plek.

## Zie ook

- [Tabbladen](/docs/tabs/)
- [Toetscombinaties](/docs/shortcuts/)
- Het [agentsdashboard](/docs/agents-dashboard/) opent als eigen deelvenster naast je shells.

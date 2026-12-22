---
title: Tabbladen
description: Tabbladen openen, verplaatsen, een naam geven en sluiten, en zien wat er in elk tabblad draait.
section: terminal
order: 2
---

## Een tabblad openen

Druk op <kbd>⌘</kbd><kbd>T</kbd>, of klik op **+** naast de tabbladen. **Nieuw tabblad** staat ook in het contextmenu van een tabblad en in het menubalkpaneel van Zembil, dat Zembil dan meteen toont.

Het nieuwe tabblad opent direct na het tabblad waarin je zit, in dezelfde map als de shell daarvan. Weet Zembil niet welke map dat is, dan begint het tabblad in je thuismap.

![Een rij met zes tabbladen, elk met een klein teken voor wat erin draait, zoals een agent, een editor of een draaiende ring voor een testrun](/img/docs/tabs-strip.webp "Elk tabblad laat zien wat erin draait.")

## Tussen tabbladen wisselen

| Toetsen | Tabblad |
|---|---|
| <kbd>⌘</kbd><kbd>1</kbd> … <kbd>⌘</kbd><kbd>9</kbd> | Het eerste tot en met het negende tabblad |
| <kbd>⌃</kbd><kbd>⇥</kbd> of <kbd>⇧</kbd><kbd>⌘</kbd><kbd>]</kbd> | Het volgende tabblad |
| <kbd>⌃</kbd><kbd>⇧</kbd><kbd>⇥</kbd> of <kbd>⇧</kbd><kbd>⌘</kbd><kbd>[</kbd> | Het vorige tabblad |

Volgende en vorige gaan rond: na het laatste tabblad komt het eerste.

Tabbladen worden smaller naarmate je er meer opent. Zouden ze te smal worden, dan gaat de rij scrollen. Scroll met het muiswiel of het trackpad; aan de randen vervaagt de rij waar nog meer tabbladen staan. Er verschijnt een knop met het aantal tabbladen: die opent **Alle tabbladen**, een lijst van alle tabbladen, gegroepeerd naar wat ze doen (**Wacht op jou**, **Bezig**, **Klaar** en **Overige**). De knop krijgt een teken als een tabblad dat je niet ziet op je wacht of mislukt is.

Het menubalkpaneel van Zembil toont je tabbladen ook. Klik op een ervan om Zembil op dat tabblad te tonen.

## Verplaatsen en eruit slepen

Sleep een tabblad langs de rij om het te verplaatsen; de andere tabbladen schuiven opzij. Druk tijdens het slepen op <kbd>Esc</kbd> om het terug te zetten.

Sleep je een tabblad naar beneden uit de rij, dan wordt het een klein fiche dat de aanwijzer volgt. Zet het neer op de terminal om het als splitsing bij het zichtbare tabblad te voegen: [Splitsingen en indelingen](/docs/splits/). Een tabblad dat het enige is, kun je er niet uit slepen.

## Een tabblad een naam geven

Dubbelklik op de titel van een tabblad, of klik met de rechtermuisknop op het tabblad en kies **Wijzig naam…**. Typ de naam en druk op <kbd>Return</kbd>; ook <kbd>Tab</kbd> of een klik ergens anders bewaart hem. Met <kbd>Esc</kbd> blijft de oude titel staan.

De naam blijft tot je het tabblad sluit, en de notch, de lijst **Alle tabbladen** en het menubalkpaneel gebruiken hem ook. Wil je terug naar de automatische titel, maak de naam dan leeg of kies **Herstel automatische naam** in het menu van het tabblad.

Wat de automatische titel laat zien (het programma, de map, het pad), kies je zelf: [Tabbladtitel](/docs/themes/#tabbladtitel).

## Wat een tabblad laat zien

Links op elk tabblad staat een klein teken:

- **Het teken van het programma** zolang er een programma in draait dat Zembil kent: Claude Code, Codex, npm, cargo, docker, kubectl, ssh, git, vim en nog veel meer. Zie [Claude Code en andere agents](/docs/ai-agents/).
- **Een ring** zolang een programma zijn voortgang meldt (de ring loopt vol) of een agent zoals Claude Code aan het werk is (de ring draait).
- **Een vraagteken** als een programma op je wacht, bijvoorbeeld een agent die om toestemming vraagt. Rechts op het tabblad staat dan het woord "wacht".
- **Een vinkje** of **een kruisje** als de beurt van een agent of een opdracht goed afliep of mislukte terwijl je niet naar het tabblad keek. Een opdracht telt alleen als hij minstens de **Minimale tijd** liep (Instellingen → **Notch**, 10 seconden tenzij je dat verandert). Het teken verdwijnt als je het tabblad opent.

Een stip rechts betekent dat een programma de bel liet gaan of een melding stuurde terwijl je niet naar het tabblad keek. Een tabblad met een splitsing toont naast de titel een klein deelvensterteken, en zijn tekens gelden voor zijn dringendste deelvenster: eerst een dat op je wacht, dan een dat mislukt is, dan een dat aan het werk is.

Houd de aanwijzer op een tabblad om de hele titel, de map en de opdracht die erin draait te zien. Draait er een agent in het tabblad, dan noemt de eerste regel ook de agent.

## Gebruik

Een kleine meter op een tabblad laat zien hoe hard de programma's erin werken. Houd de aanwijzer op de meter, of klik met de rechtermuisknop op het tabblad en kies **Gebruik…**, en er opent een kaart met:

- CPU over de laatste minuut als lijn, en het huidige gebruik als groot getal (**Inactief** als er niets werkt);
- geheugen, hetzelfde getal dat Activiteitenweergave toont;
- GPU, als het tabblad die gebruikt;
- het aantal processen, de opdracht die draait en sinds wanneer, en de processen die het meest gebruiken;
- één regel per deelvenster, als het tabblad een splitsing heeft.

![De gebruikskaart van een tabblad: CPU over de laatste minuut, geheugen, processen en de drukste daarvan](/img/docs/nl/resources-card.webp "Gebruik…")

De kaart sluit als de aanwijzer hem verlaat. Klik op de meter om hem open te houden; klik ernaast, klik nog een keer op de meter of druk op <kbd>Esc</kbd> om hem te sluiten.

De meter staat meestal op het tabblad waarin je zit en op het tabblad onder de aanwijzer. Een tabblad waarvan de programma's 10 seconden lang ongeveer een hele CPU-kern of meer dan 4 GB geheugen gebruiken, krijgt een amberkleurige meter, waar het ook in de rij staat. Hij wordt weer grijs zodra ze 5 seconden onder 0,7 kern en 3,2 GB blijven. Op smalle tabbladen staat de meter er alleen als hij amber is, en op heel smalle helemaal niet; open de kaart dan via het menu van het tabblad.

Zembil meet alleen als je het paneel ziet: elke 5 seconden, en elke seconde als er een kaart open is. Processen die als beheerder draaien (`sudo`), kunnen niet gemeten worden; de kaart zegt hoeveel het er zijn. De kaart heeft geen knop om een proces te stoppen.

## Tabbladen sluiten

| Toetsen | Wat er sluit |
|---|---|
| <kbd>⌘</kbd><kbd>W</kbd> | Het deelvenster waarin je zit; bij het laatste deelvenster het tabblad |
| <kbd>⌥</kbd><kbd>⌘</kbd><kbd>W</kbd> | Alle andere tabbladen |
| <kbd>⌃</kbd><kbd>⌘</kbd><kbd>W</kbd> | De tabbladen rechts |
| <kbd>⌃</kbd><kbd>⌥</kbd><kbd>⌘</kbd><kbd>W</kbd> | De tabbladen links |
| <kbd>⇧</kbd><kbd>⌘</kbd><kbd>W</kbd> | Alle tabbladen |

Je kunt ook klikken op de **✕** die verschijnt op een tabblad onder de aanwijzer, met de middelste muisknop op het tabblad klikken, of het contextmenu van het tabblad gebruiken: **Sluit tabblad**, **Sluit andere tabbladen**, **Sluit tabbladen rechts**, **Sluit tabbladen links** en **Sluit alle tabbladen**.

Draait er nog een opdracht in wat je sluit, dan sluit er nog niets. Een korte melding noemt de opdracht, bijvoorbeeld "“npm run dev” loopt nog. Druk nog een keer op ⌘W om te sluiten." Doe binnen een paar seconden hetzelfde nog een keer om het toch te sluiten.

Sluit je het laatste tabblad, dan gaat het paneel omhoog en staat er de volgende keer een nieuw tabblad klaar.

---
title: De voorvertoningskaart
description: Bekijk een bestand zonder de terminal te verlaten, en breng snel een wijziging aan.
section: terminal
order: 5
---

Print een opdracht of agent de naam van een bestand, dan kun je erin kijken zonder de terminal te verlaten. De voorvertoningskaart opent in het paneel, naast de naam waarop je klikte. Hij bedekt die naam nooit en verandert nooit het formaat van de terminal.

## De kaart openen

- <kbd>⌘</kbd>-klik op een bestand dat een opdracht heeft geprint: broncode, tekst, Markdown, een tabel, een log. (Afbeeldingen en pdf's openen in plaats daarvan in Voorvertoning, en weblinks in je browser.)
- Een map opent in Finder als je er met <kbd>⌘</kbd> op klikt. Wil je in de kaart zien wat erin zit, <kbd>⌥</kbd><kbd>⌘</kbd>-klik er dan op. Of zet **⌘-klik op map** op **Toont voorvertoning** in Instellingen → **Slimme links**, dan toont een gewone <kbd>⌘</kbd>-klik de kaart.
- <kbd>⌘</kbd>-klik met rechts op een bestand of map en kies **Snelle weergave**. (Voor afbeeldingen en pdf's biedt dit menu in plaats daarvan **Open in Voorvertoning**.)
- <kbd>⌘</kbd><kbd>Y</kbd> zet alle paden en links op het scherm op een rij. Druk op <kbd>Space</kbd> om de gekozen in de kaart te zien.

![De voorvertoningskaart naast de terminal, met een TypeScript-bestand en de knoppen Wijzig en VS Code in de kop](/img/docs/nl/smart-card.webp "De voorvertoningskaart")

Hoe paden gevonden en gecontroleerd worden, en welke hints je ziet als je er een aanwijst: [Slimme paden en links](/docs/smart-paths/).

## Wat de kaart toont

| Bestand | In de kaart |
|---|---|
| Code en tekst | De tekst met regelnummers, code in kleur. Noemde de opdracht een regel (`app.ts:45`), dan is die regel gemarkeerd. |
| Markdown | **Weergave** toont het opgemaakt, om te scrollen en tekst te selecteren. **Bron** toont de tekst. Een Markdown-bestand boven 2 MB opent als tekst. |
| CSV en TSV | **Weergave** toont een tabel van maximaal 1.000 rijen. **Bron** toont de tekst. |
| Bestanden boven 12 MB | De laatste 5.000 regels, of de 5.000 regels rond de genoemde regel. Alleen-lezen. |
| Afbeeldingen | De afbeelding, op de breedte van de kaart. |
| Video en audio | Een speler met een afspeelknop, de tijd, een balk om op te klikken of te slepen, en een knop om het geluid uit te zetten. Er speelt niets tot je op afspelen drukt. |
| Pdf | De pagina's, om te scrollen, in te zoomen en tekst te selecteren. Weblinks openen in je browser. Een beveiligde pdf vraagt om het wachtwoord. |
| Webpagina's (HTML) | **Weergave** toont de pagina, en de knoppen, formulieren en scripts erop werken. **Bron** toont de tekst. |
| Office-documenten en andere bestanden | Een voorvertoning van Snelle weergave in macOS. |
| Mappen | De 12 nieuwste onderdelen met hun grootte en leeftijd, en hoeveel er nog meer zijn. Verborgen bestanden worden weggelaten. Dubbelklik op een onderdeel om het in dezelfde kaart te openen. |

De kaart gebruikt het thema en het lettertype van je terminal.

Sommige voorvertoningen worden buiten Zembil getekend, door een Snelle weergave-extensie van macOS of van een andere app, bijvoorbeeld voor lettertypen, archieven of 3D-bestanden. In de kaart kun je daar niet doorheen scrollen. Probeer je het toch, dan zegt de kaart **Scrollen kan hier niet · Toon in Finder**: klik op **Toon in Finder** in de kop van de kaart en open het bestand van daaruit.

## Video en audio

Klik op de afspeelknop of op het beeld om af te spelen, en nog een keer om te pauzeren. Zodra de kaart de toetsen heeft, start en pauzeer je met <kbd>Space</kbd>, spring je met <kbd>←</kbd> en <kbd>→</kbd> 5 seconden terug en vooruit, en zet je met <kbd>M</kbd> het geluid uit.

Een video speelt nooit door als je hem niet ziet. Verberg je het paneel, dan pauzeert hij, en als het paneel terugkomt, staat hij nog op dezelfde plek. Sluit je de kaart of ga je naar een ander tabblad, dan stopt hij.

Van formaten die macOS niet kan afspelen, zoals WebM en MKV, zie je een voorvertoning van Snelle weergave.

## Markdown

Markdown-bestanden tekent Zembil zelf. De tekst scrolt met het muiswiel en het trackpad en, zodra de kaart de toetsen heeft, met de toetsen verderop.

- **Afbeeldingen** op je Mac die de tekst noemt, staan op hun plek. Bij afbeeldingen op internet zegt de kaart **Deze pagina laadt inhoud van internet**; tot je op **Laad** klikt, zie je in plaats daarvan hun beschrijving.
- **Links** naar webadressen openen in je browser. Een link naar een ander bestand op je schijf opent in de kaart.
- **Codeblokken** die hun taal noemen, zijn in kleur. Diagrammen, zoals Mermaid, en formules worden niet getekend: je ziet de code ervan.
- **Tekst zoeken** met <kbd>⌘</kbd><kbd>F</kbd> werkt in **Bron**.

## Webpagina's

Een HTML-bestand op je schijf werkt in de kaart zoals in een browser: je kunt op de knoppen klikken, formulieren invullen en video's afspelen. Noemde de opdracht een regel (`index.html:42`), dan opent de kaart op die regel in **Bron**.

- **Niets komt vanzelf van internet.** Verwijst een pagina naar internet, dan zegt de kaart **Deze pagina laadt inhoud van internet** en laadt ze niets tot je op **Laad** klikt. Een pagina kan alleen de bestanden in haar eigen map lezen.
- **Links** naar webadressen openen in je browser. Een link naar een ander bestand op je schijf opent in de kaart.
- **Toetsen**: klik in de pagina en die krijgt de toetsen, zodat je in de velden kunt typen. <kbd>Esc</kbd> sluit de kaart.

## Grootte, terugloop en plek

- **Breedte**: een kaart met tekst of code opent zo breed als de langste regels van het bestand nodig hebben, tot ongeveer driekwart van de terminal. Afbeeldingen, mappen en tabellen houden hun eigen grootte.
- **Lange regels**: de ronde knop met de returnpijl in de kop, of <kbd>⌥</kbd><kbd>Z</kbd> zodra de kaart de toetsen heeft, zet de terugloop van regels uit en aan. Zonder terugloop blijven lange regels heel en scrol je opzij. Zembil onthoudt je keuze voor de volgende kaart.
- **Grootte**: sleep aan een rand of hoek van de kaart. Een tekst- of codekaart die je van grootte hebt veranderd, houdt die grootte voor de volgende tot je Zembil afsluit.
- **Plek**: sleep de kaart aan haar kop (niet aan de knoppen) om haar te verplaatsen. Daar blijft ze zolang ze open is; de volgende kaart komt weer naast haar naam.

## Typen blijft in de terminal

De kaart neemt geen toetsen tot je erop klikt. Tot dan gaat alles wat je typt zoals altijd naar het programma in de terminal, en zegt de kop van de kaart **Toetsen naar terminal**. Een kaart pikt dus nooit een toets in waarop Claude Code of je shell zat te wachten.

Klik op de kaart en de kop zegt **Spatie · Esc sluit**, of **Spatie speelt af · Esc sluit** bij video en audio. (Een smalle kaart heeft geen ruimte voor deze woorden.) Nu zijn de toetsen van de kaart. Zolang je niet aan het wijzigen bent, doen ze dit:

| Toetsen | Wat ze doen |
|---|---|
| <kbd>↑</kbd> <kbd>↓</kbd> <kbd>Page Up</kbd> <kbd>Page Down</kbd> <kbd>Home</kbd> <kbd>End</kbd> | Scrollen |
| <kbd>⌘</kbd><kbd>F</kbd> | Tekst zoeken in het bestand |
| <kbd>⌘</kbd><kbd>C</kbd>, <kbd>⌘</kbd><kbd>A</kbd> | Kopiëren, alles selecteren |
| <kbd>⌥</kbd><kbd>Z</kbd> | Lange regels wel of niet laten teruglopen |
| <kbd>⌘</kbd><kbd>O</kbd> | Het bestand openen in je editor |
| <kbd>⌥</kbd><kbd>⌘</kbd><kbd>R</kbd> | Het bestand tonen in Finder |
| <kbd>Space</kbd> of <kbd>Esc</kbd> | De kaart sluiten (bij video en audio is <kbd>Space</kbd> afspelen en pauzeren) |
| <kbd>Return</kbd> of een letter | De kaart sluiten en de toets doorsturen naar het programma |
| <kbd>⌘</kbd><kbd>W</kbd> | De kaart sluiten (niet het tabblad) |

## Ergens anders openen

Welke knoppen in de kop van de kaart staan, hangt af van het bestand:

- **VS Code** (<kbd>⌘</kbd><kbd>O</kbd>) opent het bestand in je editor, op de regel. De knop houdt deze naam, maar opent de editor die je hebt gekozen bij **Editor voor ⌘O** in Instellingen → **Slimme links**.
- **Open in Voorvertoning** voor afbeeldingen en pdf's.
- **Open in browser** voor webpagina's.
- **Toon in Finder** (<kbd>⌥</kbd><kbd>⌘</kbd><kbd>R</kbd>) voor elk bestand en elke map: een knop met deze woorden, of de ronde knop met de map naast **✕**.
- **✕** sluit de kaart.

In een smalle kaart staan er symbolen op de knoppen in plaats van woorden. Houd de aanwijzer op een knop om te lezen wat hij doet.

## Wijzigen en bewaren

Voor een snelle verbetering heb je geen editor nodig:

1. Klik op **Wijzig**, of dubbelklik op een regel. De cursor gaat naar die regel.
2. Typ. Een stip naast de bestandsnaam betekent dat er niet-bewaarde wijzigingen zijn.
3. Druk op <kbd>⌘</kbd><kbd>S</kbd> of klik op **Bewaar**.

<kbd>⌘</kbd><kbd>Z</kbd> herstelt en <kbd>⇧</kbd><kbd>⌘</kbd><kbd>Z</kbd> doet het opnieuw. Er wordt niets bewaard tot je op <kbd>⌘</kbd><kbd>S</kbd> drukt. <kbd>Esc</kbd> stopt het wijzigen, en vraagt het eerst als er iets niet bewaard is.

Bestanden boven 12 MB zijn alleen-lezen.

## Als een agent het bestand verandert

Agents schrijven vaak in het bestand waar jij naar kijkt. De kaart houdt bij:

- **Geen niet-bewaarde wijzigingen:** de kaart volgt het bestand op schijf en laat de eerste gewijzigde regel oplichten (**Bijgewerkt · regel 12**).
- **Niet-bewaarde wijzigingen:** de kaart zegt **Gewijzigd op schijf** en biedt **Laad opnieuw** aan. Laad opnieuw haalt de nieuwe versie op, en <kbd>⌘</kbd><kbd>Z</kbd> brengt je eigen wijzigingen terug als je ze wilt.
- **Je drukt toch op Bewaar:** Zembil schrijft het nieuwere bestand niet over. De kaart zegt **Niet bewaard: nieuwere versie op schijf**. Laad opnieuw en breng je wijziging nog een keer aan.
- **Het bestand is verwijderd of verplaatst:** de kaart zegt **Het bestand is weg**.

Opgemaakte Markdown, een webpagina, pdf of video die veranderd is, toont de nieuwe versie en blijft op dezelfde plek staan.

Bestanden boven 12 MB worden niet gevolgd. Open de kaart opnieuw om nieuwe regels te zien.

## De kaart sluiten

- Heeft de kaart de toetsen, druk dan op <kbd>Esc</kbd> of <kbd>⌘</kbd><kbd>W</kbd>. (Voordat je op de kaart klikt, sluit <kbd>⌘</kbd><kbd>W</kbd> zoals altijd het deelvenster.)
- Klik op **✕**.
- Klik ergens in de terminal buiten de kaart. Die klik sluit alleen de kaart; het programma krijgt hem niet.

Heb je niet-bewaarde wijzigingen, dan vraagt de kaart het eerst: **Niet-bewaarde wijzigingen**, met **Bewaar**, **Gooi weg** en **Annuleer**. <kbd>Return</kbd> bewaart, <kbd>Esc</kbd> annuleert. Zembil vraagt hetzelfde voordat je het deelvenster of tabblad sluit waar het bestand vandaan kwam, en voordat je stopt.

Als je het paneel verbergt, blijven de kaart en je wijzigingen bewaard. Ze zijn er weer als het paneel naar beneden zakt, en een video die speelde, staat op pauze.

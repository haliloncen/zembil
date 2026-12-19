---
title: De globale toets
description: Toon en verberg Zembil vanuit elke app met F1, of kies een andere toets.
section: start
order: 3
---

Zembil heeft één toets die overal werkt: <kbd>F1</kbd>. Druk erop in welke app dan ook en het terminalpaneel zakt van boven je scherm naar beneden. Druk nog een keer en het paneel verdwijnt.

## Druk op F1

<kbd>F1</kbd> toont het paneel als het verborgen is en verbergt het als het te zien is. Het werkt welke app er ook vooraan staat.

De toets heeft geen toestemming nodig: Zembil vraagt niet om toegang tot Toegankelijkheid of Invoermonitoring. Hij blijft ook werken als een andere app een wachtwoordveld open heeft, terwijl macOS het toetsenbord dan voor de meeste apps afschermt.

Het menubalkpaneel herinnert je onder de naam Zembil aan de toets ("**F1** toont en verbergt"), en het klassieke menu zet hem achter **Toon paneel**, zoals in "Toon paneel (F1)". Zie [De menubalk](/docs/menu-bar/).

> [!NOTE]
> Zolang <kbd>F1</kbd> de toets van Zembil is, krijgt de app vooraan hem niet. Sommige apps gebruiken <kbd>F1</kbd> voor Help. Heb je hem daar nodig, kies dan hieronder een andere toets.

## F1 verandert de helderheid

Op veel Mac-toetsenborden regelt de bovenste rij de helderheid, het volume enzovoort, en hebben de F-toetsen <kbd>fn</kbd> nodig. Je kunt een van deze twee dingen doen:

- Druk op <kbd>fn</kbd><kbd>F1</kbd>. Op nieuwere toetsenborden is <kbd>fn</kbd> de toets met de wereldbol.
- Of laat de bovenste rij F-toetsen sturen: Systeeminstellingen → Toetsenbord → **Toetscombinaties…** → **Functietoetsen**, en zet **Gebruik F1, F2, enzovoort als standaardfunctietoetsen** aan.

Heeft je Mac <kbd>fn</kbd> nodig, dan staat dat in de instellingen van Zembil onder de toets: "Druk op deze Mac samen met fn".

## Een andere toets kiezen

1. Open de instellingen: <kbd>⌘</kbd><kbd>,</kbd> terwijl het paneel open is, of **Instellingen** in het menubalkpaneel.
2. Ga naar **Sneltoetsen**.
3. Klik onder **Toon en verberg het paneel** op de grote toets ("Klik om te wijzigen").
4. Staat er "Druk op de nieuwe sneltoets", druk dan op de toetsen die je wilt.

De nieuwe toets werkt meteen en blijft bewaard.

![Het onderdeel Sneltoetsen van de instellingen: de grote F1-toets onder Toon en verberg het paneel, en daaronder de lijst met de eigen sneltoetsen van de app](/img/docs/nl/settings-shortcuts.webp "Instellingen → Sneltoetsen")

Welke toetsen je kunt gebruiken:

- **F1 tot en met F20** werken los, of met <kbd>⌘</kbd>, <kbd>⌥</kbd>, <kbd>⌃</kbd> of <kbd>⇧</kbd>.
- **Elke andere toets** heeft <kbd>⌘</kbd>, <kbd>⌥</kbd> of <kbd>⌃</kbd> nodig, bijvoorbeeld <kbd>⌃</kbd><kbd>⌥</kbd><kbd>Space</kbd>. Een toets als een letter of <kbd>Space</kbd>, los of alleen met <kbd>⇧</kbd>, zou die toets overal onbruikbaar maken om mee te typen, dus Zembil weigert hem, bijvoorbeeld: "Spatie werkt niet los; voeg ⌘, ⌥ of ⌃ toe".

Zolang Zembil op de nieuwe toets wacht, doet de oude niets. Wil je stoppen zonder iets te veranderen, druk dan op <kbd>Esc</kbd>, klik op **Annuleer** of klik nog een keer op de grote toets.

Heb je een andere toets gekozen, dan brengt **Gebruik F1** boven de grote toets je terug naar de standaardtoets.

Weigert macOS een toets, dan meldt Zembil dat onder de toets, bijvoorbeeld "⌃⌥Spatie kon niet worden geregistreerd (fout -50). Probeer een andere toets.", en wacht het op een andere.

De lijst onder **In de app** toont de andere sneltoetsen van Zembil. Die kun je niet veranderen; ze staan allemaal op [Toetscombinaties](/docs/shortcuts/).

## Als een andere app de toets al gebruikt

macOS laat twee apps dezelfde toets nemen. Een druk op de toets kan dan beide apps openen, of alleen de andere. Daarom kijkt Zembil eerst of een andere app de toets al heeft, voordat het hem neemt.

Is dat zo, dan neemt Zembil de toets toch, zodat hij werkt waar dat kan, en laat het je dat weten:

- **Bij de notch**, 30 seconden lang: "F1 wordt door een andere app gebruikt", met **Gebruik F2** en **Wijzig sneltoets…**. Een klik op de kaart opent de instellingen voor sneltoetsen.
- **In Instellingen → Sneltoetsen**: dezelfde zin in oranje onder de toets, met dezelfde twee knoppen.
- **In het menubalkpaneel**: een waarschuwing op de plek van "F1 toont en verbergt", met dezelfde twee knoppen. Het klassieke menu heeft "F1 wordt door een andere app gebruikt; kies een andere sneltoets…".

De knoppen:

- **Gebruik F2** schakelt meteen over op <kbd>F2</kbd> en houdt die. Zembil biedt hem alleen aan zolang er geen andere app bekend is die <kbd>F2</kbd> heeft.
- **Wijzig sneltoets…** opent Instellingen → Sneltoetsen en wacht op een nieuwe toets.

Zolang de toets gedeeld wordt, laat Zembil hem weg uit zijn menu's en de notch, omdat hij misschien niet doet wat er staat. Stopt de andere app, dan vraagt Zembil de toets opnieuw aan. Is hij nu vrij, dan verdwijnen de waarschuwingen en staat de toets weer in de menu's.

Kan de notch de waarschuwing niet tonen (je hebt **Toon status als het paneel verborgen is** uitgezet in Instellingen → **Notch**, of je scherm heeft geen notch en de capsule in de menubalk staat uit), dan meldt het paneel het één keer bovenaan de terminal, de volgende keer dat het naar beneden zakt.

> [!NOTE]
> Zembil ziet alleen apps die de toets op de gewone manier als sneltoets nemen. Een app die het toetsenbord op een andere manier in de gaten houdt, ziet het niet, en het kan ook niet zien of de bovenste rij van je toetsenbord de helderheid regelt (zie hierboven). Opent de toets ook iets anders en zegt Zembil niets, kies dan een andere toets in Instellingen → Sneltoetsen.

## Als Zembil met F2 start

De eerste keer dat Zembil start, probeert het <kbd>F1</kbd>. Heeft een andere app <kbd>F1</kbd> al, dan neemt Zembil <kbd>F2</kbd>, houdt die en meldt dat één keer bij de notch: "Zembil gebruikt F2" en "Een andere app gebruikt F1", met **Wijzig sneltoets…**. Is <kbd>F2</kbd> ook bezet, dan blijft Zembil gedeeld bij <kbd>F1</kbd> en biedt het alleen **Wijzig sneltoets…** aan.

Vroege previewbuilds van Zembil gebruikten <kbd>F2</kbd>. De eerste keer dat een build met <kbd>F1</kbd> start, wordt een kale <kbd>F2</kbd> eenmalig <kbd>F1</kbd>. Elke andere toets die je had gekozen, blijft zoals hij is. Wil je <kbd>F2</kbd> terug, kies die dan in de instellingen: de overstap gebeurt nooit nog een keer. Heeft een andere app op dat moment <kbd>F1</kbd>, dan blijft Zembil bij <kbd>F2</kbd> en zegt het "Zembil blijft bij F2".

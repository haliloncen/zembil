---
title: Slimme paden en links
description: Open bestanden, mappen en links die in de terminal verschijnen met ⌘-klik.
section: terminal
order: 4
---

Opdrachten en agents printen voortdurend bestandsnamen, mappen en webadressen. In Zembil open je ze meteen waar ze staan, met <kbd>⌘</kbd>. Zonder <kbd>⌘</kbd> verandert er niets: elke klik en elke toets gaat zoals altijd naar het programma in de terminal.

## ⌘-klik op een pad of link

Houd <kbd>⌘</kbd> ingedrukt en beweeg de aanwijzer over een pad of een webadres. Zembil controleert of het bestand of de map echt bestaat en markeert het dan: een tint met een onderstreping, de aanwijzer wordt een handje, en een klein label aan het eind van de regel toont het volledige pad en wat een klik gaat doen. Tekst die er alleen uitziet als een pad, of een bestand dat er niet is, blijft ongemarkeerd.

Klik erop, met <kbd>⌘</kbd> nog ingedrukt:

| Waar je op klikt | Wat er gebeurt |
|---|---|
| Een weblink (http of https) | Hij opent op de achtergrond in je browser, dus je blijft in de terminal. |
| Een afbeelding of een pdf | Hij opent in Voorvertoning. |
| Een map | Hij opent in Finder (dat kun je veranderen, zie [Mappen](#mappen)). |
| Elk ander bestand | Het opent in de [voorvertoningskaart](/docs/preview-card/), in de terminal. |
| Een app, een programma of een projectbundel zoals `.xcodeproj` | Het wordt alleen in Finder getoond, nooit uitgevoerd. |
| Een ander soort link | Zembil vraagt het eerst: "Deze link openen?", met het adres en de app die hem zou openen. |

Ook een weblink vraagt het eerst als het adres je zou kunnen misleiden: er staat een gebruikersnaam of wachtwoord in, de naam gebruikt letters die op andere letters lijken, of de tekst die je ziet noemt een andere site dan de site die opent.

Links die code kunnen uitvoeren, zoals `javascript:` of `smb:`, openen nooit: het label zegt dan "niet geopend: dit soort link kan code uitvoeren".

Zembil vindt paden in veel vormen: met een regelnummer (`src/app.ts:12:3`), tussen aanhalingstekens of in Markdown, verdeeld over twee regels, `file://`-adressen, en de `a/`- en `b/`-paden van een git diff. Relatieve paden worden opgezocht vanuit de map waarin je shell staat, en vanuit de map van het programma dat erin draait.

## Een bestand openen in je editor

Houd <kbd>⌘</kbd> boven een bestand en druk op <kbd>O</kbd> (<kbd>⌘</kbd><kbd>O</kbd>). Het bestand opent in je editor, op de regel die de terminal noemde.

Zembil kent Visual Studio Code, Cursor, Zed, Sublime Text, Nova, BBEdit, Xcode en Teksteditor. Het gebruikt de editor die je hebt gekozen bij **Editor voor ⌘O** in Instellingen → **Slimme links**; is die niet geïnstalleerd, dan de eerste uit deze lijst die er wel is. Teksteditor opent het bestand zonder naar de regel te gaan.

Op een link gaat <kbd>⌘</kbd><kbd>O</kbd> gewoon naar het programma in de terminal.

## Het menu: ⌘-klik met rechts

Houd <kbd>⌘</kbd> ingedrukt en klik met de rechtermuisknop op een gemarkeerd pad of een gemarkeerde link voor het menu. Wat het aanbiedt, hangt af van waar je op klikte:

- **Een bestand**: **Snelle weergave** (de voorvertoningskaart), **Open in Visual Studio Code op regel 12** (met de naam van jouw editor, en de regel als de terminal er een noemde), **Toon in Finder**, **Kopieer pad**
- **Een map**: **Snelle weergave**, **Open in Finder**, **Nieuw tabblad hier**, **Kopieer pad**
- **Een afbeelding of een pdf**: **Open in Voorvertoning**, **Toon in Finder**, **Kopieer pad**
- **Een app**: **Toon in Finder**, **Kopieer pad**
- **Een link**: **Open in browser**, **Kopieer link**

Heb je tekst geselecteerd, dan staat **Kopieer** bovenaan. Kies met de pijltoetsen en <kbd>Return</kbd>, sluit met <kbd>Esc</kbd>. Een gewone klik met rechts, zonder <kbd>⌘</kbd>, toont nog steeds het gewone menu van de terminal.

## Alles op het scherm: ⌘Y

<kbd>⌘</kbd><kbd>Y</kbd> zet alle bestanden, mappen en links op het scherm op een rij aan de rechterrand van de terminal, onder **Op het scherm**. Bestanden en mappen die in de laatste 10 minuten zijn gewijzigd, staan bovenaan onder **Net gewijzigd**, dan volgen **Overige** en **Links**.

- Met <kbd>↑</kbd> en <kbd>↓</kbd> loop je door de lijst.
- <kbd>Space</kbd> toont of verbergt naast de lijst een voorvertoning van het gekozen bestand.
- <kbd>⌥</kbd><kbd>⌘</kbd><kbd>R</kbd> toont het gekozen bestand in Finder.
- <kbd>Return</kbd> doet het belangrijkste ermee: code- en tekstbestanden openen in je editor, afbeeldingen en pdf's in Voorvertoning, links in je browser, en mappen en andere bestanden worden in Finder getoond.
- <kbd>Esc</kbd> of nog een keer <kbd>⌘</kbd><kbd>Y</kbd> sluit de lijst. Een letter typen sluit hem ook, en de letter gaat naar het programma.

![De lijst Op het scherm aan de rechterrand van de terminal, met de bestanden en links die op het scherm gevonden zijn](/img/docs/nl/smart-list.webp "De lijst van ⌘Y")

## Via ssh en in andere programma's

Zembil controleert paden op je Mac, dus het is voorzichtig waar ze bij een andere computer kunnen horen:

- **ssh, mosh, et, kubectl, docker, podman, orb en limactl**: alleen weblinks worden gemarkeerd, en het label noemt het programma, bijvoorbeeld "ssh · alleen links". Paden staan daar op de andere machine. Hetzelfde geldt als je shell meldt dat zijn map op een andere computer staat.
- **tmux**: alleen volledige paden (`/…` en `~/…`) worden gemarkeerd, omdat Zembil niet kan zien in welke map een tmux-deelvenster staat.
- **Andere programma's vooraan**, zoals vim of psql: paden worden gemarkeerd met "lokaal:" in het label, als herinnering dat ze op deze Mac zijn gevonden.

Mappen op netwerkschijven worden nooit gecontroleerd, dus paden daar worden niet gemarkeerd. Een trage schijf houdt de terminal nooit op: Zembil geeft het op als kijken te lang duurt.

## Hints bij aanwijzen

Blijft de aanwijzer even op een pad of link staan zonder <kbd>⌘</kbd>, dan zet Zembil er een stippellijn onder. De eerste paar keer toont het ook een kleine tip, zoals "⌘-klik voor een voorvertoning · ⌘O opent in je editor" of "⌘-klik om te openen in Finder". Na de eerste vijf tips van een soort zie je er hoogstens één per dag, en zodra je ⌘-klik op dat soort hebt gebruikt, stopt die tip. Verder verandert er niets: de aanwijzer en het programma doen hetzelfde als altijd.

Kies hoeveel je ziet in Instellingen → **Slimme links** → **Hints bij aanwijzen**:

- **Uit**: geen hints.
- **Alleen lijn**: de stippellijn, geen tip.
- **Lijn en tip** (de standaard).

## Mappen

Instellingen → **Slimme links** → **⌘-klik op map** bepaalt wat een ⌘-klik op een map doet:

- **Opent in Finder** (de standaard): de map opent in een Finder-venster. Wil je de map in plaats daarvan in de voorvertoningskaart zien, <kbd>⌥</kbd><kbd>⌘</kbd>-klik er dan op.
- **Toont voorvertoning**: de inhoud van de map verschijnt in de [voorvertoningskaart](/docs/preview-card/), in de terminal.

Een symbolische link naar een map, zoals `/tmp`, telt als map.

![Het onderdeel Slimme links van de instellingen, met Slimme paden en links aangezet, Hints bij aanwijzen, ⌘-klik op map en Editor voor ⌘O](/img/docs/nl/settings-smart-links.webp "Instellingen → Slimme links")

## Uitzetten

Zet **Slimme paden en links** uit in Instellingen → **Slimme links**. De terminal gedraagt zich dan precies zoals zonder deze functie: <kbd>⌘</kbd> markeert niets, <kbd>⌘</kbd><kbd>O</kbd> en <kbd>⌘</kbd><kbd>Y</kbd> gaan naar het programma, en er verschijnen geen hints.

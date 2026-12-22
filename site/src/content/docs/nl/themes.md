---
title: Thema's en weergave
description: Kies een van de 40 thema's, een lettertype en hoe je tabbladen heten.
section: look
order: 1
---

## Een thema kiezen

Open de instellingen (<kbd>⌘</kbd><kbd>,</kbd>, het tandwiel rechts van de tabbladrij, of **Instellingen** in het menubalkpaneel van Zembil) en ga naar **Weergave**. Elk thema is een kleine, levende terminal; klik op een ervan en alle tabbladen nemen het meteen over. Wombat is de standaard.

![Instellingen → Weergave: de themagalerij, dan het lettertype, de grootte, de regelafstand en Tabbladtitel](/img/docs/nl/settings-appearance.webp "Instellingen → Weergave")

De galerij toont eerst twaalf thema's: acht donkere onder **Donker** en vier lichte onder **Licht**. **Meer thema’s** toont ze alle 40, **Minder thema’s** gaat terug naar de twaalf. Heb je een thema van verderop gekozen, dan houdt het een plek tussen de twaalf, zodat je je keuze altijd ziet.

| | Thema's |
|---|---|
| Donker, eerste acht | Wombat, Grafit, Nord, Gruvbox Dark, Tokyo Night, Catppuccin Mocha, Rosé Pine, Dracula |
| Donker, onder Meer thema’s | One Dark, Monokai Pro, GitHub Dark, Solarized Dark, Night Owl, Kanagawa, Everforest, Ayu Dark, Catppuccin Macchiato, Catppuccin Frappé, Rosé Pine Moon, Tokyo Night Storm, Monokai, Ayu Mirage, Material Ocean, SynthWave ’84, Cobalt2, Snazzy, Nightfox, Vesper |
| Licht, eerste vier | Gün, Kâğıt, Gruvbox Light, Buz |
| Licht, onder Meer thema’s | Catppuccin Latte, GitHub Light, One Light, Solarized Light, Rosé Pine Dawn, Tokyo Night Day, Ayu Light, Everforest Light |

Grafit, Gün, Kâğıt en Buz zijn van Zembil zelf; hun namen zijn Turks voor grafiet, dag, papier en ijs. De andere houden de namen die hun makers ze gaven.

## Licht en donker

Het thema bepaalt meer dan de kleuren van de terminal. Met een licht thema wordt het hele paneel licht: de tabbladrij, de tabbladmenu's, het agentsdashboard en de voorvertoningskaart. De accentkleur van de bedieningselementen is het eigen blauw van het thema, dus die verandert ook mee. Het menubalkpaneel van Zembil is de uitzondering: dat volgt de lichte of donkere weergave van macOS, net als de menubalk. Dat geldt ook voor het instellingenvenster: het is licht of donker zoals macOS is ingesteld, en alleen de accentkleur van de bedieningselementen komt uit het thema.

Programma's schrijven bijzaken vaak in een vage kleur die sommige thema's bijna onzichtbaar maken. Zembil maakt zulke kleuren net genoeg lichter of donkerder om ze te kunnen lezen, en laat de rest van het thema zoals de maker het tekende.

## Lettertype

Onder **Tekst** schuiven de lettertypen onder een glazen lens door, elk in zijn eigen letters geschreven. Sleep ze, scroll, gebruik de pijltoetsen of klik op een kaart; het lettertype dat in de lens tot stilstand komt, is het lettertype dat je gebruikt. De lijst bevat de monospaced lettertypen die op je Mac zijn geïnstalleerd. Zembil leest hem de eerste keer dat je de instellingen opent, dus een lettertype dat je later installeert, verschijnt pas nadat je Zembil hebt gestopt en opnieuw hebt geopend.

| Schuifregelaar | Bereik | Standaard |
|---|---|---|
| **Grootte** | 11 tot 20 pt | 14 pt |
| **Regelafstand** | 1,1 tot 1,8 keer de lettergrootte | 1,4 |

Sleep een schuifregelaar, of klik op het getal en typ een waarde. Dubbelklik op een schuifregelaar om terug te gaan naar de standaardwaarde.

## Tabbladtitel

Onder **Tabbladtitel** kies je hoe een tabblad heet als je het zelf geen naam hebt gegeven. Het voorbeeld rechts van het bijschrift laat je keuze zien op een tabblad waarin `claude` draait.

| Keuze | Het tabblad toont |
|---|---|
| **Automatisch** (standaard) | Waar de sessie van een agent over gaat, of wat er anders in draait, met de eigen titel of de opdracht; de map als er niets draait |
| **Map** | De naam van de map |
| **Pad** | Het pad van de map, van links ingekort als er weinig ruimte is |
| **Programma** | De opdracht en de map, zoals `pnpm dev · web`; alleen de map als er niets draait |

Zouden twee tabbladen dezelfde titel krijgen, dan voegt Zembil een deel van het pad van de map toe om ze uit elkaar te houden. Een naam die je een tabblad zelf geeft, wint altijd: [Een tabblad een naam geven](/docs/tabs/#een-tabblad-een-naam-geven).

## Achtergrond en dekking

Hoeveel van je bureaublad door het paneel heen schijnt, stel je niet in bij **Weergave** maar in Instellingen → **Paneel**: **Achtergrond** (**Glas**, **Vervaagd** of **Dekkend**) en **Dekking**, met **Tekstcontrast** eronder. Zie [Achtergrond en dekking](/docs/panel/#achtergrond-en-dekking).

Een licht thema op een donker bureaublad, of andersom, kan de tekst moeilijk leesbaar maken als het paneel veel doorlaat. **Tekstcontrast** waarschuwt je dan.

> [!TIP]
> Zet je Verminder transparantie aan in Systeeminstellingen → Toegankelijkheid → Weergave, dan is het paneel dekkend, wat je daar ook kiest.

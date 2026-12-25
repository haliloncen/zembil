---
title: Problemen oplossen en veelgestelde vragen
description: Antwoorden als iets niet werkt zoals je verwacht.
section: help
order: 2
---

## F1 doet niets

- **De bovenste rij van je toetsenbord regelt helderheid en geluid.** Op veel Macs is dat zo. Druk op <kbd>fn</kbd><kbd>F1</kbd>, of zet **Gebruik F1, F2, enzovoort als standaardfunctietoetsen** aan in Systeeminstellingen → Toetsenbord → Toetscombinaties… → Functietoetsen. Heeft je Mac <kbd>fn</kbd> nodig, dan staat dat in Instellingen → **Sneltoetsen** onder de toets: "Druk op deze Mac samen met fn".
- **Zembil gebruikt F2.** Had een andere app F1 al toen je Zembil voor het eerst opende, dan nam Zembil F2 en meldde het dat: "Zembil gebruikt F2". Druk op <kbd>F2</kbd>, of kies een andere toets in Instellingen → **Sneltoetsen**.
- **Een andere app gebruikt F1 ook.** Zembil zegt dan "F1 wordt door een andere app gebruikt" in de notch, in het menubalkpaneel en in Instellingen → **Sneltoetsen**. F1 kan dan beide apps tegelijk openen. Klik op **Gebruik F2** (aangeboden tenzij F2 ook bezet is), of op **Wijzig sneltoets…** om zelf een toets in te drukken.
- **Het systeem weigerde de toets.** Zembil zegt "F1 kon niet worden geregistreerd" met een foutnummer. Kies een andere toets in Instellingen → **Sneltoetsen**.
- **Zembil draait niet.** Zoek het onderdeel in de menubalk. Staat het er niet, open Zembil dan vanuit je map Apps.

Sommige apps vangen toetsen af op een manier die geen andere app kan zien. Doet F1 nog steeds niets, kies dan een andere toets. Meer in [De globale toets](/docs/global-key/).

## Het paneel zakt op het verkeerde scherm naar beneden

Het paneel zakt naar beneden op het scherm waar de aanwijzer staat. Verberg het, zet de aanwijzer op het scherm dat je wilt en druk weer op <kbd>F1</kbd>.

## Het paneel verdwijnt niet als ik ergens anders klik

Dat is expres: het paneel blijft open tot je het verbergt, zodat je een opdracht in de gaten kunt houden terwijl je in een andere app werkt. Druk nog een keer op <kbd>F1</kbd>, of klik op **Verberg Zembil** in het menubalkpaneel. Wil je liever dat het paneel vanzelf opzij gaat, zie dan [Tonen en verbergen](/docs/panel/#tonen-en-verbergen).

Het paneel verdwijnt ook als je het laatste tabblad sluit. De volgende keer dat het naar beneden zakt, staat er een nieuw tabblad klaar.

## De tekst is slecht leesbaar boven mijn bureaublad

Open Instellingen → **Paneel**. Zet **Dekking** hoger, of zet **Achtergrond** op **Dekkend**. **Tekstcontrast** daaronder laat zien hoe leesbaar de tekst is; onder 7:1 krijgt het een waarschuwingsteken. Zie [Het paneel](/docs/panel/).

## De notch toont niets

- **Het paneel is open.** Het eiland laat zien wat je tabbladen doen zolang het paneel verborgen is. Als het paneel open is, laten de tabbladen het zien.
- **De status staat uit.** Zet **Toon status als het paneel verborgen is** aan in Instellingen → **Notch**.
- **De opdracht was kort.** Opdrachten die korter duren dan de **Minimale tijd** (in het begin 10 seconden), komen nooit bij de notch. Zet hem lager in Instellingen → **Notch**, tot 0.
- **Kaarten staan uit.** Staat **Blijft open** op **Uit**, dan opent er geen kaart vanzelf: het resultaat staat even in een paar woorden naast de notch. Wijs het eiland aan om meer te zien.
- **Je scherm heeft geen notch.** Zembil toont dan een kleine capsule in de menubalk, zolang **Toon in menubalk zonder notch** aanstaat.

Meer in [De notch en de mascottes](/docs/notch/).

## Een agent wordt niet herkend

Zembil kent de agents die op [Claude Code en andere agents](/docs/ai-agents/) staan. Het herkent ze aan de opdracht die je typte, het programma dat in het tabblad draait en de venstertitel die de agent instelt. Sommige dingen verbergen een agent:

- **Een eigen script start hem.** Zembil ziet het script, niet de agent. Het kan het nog wel afleiden uit de venstertitel die de agent instelt, en bij Claude Code uit zijn eigen meldingen.
- **Hij draait in tmux of screen, of via ssh op een andere computer.** Zembil ziet tmux, screen of ssh in het tabblad, dus de agent wordt misschien niet herkend.
- **Hij staat niet in de lijst.** Zembil laat nog steeds zien wanneer zijn opdracht start, hoe lang hij loopt en hoe hij eindigt.

Toont het tabblad de agent maar springt het nooit op **wacht**: sommige agents vragen iets alleen door de terminalbel te laten gaan of in hun eigen scherm, en die vragen kan Zembil niet lezen.

## De getallen in het dashboard lijken niet te kloppen

Het tokentotaal in het [agentsdashboard](/docs/agents-dashboard/) van Zembil wijkt meestal af van de Stats in `/usage` van Claude Code. Beide kloppen, maar over verschillende dingen:

- **Claude Code telt een antwoord meer dan één keer.** Zijn bestanden hebben één regel voor elk onderdeel van een antwoord (wat tekst, een toolaanroep), en elke regel herhaalt de getallen van het antwoord. Zijn Stats tellen elke regel op: in onze metingen ongeveer 2,3 keer het echte aantal antwoorden. Zembil telt elk antwoord één keer.
- **Claude Code laat workflowagents weg.** Zembil telt ook de agents die workflows starten.
- **Claude Code verwijdert oude transcripten, na 30 dagen tenzij je dat hebt veranderd, maar zijn Stats houden de totalen.** Zembil telt wat het vindt in de bestanden op je Mac. Het bewaart de getallen van bestanden die Claude Code later verwijdert, maar dagen die verwijderd waren voordat Zembil ze voor het eerst las, staan niet in zijn **Altijd**.

Nog twee dingen om te weten:

- De kosten zijn een schatting tegen de lijstprijzen van de API. Abonnementen worden niet meegerekend.
- Cursor bewaart geen tokenaantallen op schijf, dus Zembil toont alleen de sessies en de actieve tijd.

## Zembil opent niet bij het inloggen

- Controleer of **Open bij inloggen** aanstaat in Instellingen → **Algemeen**.
- Staat er **Wacht op je toestemming in Systeeminstellingen.**, klik dan op **Open inlogonderdelen…** en sta Zembil daar toe.
- Bij het inloggen start Zembil stil: er zakt geen paneel naar beneden, alleen het onderdeel verschijnt in de menubalk. Druk op <kbd>F1</kbd> om het paneel naar beneden te halen.
- macOS opent het exemplaar van Zembil waarin je de schakelaar hebt aangezet. Gebruik je nu een ander exemplaar, zet de schakelaar daarin dan uit en weer aan.

Meer in [Instellingen](/docs/settings/).

## De update wordt niet geïnstalleerd

Zembil kijkt één keer per dag of er een nieuwe versie is, downloadt die op de achtergrond en installeert hem als je Zembil stopt. De update wacht dus tot je stopt:

- De notch zegt "Zembil 1.0.1 staat klaar" (met het nummer van de nieuwe versie). Klik op **Herstart nu** om hem meteen te installeren. Lopen er opdrachten, dan vraagt Zembil het eerst, omdat herstarten ze stopt.
- Zolang het paneel open is, is het eiland verborgen; de melding komt als je het paneel verbergt. Het menubalkpaneel van Zembil toont de update ook, met **Herstart nu**.
- Staat **Automatisch downloaden en installeren** uit (bij **Over**), dan zegt de notch "Zembil 1.0.1 is beschikbaar" met **Bekijk update** en **Later**.

Zelf controleren doe je met **Controleer op updates…** in het menubalkpaneel van Zembil of bij **Over**.

Heb je Zembil met Homebrew geïnstalleerd, dan werkt het zichzelf nog steeds bij. `brew upgrade` laat het met rust. Meer in [Updates](/docs/updates/).

## Is Zembil gratis?

Ja. Zembil is open source onder de Apache 2.0-licentie. De naam Zembil, het symbool en de mascottes vallen niet onder de licentie.

## Waarom staat het niet in de Mac App Store?

Een terminal moet je echte shell kunnen starten, en de sandbox van de App Store staat dat niet toe. Zembil komt daarom van GitHub, ondertekend met een Developer ID en gecontroleerd door Apple, dus het opent zoals elke andere Mac-app.

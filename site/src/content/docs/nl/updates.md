---
title: Updates
description: Hoe Zembil op updates controleert, ze installeert, en hoe je zelf controleert.
section: app
order: 3
---

## Automatische updates

Zembil kijkt één keer per dag of er een nieuwe versie is. Is die er, dan downloadt het hem op de achtergrond en installeert het hem de volgende keer dat je Zembil stopt. Je hoeft niets te doen, en Zembil vraagt je niet of het mag controleren.

Elke update is ondertekend. Zembil controleert de handtekening voordat het iets uitpakt, en weigert een update die niet klopt. De lijst met versies komt van `zembil.halil.works`, de update zelf van de GitHub-releases van het project.

## Als een update klaarstaat

Is een update gedownload, dan meldt de notch dat een minuut lang: **Zembil 1.0.1 staat klaar** en "Installeert bij afsluiten.", met twee knoppen: Staan de geluiden aan, dan speelt de melding een eigen geluid, Submarine (zie [Geluiden](/docs/sounds/)).

- **Herstart nu** stopt Zembil, installeert de update en opent Zembil opnieuw.
- **Release-notities** opent de pagina van de release op GitHub, zodat je ziet wat er veranderd is.

Klik op de melding zelf om Over Zembil te openen. Is het paneel op dat moment open, dan wacht de melding tot je het wegzet. Het opent in het onderdeel **Over** van het instellingenvenster.

Je hoeft niet meteen te herstarten. Tot je stopt, wacht de update op drie plekken:

- In het menubalkpaneel van Zembil, als rij met **Herstart nu**.
- In het klassieke menu, dat opent als je met de rechtermuisknop of met Control op het menubalksymbool klikt, als **Herstart om Zembil 1.0.1 te installeren**.
- In Over Zembil, met **Herstart nu** en "Zembil 1.0.1 wordt bij afsluiten geïnstalleerd".

![Het menubalkpaneel van Zembil met de rij Zembil 1.0.1 staat klaar en de knop Herstart nu](/img/docs/nl/menu-update.webp "Een update wacht in het menubalkpaneel.")

Lopen er nog opdrachten in je tabbladen als je **Herstart nu** kiest, dan vraagt Zembil het eerst: "Er lopen nog 2 opdrachten. Herstarten om de update te installeren stopt ze." Kies **Toch herstarten**, of **Annuleer** om ze af te laten maken.

De eerste keer dat de nieuwe versie start, zegt de notch **Zembil bijgewerkt**, met het nieuwe versienummer.

## Zelf controleren

Kies **Controleer op updates…**. Dat staat op drie plekken:

- onderaan het menubalkpaneel van Zembil;
- in het klassieke menu van het menubalksymbool;
- in Over Zembil, onder het versienummer.

Een handmatige controle gebruikt het standaard updatevenster dat veel Mac-apps delen: het zegt dat Zembil bijgewerkt is, of toont de nieuwe versie met de notities en biedt aan hem te installeren. Wacht er al een update tot je stopt, dan laat het menubalkpaneel dit onderdeel weg: de rij met **Herstart nu** neemt zijn plek in.

Over Zembil vertelt ook wanneer Zembil het laatst heeft gecontroleerd ("Gecontroleerd 3 min. geleden") of dat het nu aan het controleren is. Open Over vanuit de onderkant van het menubalkpaneel, met **Over Zembil** in het klassieke menu, of met **Over** in de navigatiekolom van het instellingenvenster.

![Over Zembil: de versie, Controleer op updates… met de tijd van de laatste controle, en de schakelaar Automatisch downloaden en installeren](/img/docs/nl/about-updates.webp "Over Zembil")

## Updates zelf installeren

Zet **Automatisch downloaden en installeren** uit in Over Zembil als je liever zelf kiest wanneer je installeert. Zembil kijkt nog steeds één keer per dag, maar downloadt niets uit zichzelf. Vindt het een versie, dan zegt de notch **Zembil 1.0.1 is beschikbaar** en "Installeer wanneer je wilt.":

- **Bekijk update** opent het updatevenster met de release-notities en de installeerknop.
- **Later** zet de melding weg. Het menubalkpaneel van Zembil houdt een rij **Zembil 1.0.1 is beschikbaar** met **Bekijk update**, en het klassieke menu een onderdeel met dezelfde naam, voor als je er klaar voor bent.

Deze schakelaar hoort bij het updatesysteem, niet bij de instellingen van Zembil, dus het bestand dat **Exporteer** onderaan de navigatiekolom van de instellingen bewaart, neemt hem niet mee.

## Homebrew

Heb je Zembil met Homebrew geïnstalleerd, dan werkt het zichzelf nog steeds bij zoals hier beschreven. Daarom laat `brew upgrade` het met rust; `brew upgrade --greedy` werkt het ook via Homebrew bij. Beide manieren installeren dezelfde ondertekende app.

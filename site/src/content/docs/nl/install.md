---
title: Zembil installeren
description: Haal Zembil van GitHub of installeer het met Homebrew, en open het voor de eerste keer.
section: start
order: 1
---

## Wat je nodig hebt

Een Mac met Apple-chip en macOS 26 of nieuwer. Zembil is gratis en open source.

## De schijfkopie downloaden

1. Download `Zembil-<version>.dmg` van [GitHub Releases](https://github.com/haliloncen/zembil/releases/latest).
2. Open het bestand en sleep Zembil in het venster naar de map Apps.
3. Werp de schijfkopie uit.

Zembil is ondertekend met een Developer ID en door Apple gecontroleerd (notarized), dus het opent zoals elke andere Mac-app. De eerste keer dat je het opent, vraagt macOS misschien of je een app wilt openen die van het internet komt: kies **Open**.

## Installeren met Homebrew

```sh
brew install --cask haliloncen/tap/zembil
```

Homebrew downloadt dezelfde schijfkopie van GitHub en zet Zembil in Apps.

> [!NOTE]
> Zembil werkt zichzelf bij, dus `brew upgrade` laat het met rust, tenzij je `--greedy` toevoegt. Zie [Updates](/docs/updates/).

## Zembil openen

Open Zembil vanuit Apps of met Spotlight. De eerste keer zakt het paneel van boven je scherm naar beneden en begint een korte rondleiding: [De eerste keer openen en de rondleiding](/docs/first-launch/).

Daarna druk je op <kbd>F1</kbd> om het paneel te tonen en te verbergen. Regelt de bovenste rij van je toetsenbord de helderheid en het volume, druk dan op <kbd>fn</kbd><kbd>F1</kbd>, of kies een andere toets: [De globale toets](/docs/global-key/).

Er draait altijd maar één exemplaar van Zembil. Open je het opnieuw terwijl het al draait, dan zakt het paneel naar beneden.

## Waar Zembil woont

Zembil heeft geen symbool in het Dock en geen venster in de appkiezer. Het woont in de menubalk, waar een klik op de vleermuis het menubalkpaneel van Zembil opent, en in de notch, die laat zien waar je tabbladen mee bezig zijn. Zie [De menubalk](/docs/menu-bar/) en [De notch en de mascottes](/docs/notch/).

## Toestemmingen

Zembil vraagt geen speciale toestemming. De globale toets werkt zonder toegang tot Toegankelijkheid of Invoermonitoring, en blijft werken als een wachtwoordveld het toetsenbord heeft.

Wil een opdracht die je in Zembil uitvoert bij je map Bureaublad, Documenten of Downloads, een verwisselbare schijf of netwerkschijf, je lokale netwerk, de microfoon of de camera, of wil hij een andere app bedienen, dan vraagt macOS het jou, met de naam Zembil erbij, omdat de opdracht daarin draait. De vraag begint met "Een opdracht die je in de terminal hebt uitgevoerd, wil toegang tot…". Net als in elke terminal geldt je antwoord voor elke opdracht die je in Zembil uitvoert.

## Starten bij inloggen

Zembil start niet vanzelf als je inlogt, tot je **Open bij inloggen** aanzet in Instellingen → **Algemeen**. Zie [Instellingen](/docs/settings/).

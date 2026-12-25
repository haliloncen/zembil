---
title: Verwijderen
description: Verwijder Zembil en, als je wilt, alles wat het bewaarde.
section: help
order: 3
---

## Zembil stoppen

Klik op het Zembil-symbool in de menubalk en kies **Stop** onderaan het paneel, of druk op <kbd>⌘</kbd><kbd>Q</kbd> terwijl dat paneel open is. Je kunt ook met de rechtermuisknop of met Control op het symbool klikken en **Stop Zembil** kiezen.

Zembil heeft geen appmenu, dus <kbd>⌘</kbd><kbd>Q</kbd> in het terminalpaneel stopt het niet.

Lopen er nog opdrachten in je tabbladen, dan vraagt Zembil het eerst, omdat stoppen ze stopt. Kies **Stop toch**, of **Annuleer** om ze af te laten maken.

## Niet meer openen bij inloggen

Heb je **Open bij inloggen** aangezet, zet het dan uit in Instellingen → **Algemeen** voordat je de app verwijdert. Is de app al weg, open dan Systeeminstellingen → Algemeen → Inlogonderdelen en extensies en verwijder Zembil daar. **Open inlogonderdelen…** in de instellingen van Zembil opent dezelfde plek.

## De app verwijderen

Sleep Zembil uit de map Apps naar de prullenmand.

Heb je het met Homebrew geïnstalleerd, voer dan in plaats daarvan dit uit:

```sh
brew uninstall --cask zembil
```

Hoe je het ook doet, je instellingen, de index van het agentsdashboard, je bewaarde Claude-accounts en je tabbladen, met de tekst die ze toonden toen je Zembil het laatst stopte, blijven op je Mac, dus Zembil pakt ze weer op als je het later opnieuw installeert. Wil je geen tabbladen en geen tekst achterlaten, zet dan **Zet tabbladen terug als Zembil opent** uit in Instellingen → **Algemeen** voordat je Zembil voor het laatst stopt.

## Alles verwijderen wat Zembil bewaarde

Homebrew kan ook de gegevens van Zembil verwijderen:

```sh
brew uninstall --cask --zap zembil
```

Dit verplaatst het volgende naar de prullenmand:

| Waar | Wat |
|---|---|
| `~/Library/Application Support/Zembil` | De index van het agentsdashboard, de namen, e-mailadressen, instellingen en geschiedenis van je bewaarde Claude-accounts (geen logins), en je tabbladen met de tekst die ze toonden toen je Zembil het laatst stopte |
| `~/Library/Preferences/<bundle id>.plist` | Je instellingen |
| `~/Library/Caches/<bundle id>` en `~/Library/HTTPStorages/<bundle id>` | Gedownloade updates en wat de updatecontroles bewaren |
| `~/Library/Logs/Zembil` | Een klein logboek van je klikken op de menubalksymbolen van Zembil (hoogstens twee bestanden van 64 KB), bewaard om te helpen bij foutmeldingen |

`<bundle id>` is de identificatie van Zembil. Deze opdracht toont hem (heb je Zembil al naar de prullenmand verplaatst, schrijf dan `~/.Trash/Zembil.app` in plaats van `/Applications/Zembil.app`):

```sh
plutil -extract CFBundleIdentifier raw /Applications/Zembil.app/Contents/Info.plist
```

Heb je Homebrew niet gebruikt, verplaats dan zelf dezelfde mappen en bestanden naar de prullenmand. Kies in Finder **Ga → Ga naar map…** en typ het pad.

`--zap` slaat **je bewaarde Claude-logins** over. Die staan in je inlogsleutelhanger, niet in een bestand. Wil je ze kwijt, verwijder ze dan met de hand: zie hieronder.

## Bewaarde Claude-logins verwijderen

Gebruik je [Claude-accounts](/docs/claude-accounts/), dan bewaart Zembil een kopie van de login van elk bewaard account in je sleutelhanger, plus een kopie van elke gevonden login die bij geen bewaard account hoorde, zodat het er nooit een kwijtraakt.

- **Zolang Zembil nog geïnstalleerd is:** klik in Instellingen → **Claude-accounts** met rechts op de kaart van het account, kies **Verwijder account** en daarna **Verwijder**. De kopie in de sleutelhanger verdwijnt mee.
- **Daarna:** open Sleutelhangertoegang (zoek het met Spotlight), zoek op `works.halil.zembil.accounts` en verwijder de onderdelen die je vindt. Daarmee verdwijnen ook de kopieën van logins die bij geen bewaard account hoorden.

> [!NOTE]
> Zembil verwijderen logt je niet uit bij Claude Code. Claude Code blijft ingelogd met het account dat het het laatst gebruikte.

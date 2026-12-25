---
title: Avinstallera
description: Ta bort Zembil och, om du vill, allt som det har sparat.
section: help
order: 3
---

<!--
Writer notes (not shown on the page).
Sources in the app repository: preview/packaging/homebrew/zembil.rb (zap); docs/v2/accounts.md (keychain items); preview/Sources/LoginItemKit.
Checked in the code (v2-pack9): Quit in the menu bar panel's foot (⌘Q while that panel is open) and "Quit Zembil" in the classic menu;
running commands ask first ("Quitting Zembil stops what’s running.", Quit Anyway); the cask's zap removes Application Support/Zembil and
the Caches, HTTPStorages and Preferences entries of the bundle id and ~/Library/Logs/Zembil, but not the keychain items; Application Support/Zembil also
holds Session, the tabs to bring back and what they showed (RestoreKit/SessionStore.swift); keychain items use
the service and label works.halil.zembil.accounts (AccountVault.standardService, SystemKeychain); removing an account deletes its item;
Remove Account is only in the menu of a card in Settings → Claude accounts (AccountCardView; the dashboard's cards until feat/acct-settings), the accounts panel's card has Rename only (PanelListCard);
menubar.log is turned over at 64 KB into menubar.1.log (MenuBarTrace.fileLimit);
Open at login and Open Login Items… in Settings → General (LoginItemKit). The bundle id is filled in at release (@BUNDLE_ID@ in the cask),
so the page tells the reader how to read it rather than naming it.
-->

## Avsluta Zembil

Klicka på Zembils symbol i menyraden och välj **Avsluta** längst ned i panelen, eller tryck på <kbd>⌘</kbd><kbd>Q</kbd> medan den panelen är öppen. Du kan också högerklicka eller Control-klicka på symbolen och välja **Avsluta Zembil**.

Zembil har ingen appmeny, så <kbd>⌘</kbd><kbd>Q</kbd> i terminalpanelen avslutar det inte.

Om kommandon fortfarande körs i dina flikar frågar Zembil först, eftersom ett avslut stoppar dem. Välj **Avsluta ändå**, eller **Avbryt** för att låta dem bli klara.

## Hindra att det öppnas vid inloggning

Om du har slagit på **Öppna vid inloggning** stänger du av det i Inställningar → **Allmänt** innan du tar bort appen. Om appen redan är borta öppnar du Systeminställningar → Allmänt → Inloggningsobjekt och tillägg och tar bort Zembil där. **Öppna Inloggningsobjekt…** i Zembils inställningar öppnar samma ställe.

## Ta bort appen

Dra Zembil från mappen Program till papperskorgen.

Om du installerade det med Homebrew kör du det här i stället:

```sh
brew uninstall --cask zembil
```

Hur du än gör finns dina inställningar, agentöversiktens index, dina sparade Claude-konton och dina flikar, med texten de visade när du senast avslutade, kvar på din Mac, så Zembil hittar dem igen om du installerar det senare. Om du inte vill lämna kvar några flikar eller någon text stänger du av **Återställ flikar när Zembil öppnas** i Inställningar → **Allmänt** innan du avslutar för sista gången.

## Ta bort allt som Zembil har sparat

Homebrew kan också ta bort Zembils data:

```sh
brew uninstall --cask --zap zembil
```

Det här flyttar följande till papperskorgen:

| Var | Vad |
|---|---|
| `~/Library/Application Support/Zembil` | Agentöversiktens index, dina sparade Claude-kontons namn, e-postadresser, inställningar och historik (inga inloggningar), och dina flikar med texten de visade när du senast avslutade |
| `~/Library/Preferences/<bundle id>.plist` | Dina inställningar |
| `~/Library/Caches/<bundle id>` och `~/Library/HTTPStorages/<bundle id>` | Hämtade uppdateringar och det som uppdateringssökningarna sparar |
| `~/Library/Logs/Zembil` | En liten logg över dina klick på Zembils symboler i menyraden (högst två filer på 64 kB), som sparas för att hjälpa till med felrapporter |

`<bundle id>` är Zembils identifierare. Det här kommandot visar den (om du redan har flyttat Zembil till papperskorgen skriver du `~/.Trash/Zembil.app` i stället för `/Applications/Zembil.app`):

```sh
plutil -extract CFBundleIdentifier raw /Applications/Zembil.app/Contents/Info.plist
```

Om du inte använde Homebrew flyttar du samma mappar och filer till papperskorgen själv. I Finder väljer du **Gå → Gå till mapp…** och skriver sökvägen.

`--zap` utelämnar **dina sparade Claude-inloggningar**. De finns i din inloggningsnyckelring, inte i en fil. Om du vill bli av med dem tar du bort dem för hand: se nedan.

## Ta bort sparade Claude-inloggningar

När du använder [Claude-konton](/sv/docs/claude-accounts/) sparar Zembil en kopia av varje sparat kontos inloggning i din nyckelring, plus en kopia av varje inloggning som det hittade och som inte hörde till något sparat konto, så att det aldrig förlorar någon.

- **Medan Zembil fortfarande är installerat:** i Inställningar → **Claude-konton** högerklickar du på kontots kort, väljer **Ta bort konto** och sedan **Ta bort**. Dess kopia i nyckelringen tas också bort.
- **Efteråt:** öppna Nyckelhanterare (hitta den med Spotlight), sök efter `works.halil.zembil.accounts` och radera objekten du hittar. Det tar också bort kopiorna av inloggningar som inte hörde till något sparat konto.

> [!NOTE]
> Att ta bort Zembil loggar inte ut dig från Claude Code. Claude Code förblir inloggat med kontot som det använde senast.

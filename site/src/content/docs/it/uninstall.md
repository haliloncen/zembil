---
title: Disinstallazione
description: Rimuovi Zembil e, se vuoi, tutto ciò che ha conservato.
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

## Esci da Zembil

Fai clic sull’icona di Zembil nella barra dei menu e scegli **Esci** in fondo al pannello, oppure premi <kbd>⌘</kbd><kbd>Q</kbd> mentre quel pannello è aperto. Puoi anche fare clic con il tasto destro o Ctrl-clic sull’icona e scegliere **Esci da Zembil**.

Zembil non ha un menu dell’app, quindi <kbd>⌘</kbd><kbd>Q</kbd> nel pannello del terminale non lo chiude.

Se nelle tue schede girano ancora dei comandi, Zembil prima chiede, perché uscire li interrompe. Scegli **Esci comunque**, oppure **Annulla** per lasciarli finire.

## Impedisci l’apertura al login

Se hai attivato **Apri al login**, disattivalo in Impostazioni → **Generali** prima di rimuovere l’app. Se l’app non c’è già più, apri Impostazioni di Sistema → Generali → Elementi login ed estensioni e rimuovi Zembil da lì. **Apri Elementi login…** nelle impostazioni di Zembil apre lo stesso punto.

## Rimuovi l’app

Trascina Zembil dalla cartella Applicazioni nel Cestino.

Se l’hai installato con Homebrew, esegui invece questo:

```sh
brew uninstall --cask zembil
```

In entrambi i casi le tue impostazioni, l’indice della dashboard degli agenti, i tuoi account Claude salvati e le tue schede, con il testo che mostravano l’ultima volta che sei uscito, restano sul Mac, così Zembil li ritrova se lo reinstalli più avanti. Per non lasciare né schede né testo, disattiva **Riapri le schede all’apertura di Zembil** in Impostazioni → **Generali** prima di uscire per l’ultima volta.

## Rimuovi tutto ciò che Zembil ha conservato

Homebrew può rimuovere anche i dati di Zembil:

```sh
brew uninstall --cask --zap zembil
```

Questo sposta nel Cestino:

| Dove | Cosa |
|---|---|
| `~/Library/Application Support/Zembil` | L’indice della dashboard degli agenti, nomi, indirizzi e-mail, impostazioni e cronologia dei tuoi account Claude salvati (nessun accesso) e le tue schede con il testo che mostravano l’ultima volta che sei uscito |
| `~/Library/Preferences/<bundle id>.plist` | Le tue impostazioni |
| `~/Library/Caches/<bundle id>` e `~/Library/HTTPStorages/<bundle id>` | Gli aggiornamenti scaricati e ciò che conservano i controlli degli aggiornamenti |
| `~/Library/Logs/Zembil` | Un piccolo log dei tuoi clic sulle icone di Zembil nella barra dei menu (al massimo due file da 64 KB), conservato per aiutare con le segnalazioni di bug |

`<bundle id>` è l’identificativo di Zembil. Questo comando lo mostra (se hai già spostato Zembil nel Cestino, scrivi `~/.Trash/Zembil.app` al posto di `/Applications/Zembil.app`):

```sh
plutil -extract CFBundleIdentifier raw /Applications/Zembil.app/Contents/Info.plist
```

Se non hai usato Homebrew, sposta tu nel Cestino le stesse cartelle e gli stessi file. Nel Finder scegli **Vai → Vai alla cartella…** e digita il percorso.

`--zap` lascia fuori **i tuoi accessi Claude salvati**. Sono nel portachiavi di login, non in un file. Se vuoi eliminarli, rimuovili a mano: vedi sotto.

## Rimuovi gli accessi Claude salvati

Quando usi gli [account Claude](/docs/claude-accounts/), Zembil conserva nel portachiavi una copia dell’accesso di ogni account salvato, più una copia di ogni accesso trovato che non apparteneva a nessun account salvato, così non ne perde mai uno.

- **Finché Zembil è ancora installato:** in Impostazioni → **Account Claude**, fai clic con il tasto destro sulla card dell’account, scegli **Rimuovi account**, poi **Rimuovi**. Insieme se ne va anche la sua copia nel portachiavi.
- **Dopo:** apri Accesso Portachiavi (lo trovi con Spotlight), cerca `works.halil.zembil.accounts` ed elimina gli elementi che trovi. Così rimuovi anche le copie degli accessi che non appartenevano a nessun account salvato.

> [!NOTE]
> Rimuovere Zembil non ti disconnette da Claude Code. Claude Code resta collegato con l’account che ha usato per ultimo.

---
title: Installare Zembil
description: Scarica Zembil da GitHub o con Homebrew e aprilo per la prima volta.
section: start
order: 1
---

<!--
Writer notes (not shown on the page).
Sources in the app repository: docs/v2/updates.md (DMG, Homebrew cask, signing and notarization); preview/packaging/homebrew/zembil.rb; preview/scripts/release.sh.
Checked in the code (v2-pack9): LSMinimumSystemVersion 26.0 and LSUIElement in preview/bundle/Info.plist; the DMG holds the app and a link to
Applications (release.sh); cask auto_updates true; first ordinary launch shows the panel and the tour's welcome (AppController+Tour);
reopening shows the panel (applicationShouldHandleReopen); one copy per user (UpdateKit/OneCopy); global key through RegisterEventHotKey
(no permission); folder and device questions come from the NS…UsageDescription texts in Info.plist.
-->

## Cosa ti serve

Un Mac con chip Apple e macOS 26 o successivo. Zembil è gratuito e open source.

## Scarica l’immagine disco

1. Scarica `Zembil-<version>.dmg` da [GitHub Releases](https://github.com/haliloncen/zembil/releases/latest).
2. Aprila e trascina Zembil sulla cartella Applicazioni nella sua finestra.
3. Espelli l’immagine disco.

Zembil è firmato con un Developer ID e notarizzato da Apple, quindi si apre come qualsiasi altra app per Mac. La prima volta che lo apri, macOS potrebbe chiederti se vuoi aprire un’app scaricata da internet: scegli **Apri**.

## Installa con Homebrew

```sh
brew install --cask haliloncen/tap/zembil
```

Homebrew scarica la stessa immagine disco da GitHub e mette Zembil in Applicazioni.

> [!NOTE]
> Zembil si aggiorna da solo, quindi `brew upgrade` lo lascia stare, a meno che tu non aggiunga `--greedy`. Vedi [Aggiornamenti](/docs/updates/).

## Apri Zembil

Apri Zembil da Applicazioni o con Spotlight. La prima volta il pannello scende dall’alto dello schermo e parte un breve tour: [Primo avvio e tour](/docs/first-launch/).

Da quel momento premi <kbd>F1</kbd> per mostrare e nascondere il pannello. Se la fila superiore della tastiera regola luminosità e volume, premi <kbd>fn</kbd><kbd>F1</kbd> oppure scegli un altro tasto: [Il tasto globale](/docs/global-key/).

Zembil gira in una sola copia alla volta. Se lo apri di nuovo mentre è in esecuzione, il pannello scende.

## Dove vive Zembil

Zembil non ha un’icona nel Dock né una finestra nel selettore delle app. Vive nella barra dei menu, dove un clic sul pipistrello apre il pannello di Zembil nella barra dei menu, e nel notch, che mostra cosa stanno facendo le tue schede. Vedi [La barra dei menu](/docs/menu-bar/) e [Il notch e le mascotte](/docs/notch/).

## Permessi

Zembil non chiede permessi speciali. Il tasto globale funziona senza l’accesso ad Accessibilità o a Monitoraggio input e continua a funzionare anche quando un campo password ha la tastiera.

Quando un comando che esegui in Zembil vuole accedere alle cartelle Scrivania, Documenti o Download, a un disco rimovibile o di rete, alla rete locale, al microfono, alla fotocamera, oppure controllare un’altra app, macOS te lo chiede nominando Zembil, perché il comando gira al suo interno. La domanda dice "Un comando che hai eseguito nel terminale vuole accedere a…". Come in ogni terminale, la tua risposta vale per tutti i comandi che esegui in Zembil.

## Avvio al login

Zembil non si avvia da solo quando fai il login finché non attivi **Apri al login** in Impostazioni → **Generali**. Vedi [Impostazioni](/docs/settings/).

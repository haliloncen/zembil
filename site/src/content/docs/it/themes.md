---
title: Temi e aspetto
description: Scegli uno dei 40 temi, un font e come si chiamano le tue schede.
section: look
order: 1
---

<!--
Writer notes (not shown on the page).
Sources in the app repository: docs/v2/settings.md (Appearance); preview/Sources/SettingsKit/Model/ThemeCatalog.swift; preview/Sources/SettingsKit (Appearance section).
Pictures: settings-appearance (how to make them: site/PICTURES.md).
Checked in the code (v2-pack9): 40 themes, 28 dark and 12 light (ThemeCatalog + ThemeCatalog+More; dark = background luminance ≤ 0.4);
the closed gallery shows 8 dark and 4 light, a chosen theme from further down takes the last place of its group; default Wombat;
Palette.readable lifts colour 8 to 4:1 and the others to 3:1 (colour 0 stays); font list = installed fixed-pitch families, made once
when the settings are first opened (lazy settingsView); Size 11–20 pt (14), Line spacing 1.1–1.8 (1.4); tab titles SessionKit/TabTitle;
Background, Opacity, Corners and Text contrast are in the Panel section (PanelSection.swift): Blurred by default, Opacity 50–100 % (80 %),
Corners 14–34 pt (26), contrast warning below 7:1 (Contrast.comfortable); Reduce Transparency makes the sheet opaque (SheetView.effectiveMode).
-->

## Scegli un tema

Apri le impostazioni (<kbd>⌘</kbd><kbd>,</kbd>, l’ingranaggio a destra della fila delle schede o **Impostazioni** nel pannello di Zembil nella barra dei menu) e vai ad **Aspetto**. Ogni tema è un piccolo terminale dal vivo; fai clic su uno e tutte le schede lo adottano subito. Wombat è quello predefinito.

![Impostazioni → Aspetto: la galleria dei temi, poi il font, la sua dimensione, l’interlinea e Titolo della scheda](/img/docs/it/settings-appearance.webp "Impostazioni → Aspetto")

La galleria mostra prima dodici temi: otto scuri sotto **Scuro** e quattro chiari sotto **Chiaro**. **Altri temi** li mostra tutti e 40, **Meno temi** torna ai dodici. Se hai scelto un tema più in basso, mantiene un posto tra i dodici, così vedi sempre la tua scelta.

| | Temi |
|---|---|
| Scuri, i primi otto | Wombat, Grafit, Nord, Gruvbox Dark, Tokyo Night, Catppuccin Mocha, Rosé Pine, Dracula |
| Scuri, sotto Altri temi | One Dark, Monokai Pro, GitHub Dark, Solarized Dark, Night Owl, Kanagawa, Everforest, Ayu Dark, Catppuccin Macchiato, Catppuccin Frappé, Rosé Pine Moon, Tokyo Night Storm, Monokai, Ayu Mirage, Material Ocean, SynthWave ’84, Cobalt2, Snazzy, Nightfox, Vesper |
| Chiari, i primi quattro | Gün, Kâğıt, Gruvbox Light, Buz |
| Chiari, sotto Altri temi | Catppuccin Latte, GitHub Light, One Light, Solarized Light, Rosé Pine Dawn, Tokyo Night Day, Ayu Light, Everforest Light |

Grafit, Gün, Kâğıt e Buz sono temi di Zembil; i loro nomi in turco significano grafite, giorno, carta e ghiaccio. Gli altri mantengono i nomi dati dai loro autori.

## Chiaro e scuro

Il tema decide più dei soli colori del terminale. Con un tema chiaro diventa chiaro tutto il pannello: la fila delle schede, i menu delle schede, la dashboard degli agenti e l’anteprima. Il colore d’accento dei controlli è il blu del tema, quindi cambia anche lui con il tema. L’eccezione è il pannello di Zembil nella barra dei menu: segue l’aspetto chiaro o scuro di macOS, come la barra dei menu. Lo stesso vale per la finestra delle impostazioni: è chiara o scura come è impostato macOS, e dal tema prende solo il colore d’accento dei controlli.

I programmi scrivono spesso note a margine in un colore tenue che alcuni temi rendono quasi invisibile. Zembil schiarisce quei colori quanto basta per renderli leggibili e lascia il resto del tema come l’ha disegnato il suo autore.

## Font

Sotto **Testo**, i font scorrono sotto una lente di vetro, ognuno scritto con le proprie lettere. Trascinali, scorri, usa i tasti freccia o fai clic su una scheda; il font che si ferma nella lente è quello che usi. L’elenco contiene i font monospaziati installati sul tuo Mac. Zembil lo legge la prima volta che apri le impostazioni, quindi un font che installi dopo compare quando esci da Zembil e lo riapri.

| Cursore | Intervallo | Predefinito |
|---|---|---|
| **Dimensione** | Da 11 a 20 pt | 14 pt |
| **Interlinea** | Da 1,1 a 1,8 volte la dimensione del font | 1,4 |

Trascina un cursore, oppure fai clic sul suo numero e digita un valore. Fai doppio clic su un cursore per tornare al valore predefinito.

## Titolo della scheda

Sotto **Titolo della scheda** scegli come si chiama una scheda quando non le hai dato tu un nome. L’esempio a destra della didascalia mostra la scelta su una scheda in cui gira `claude`.

| Scelta | La scheda mostra |
|---|---|
| **Automatico** (predefinito) | L’argomento della sessione di un agente, o cos’altro ci gira, con il suo titolo o il suo comando; la cartella quando non gira niente |
| **Cartella** | Il nome della cartella |
| **Percorso** | Il percorso della cartella, accorciato da sinistra quando c’è poco spazio |
| **Programma** | Il comando e la cartella, come `pnpm dev · web`; solo la cartella quando non gira niente |

Quando due schede avrebbero lo stesso titolo, Zembil aggiunge una parte del percorso della cartella per distinguerle. Un nome che dai tu a una scheda vince sempre: [Rinomina una scheda](/docs/tabs/#rinomina-una-scheda).

## Sfondo e opacità

Quanto della scrivania si vede attraverso il pannello non si imposta in **Aspetto** ma in Impostazioni → **Pannello**: **Sfondo** (**Vetro**, **Sfocato** o **Opaco**) e **Opacità**, con sotto **Contrasto del testo**. Vedi [Sfondo e opacità](/docs/panel/#sfondo-e-opacità).

Un tema chiaro sopra una scrivania scura, o viceversa, può rendere il testo difficile da leggere quando il pannello lascia passare molto. In quel caso **Contrasto del testo** ti avvisa.

> [!TIP]
> Se attivi Riduci trasparenza in Impostazioni di Sistema → Accessibilità → Schermo, il pannello è opaco qualunque cosa tu scelga lì.

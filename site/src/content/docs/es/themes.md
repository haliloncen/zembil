---
title: Temas y aspecto
description: Elige uno de los 40 temas, un tipo de letra y cómo se llaman tus pestañas.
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

## Elegir un tema

Abre los ajustes (<kbd>⌘</kbd><kbd>,</kbd>, el engranaje a la derecha de la fila de pestañas o **Ajustes** en el panel de Zembil de la barra de menús) y ve a **Aspecto**. Cada tema es una pequeña terminal en directo; haz clic en uno y todas las pestañas lo adoptan al momento. Wombat es el tema por omisión.

![Ajustes → Aspecto: la galería de temas y, debajo, el tipo de letra, su tamaño, el interlineado y Título de la pestaña](/img/docs/es/settings-appearance.webp "Ajustes → Aspecto")

La galería muestra primero doce temas: ocho oscuros en **Oscuro** y cuatro claros en **Claro**. **Más temas** muestra los 40, **Menos temas** vuelve a los doce. Si elegiste un tema de más abajo, conserva un hueco entre los doce para que siempre veas tu elección.

| | Temas |
|---|---|
| Oscuros, los ocho primeros | Wombat, Grafit, Nord, Gruvbox Dark, Tokyo Night, Catppuccin Mocha, Rosé Pine, Dracula |
| Oscuros, en Más temas | One Dark, Monokai Pro, GitHub Dark, Solarized Dark, Night Owl, Kanagawa, Everforest, Ayu Dark, Catppuccin Macchiato, Catppuccin Frappé, Rosé Pine Moon, Tokyo Night Storm, Monokai, Ayu Mirage, Material Ocean, SynthWave ’84, Cobalt2, Snazzy, Nightfox, Vesper |
| Claros, los cuatro primeros | Gün, Kâğıt, Gruvbox Light, Buz |
| Claros, en Más temas | Catppuccin Latte, GitHub Light, One Light, Solarized Light, Rosé Pine Dawn, Tokyo Night Day, Ayu Light, Everforest Light |

Grafit, Gün, Kâğıt y Buz son propios de Zembil; sus nombres significan grafito, día, papel y hielo en turco. Los demás conservan el nombre que les dieron sus autores.

## Claro y oscuro

El tema decide algo más que los colores de la terminal. Con un tema claro, todo el panel se vuelve claro: la fila de pestañas, los menús de las pestañas, el panel de agentes y la tarjeta de vista previa. El color de realce de los controles es el azul del propio tema, así que también cambia con él. El panel de Zembil de la barra de menús es la excepción: sigue el aspecto claro u oscuro de macOS, como la barra de menús. También la ventana de ajustes: es clara u oscura según macOS, y del tema solo toma el color de acento de sus controles.

Los programas suelen escribir notas al margen en un color tenue que algunos temas hacen casi invisible. Zembil aclara esos colores lo justo para que puedas leerlos y deja el resto del tema tal como lo dibujó su autor.

## Tipo de letra

En **Texto**, los tipos de letra pasan bajo una lente de cristal, cada uno escrito con sus propias letras. Arrástralos, desplázate, usa las flechas o haz clic en una tarjeta; el tipo de letra que se detiene en la lente es el que usas. La lista contiene los tipos de letra monoespaciados instalados en tu Mac. Zembil la lee la primera vez que abres los ajustes, así que un tipo de letra que instales después aparecerá cuando salgas de Zembil y lo vuelvas a abrir.

| Regulador | Intervalo | Por omisión |
|---|---|---|
| **Tamaño** | De 11 a 20 pt | 14 pt |
| **Interlineado** | De 1,1 a 1,8 veces el tamaño de letra | 1,4 |

Arrastra un regulador, o haz clic en su número y escribe un valor. Haz doble clic en un regulador para volver a su valor por omisión.

## Título de la pestaña

En **Título de la pestaña** eliges cómo se llama una pestaña cuando no le has puesto nombre tú. El ejemplo a la derecha del título muestra la elección en una pestaña donde se ejecuta `claude`.

| Opción | La pestaña muestra |
|---|---|
| **Automático** (por omisión) | De qué trata la sesión de un agente, o qué otra cosa se ejecuta en ella, por su propio título o su comando; la carpeta cuando no se ejecuta nada |
| **Carpeta** | El nombre de la carpeta |
| **Ruta** | La ruta de la carpeta, recortada por la izquierda cuando hay poco espacio |
| **Programa** | El comando y la carpeta, como `pnpm dev · web`; solo la carpeta cuando no se ejecuta nada |

Cuando dos pestañas tendrían el mismo título, Zembil añade parte de la ruta de la carpeta para distinguirlas. Un nombre que le pongas tú a una pestaña siempre tiene prioridad: [Renombrar una pestaña](/es/docs/tabs/#renombrar-una-pestaña).

## Fondo y opacidad

Cuánto se ve tu escritorio a través del panel no se ajusta en **Aspecto**, sino en Ajustes → **Panel**: **Fondo** (**Cristal**, **Desenfocado** u **Opaco**) y **Opacidad**, con **Contraste del texto** debajo. Consulta [Fondo y opacidad](/es/docs/panel/#fondo-y-opacidad).

Un tema claro sobre un escritorio oscuro, o al revés, puede hacer que el texto cueste de leer cuando el panel deja pasar mucho. **Contraste del texto** te avisa en ese caso.

> [!TIP]
> Si activas Reducir transparencia en Ajustes del Sistema → Accesibilidad → Pantalla, el panel es opaco elijas lo que elijas ahí.

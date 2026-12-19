---
title: Instalar Zembil
description: Descarga Zembil desde GitHub o con Homebrew y ábrelo por primera vez.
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

## Qué necesitas

Un Mac con chip de Apple y macOS 26 o posterior. Zembil es gratuito y de código abierto.

## Descargar la imagen de disco

1. Descarga `Zembil-<version>.dmg` desde [GitHub Releases](https://github.com/haliloncen/zembil/releases/latest).
2. Ábrela y arrastra Zembil a la carpeta Aplicaciones que aparece en su ventana.
3. Expulsa la imagen de disco.

Zembil está firmado con un Developer ID y notarizado por Apple, así que se abre como cualquier otra app de Mac. La primera vez que lo abras, puede que macOS te pregunte si quieres abrir una app descargada de internet: elige **Abrir**.

## Instalar con Homebrew

```sh
brew install --cask haliloncen/tap/zembil
```

Homebrew descarga la misma imagen de disco desde GitHub y coloca Zembil en Aplicaciones.

> [!NOTE]
> Zembil se actualiza solo, así que `brew upgrade` no lo toca a menos que añadas `--greedy`. Consulta [Actualizaciones](/es/docs/updates/).

## Abrir Zembil

Abre Zembil desde Aplicaciones o con Spotlight. La primera vez, el panel baja desde la parte superior de la pantalla y empieza un breve recorrido: [El primer inicio y el recorrido](/es/docs/first-launch/).

A partir de entonces, pulsa <kbd>F1</kbd> para mostrar y ocultar el panel. Si la fila superior de tu teclado controla el brillo y el volumen, pulsa <kbd>fn</kbd><kbd>F1</kbd> o elige otra tecla: [La tecla global](/es/docs/global-key/).

Solo puede haber una copia de Zembil en ejecución. Si lo vuelves a abrir mientras está en marcha, el panel baja.

## Dónde vive Zembil

Zembil no tiene icono en el Dock ni ventana en el selector de apps. Vive en la barra de menús, donde un clic en el murciélago abre el panel de Zembil, y en la muesca, que muestra qué están haciendo tus pestañas. Consulta [La barra de menús](/es/docs/menu-bar/) y [La muesca y las mascotas](/es/docs/notch/).

## Permisos

Zembil no pide ningún permiso especial. La tecla global funciona sin acceso a Accesibilidad ni a Monitorización de entrada, y sigue funcionando mientras un campo de contraseña tiene el teclado.

Cuando un comando que ejecutas en Zembil quiere acceder a tus carpetas Escritorio, Documentos o Descargas, a un disco extraíble o de red, a tu red local, al micrófono o a la cámara, o controlar otra app, macOS te lo pregunta en nombre de Zembil, porque el comando se ejecuta dentro de él. La pregunta dice «Un comando que has ejecutado en el terminal quiere acceder…». Como en cualquier terminal, tu respuesta vale para todos los comandos que ejecutes en Zembil.

## Abrir al iniciar sesión

Zembil no se abre solo al iniciar sesión hasta que activas **Abrir al iniciar sesión** en Ajustes → **General**. Consulta [Ajustes](/es/docs/settings/).

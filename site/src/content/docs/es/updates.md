---
title: Actualizaciones
description: Cómo busca e instala Zembil las actualizaciones, y cómo buscarlas a mano.
section: app
order: 3
---

<!--
Writer notes (not shown on the page).
Sources in the app repository: docs/v2/updates.md; docs/v2/about.md; preview/Sources/UpdateKit; preview/Sources/AboutKit.
Pictures: menu-update, about-updates (how to make them: site/PICTURES.md).
Checked in the code (v2-pack9): Sparkle 2 with SUEnableAutomaticChecks, a one-day interval and SUAutomaticallyUpdate on (bundle.sh writes them),
so no first-run question; feed https://zembil.halil.works/appcast.xml, archives on GitHub Releases, EdDSA-signed; a scheduled find or a
finished download is a notice on the island (UpdateCoordinator.noticeSeconds = 60), never a window; "Check for Updates…" uses Sparkle's
own window; the menu bar panel row, the classic menu item "Restart to Install Zembil 1.0.1", About's "Restart Now"; restart and quit ask
first when commands run (AppController+Updates.confirmStoppingCommands); "Download and install automatically" is Sparkle's own setting,
so the settings file and its transfer do not carry it; agent and test runs get no updater at all.
-->

## Actualizaciones automáticas

Zembil busca una versión nueva una vez al día. Cuando la hay, la descarga en segundo plano y la instala la próxima vez que salgas de Zembil. No tienes que hacer nada, y Zembil no te pregunta si puede buscar.

Todas las actualizaciones están firmadas. Zembil comprueba la firma antes de descomprimir nada y rechaza una actualización que no coincide. La lista de versiones viene de `zembil.halil.works`, y la actualización en sí, de las versiones del proyecto en GitHub.

## Cuando una actualización está lista

Cuando se ha descargado una actualización, la muesca lo dice durante un minuto: **Zembil 1.0.1 está listo** y «Se instala al salir.», con dos botones: Con los sonidos activados, el aviso suena con un sonido propio, Submarine (ver [Sonidos](/docs/sounds/)).

- **Reiniciar ahora** sale de Zembil, instala la actualización y vuelve a abrir Zembil.
- **Notas de versión** abre la página de la versión en GitHub, para que veas qué ha cambiado.

Haz clic en el propio aviso para abrir Acerca de Zembil. Si en ese momento el panel está bajado, el aviso espera hasta que lo ocultes. Se abre en la sección **Acerca de** de la ventana de ajustes.

No tienes por qué reiniciar ahora. Hasta que salgas, la actualización espera en tres sitios:

- En el panel de Zembil de la barra de menús, como una fila con **Reiniciar ahora**.
- En el menú clásico, que se abre al hacer clic derecho o Control-clic en el icono de la barra de menús, como **Reiniciar para instalar Zembil 1.0.1**.
- En Acerca de Zembil, con **Reiniciar ahora** y «Zembil 1.0.1 se instalará al salir».

![El panel de Zembil de la barra de menús con la fila Zembil 1.0.1 está listo y su botón Reiniciar ahora](/img/docs/es/menu-update.webp "Una actualización espera en el panel de la barra de menús.")

Si todavía se ejecutan comandos en tus pestañas cuando eliges **Reiniciar ahora**, Zembil pregunta primero: «Hay 2 comandos en ejecución. Reiniciar para instalar la actualización los detendrá». Elige **Reiniciar de todos modos**, o **Cancelar** para dejar que terminen.

La primera vez que se abre la versión nueva, la muesca dice **Zembil actualizado**, con el nuevo número de versión.

## Buscar a mano

Elige **Buscar actualizaciones…**. Está en tres sitios:

- al pie del panel de Zembil de la barra de menús;
- en el menú clásico del icono de la barra de menús;
- en Acerca de Zembil, bajo el número de versión.

Una búsqueda manual usa la ventana de actualización estándar que comparten muchas apps de Mac: te dice que Zembil está al día, o muestra la versión nueva con sus notas y te ofrece instalarla. Mientras ya hay una actualización esperando a que salgas, el panel de la barra de menús no muestra esta opción: la fila con **Reiniciar ahora** ocupa su lugar.

Acerca de Zembil también te dice cuándo buscó Zembil por última vez («Comprobado hace 3 min») o que está buscando ahora. Abre Acerca de desde el pie del panel de la barra de menús, desde **Acerca de Zembil** en el menú clásico o desde **Acerca de** en la barra lateral de la ventana de ajustes.

![Acerca de Zembil: la versión, Buscar actualizaciones… con la hora de la última búsqueda y el interruptor Descargar e instalar automáticamente](/img/docs/es/about-updates.webp "Acerca de Zembil")

## Instalar las actualizaciones tú

Desactiva **Descargar e instalar automáticamente** en Acerca de Zembil si prefieres elegir cuándo instalar. Zembil sigue buscando una vez al día, pero no descarga nada por su cuenta. Cuando encuentra una versión, la muesca dice **Zembil 1.0.1 está disponible** y «Instálala cuando quieras.»:

- **Ver actualización** abre la ventana de actualización con las notas de versión y el botón de instalar.
- **Más tarde** retira el aviso. El panel de Zembil de la barra de menús conserva una fila **Zembil 1.0.1 está disponible** con **Ver actualización**, y el menú clásico, una opción con el mismo nombre, para cuando estés listo.

Este interruptor pertenece al sistema de actualizaciones, no a los ajustes de Zembil, así que el archivo que guarda **Exportar** al pie de la barra lateral de los ajustes no lo incluye.

## Homebrew

Si instalaste Zembil con Homebrew, se sigue actualizando solo como se describe aquí. Por eso `brew upgrade` no lo toca; `brew upgrade --greedy` también lo actualiza a través de Homebrew. Las dos vías instalan la misma app firmada.

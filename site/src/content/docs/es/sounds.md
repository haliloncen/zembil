---
title: Sonidos
description: Sonidos breves cuando un agente te necesita o termina un comando largo, y cómo cambiarlos o silenciarlos.
section: look
order: 3
---

<!--
Writer notes (not shown on the page).
Sources in the app repository: docs/v2/sounds.md; preview/Sources/SoundKit (SoundEvent, SoundRouter, SoundCatalog);
preview/Sources/SettingsKit/Sections/SoundsPage.swift; SettingsKitStrings (Sounds); ZembilMenuKit (speaker).
Pictures: settings-sounds (how to make them: site/PICTURES.md).
-->

Zembil puede reproducir un sonido breve cuando pasa algo en una pestaña que no estás mirando: un agente te pregunta algo, termina una compilación larga, fallan los tests. Cada sonido corresponde a una noticia que también muestra la [muesca](/es/docs/notch/), así que puedes apartar la vista de la pantalla y aun así saber cuándo volver.

## Cuándo suena Zembil

| Evento | Cuándo | Sonido |
|---|---|---|
| **Esperándote** | Un agente pide aprobación o una respuesta | Glass |
| **Agente terminado** | Un agente termina su turno | Hero |
| **Comando largo terminado** | Un comando que duró al menos el **Tiempo mínimo** de la muesca (10 segundos por omisión) termina bien | Bottle |
| **Error** | Un comando así de largo, o un agente, termina con error | Basso |
| **Campana del terminal** | Un programa toca la campana o envía un aviso | Tink |
| **Cuenta cambiada** | Las [cuentas de Claude](/es/docs/claude-accounts/) se cambiaron solas | Purr, desactivado por omisión |

Todos son sonidos breves del propio macOS. **Cuenta cambiada** solo aparece mientras las cuentas de Claude están activadas, y solo suena con un cambio que Zembil hizo por su cuenta (al llegar a un límite o al volver a una cuenta más alta en tu orden), nunca con uno que hiciste tú. Cuando hay una actualización lista, su aviso en la muesca suena con un sonido propio, Submarine, mientras **Reproducir sonidos** está activado. No tiene fila en la lista, y silenciar también lo calla.

## Un momento, un sonido

Zembil mantiene los sonidos tranquilos:

- **Solo donde no miras.** Si tienes la pestaña delante, se queda en silencio. Mirar significa: el panel está bajado y tiene el teclado, la pestaña es la que está en pantalla y estás en su última línea, sin haber desplazado hacia atrás.
- **Un sonido por ráfaga.** Las noticias que llegan en menos de medio segundo suenan una sola vez, con la más importante: **Esperándote**, luego **Error**, **Agente terminado**, **Comando largo terminado**, **Cuenta cambiada** y **Campana del terminal**. Seis compilaciones que terminan a la vez hacen un solo sonido.
- **Sin repeticiones.** La misma noticia de la misma pestaña en 5 segundos suena una vez. Entre sonidos pasan al menos 1,2 segundos, y el mismo evento suena como mucho una vez cada 4 segundos. Si un segundo agente pregunta poco después del primero, lo oyes igualmente, 4 segundos después del primero.
- **Una campana que acompaña a una noticia no se oye dos veces.** Muchos programas tocan la campana cuando terminan o preguntan algo. Una campana en los 2 segundos siguientes a otra noticia de la misma pestaña se toma como parte de ella. Por eso una campana sola suena unos 2 segundos tarde.
- **Un comienzo silencioso.** No suena nada en los primeros 8 segundos después de abrir Zembil, ni en los primeros 3 segundos de una pestaña o división nueva, así que el primer prompt de un shell no es una noticia.

## Cambiar los sonidos

Abre los ajustes y elige **Sonidos** en la barra lateral (<kbd>⌘</kbd><kbd>5</kbd>). La cápsula **Sonidos**, abajo a la derecha del dibujo de la muesca en **Muesca** (dice **Activado** o **Desactivado**), también lleva ahí. La sección tiene:

- **Reproducir sonidos**: el interruptor principal.
- **Volumen**: lo alto que suena, como parte del volumen de tu Mac. Por omisión es del 60 %. Zembil nunca cambia el volumen de tu Mac. Al soltar el regulador, oyes el nuevo nivel una vez.
- **Eventos**: una fila por evento, con un botón para escucharlo, el sonido elegido y un interruptor.
- **También cuando miro**: reproduce sonidos también para la pestaña que tienes delante. Desactivado por omisión.
- **Sonidos por omisión**, arriba a la derecha: devuelve el sonido y el interruptor de cada evento, el volumen y **También cuando miro** a como venían. El interruptor principal se queda como está.

Haz clic en un sonido para elegir otro de la lista: **Sin sonido**, los sonidos de macOS y **Tus sonidos**. Al elegir un sonido, suena una vez y el evento se activa; al elegir **Sin sonido**, el interruptor se queda como está.

![La sección Sonidos de la ventana de ajustes: Reproducir sonidos, Volumen y cada evento con su sonido y su interruptor](/img/docs/es/settings-sounds.webp "Ajustes → Sonidos")

## Tus propios sonidos

Pon archivos de sonido en la carpeta `Sounds` de tu Biblioteca (`~/Library/Sounds`), o en `/Library/Sounds` para todos los usuarios del Mac. Aparecen en las listas, en **Tus sonidos**. Zembil lee archivos AIFF, WAV, CAF, MP3, M4A, SND y AU; los lista por su nombre y los reproduce con macOS, sin copiarlos.

Zembil lee la lista la primera vez que abres los ajustes. Un sonido que añadas mientras Zembil está abierto aparece cuando sales de Zembil y lo vuelves a abrir.

Si más adelante desaparece un sonido que elegiste, el evento reproduce su sonido por omisión, y la lista muestra el nombre que falta con «No está en este Mac».

## Silenciar

Haz clic en el altavoz, arriba a la derecha del [panel de la barra de menús](/es/docs/menu-bar/), para silenciar todos los sonidos a la vez; vuelve a hacer clic para recuperarlos. El menú clásico (clic derecho en el icono de Zembil) tiene la misma opción: **Silenciar sonidos**, o **Activar sonidos** cuando están silenciados. Ambos desactivan y activan **Reproducir sonidos**, y al silenciar también se detiene un sonido que esté sonando. El panel sigue abierto, así que ves cambiar el altavoz.

> [!NOTE]
> Los modos de concentración y No molestar de macOS no silencian los sonidos de Zembil. macOS no deja que una app como Zembil sepa si hay un modo de concentración activo sin pedir un permiso extra. Usa en su lugar el altavoz del panel de la barra de menús.

Zembil reproduce sus sonidos por la salida elegida en Ajustes del Sistema → Sonido → **Salida**. La opción **Reproducir efectos de sonido a través de** de ese mismo lugar no se aplica a ellos.

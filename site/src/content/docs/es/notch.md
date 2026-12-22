---
title: La muesca y las mascotas
description: Qué te cuenta la isla de la muesca y quiénes son las mascotas que viven ahí.
section: look
order: 2
---

<!--
Writer notes (not shown on the page).
Sources in the app repository: docs/v2/mascot.md; docs/v2/capsule.md; docs/v2/busy.md; docs/v2/bat.md; docs/v2/flame.md; docs/v2/zembil.md; docs/v2/play.md; docs/v2/stroll.md; preview/Sources/NotchKit; preview/Sources/SettingsKit (Notch section).
Pictures: mascot-cast, island-tools, capsules, mascot-menu, settings-notch (how to make them: site/PICTURES.md).
Checked against the code: NotchSection.swift (rows and order), SettingsModel (defaults: status on, hover on, capsule on,
minimum 10 s in 0-60, stays open 5 s in 0-15 with 0 = Off, place Below, motion Normal), Settings.swift (mascot defaults to
the bat), MascotKind.offered/title, MascotPerch.canHangBelow (bat only), NotchIsland (isPanelOpen draws nothing,
showsStatus off keeps only the mascot, minimumSeconds, cardSeconds, answersEnabled = false so no Yes/No), NotchKitStrings
(Open Tab, Take a Stroll, Play), AppController.setUpIsland (.open(nil) toggles the panel), stroll.md (Playful 4-10 min,
Normal 20-40 min, Calm never on its own; none with Reduce Motion or Low Power Mode), play.md (menu rows only when they
would work, none with Reduce Motion, closes after 8 s), capsule.md (810 pt rule, compact form, full screen).
-->

## La isla

Zembil convierte la muesca de tu Mac en una pequeña pantalla de estado, la **isla**. Mientras el panel está oculto, muestra qué están haciendo tus pestañas:

- **En ejecución**: un anillo gira junto a la muesca. Cuando el programa informa de su progreso, el anillo se va llenando y la isla muestra el porcentaje.
- **Espera**: un signo de interrogación naranja. Un agente como Claude Code necesita tu aprobación o espera tu respuesta.
- **Terminado**: una marca verde cuando un comando o un agente termina.
- **Error**: una cruz roja cuando termina con un error.

Cuando un comando termina, falla o pregunta algo, se abre una pequeña tarjeta bajo la muesca durante unos segundos y cuenta qué ha pasado. Luego se encoge hasta quedar en la marca, hasta que veas el resultado.

![La isla en sus distintas formas: una pequeña marca de trabajo, una tarjeta que pide aprobación, una tarjeta de tests superados, la lista de tres pestañas en ejecución y los mismos estados en la cápsula de la barra de menús](/img/docs/es/island-tools.webp "La isla, sus tarjetas y su lista")

Mientras el panel está bajado, la isla no muestra nada: las pestañas del panel muestran las mismas noticias.

## Clic y puntero encima

- **Haz clic en la isla** y el panel baja; vuelve a hacer clic con el panel bajado y el panel sube, igual que con la tecla global. Cuando la isla muestra una noticia, el clic abre el panel en esa pestaña.
- **Haz clic en una tarjeta** o en su botón **Abrir pestaña** para ir directamente a esa pestaña y división.
- **Deja el puntero sobre la isla** para ver la lista de todo lo que se está ejecutando, con cuánto tiempo lleva cada cosa o cuánto le falta. Haz clic en una línea para ir a su pestaña.

Cuando las [cuentas de Claude](/es/docs/claude-accounts/) están activadas, una línea al pie de la lista muestra la cuenta activa y su uso. Haz clic en ella para abrir el menú de cuentas.

> [!NOTE]
> La isla nunca responde por ti a la pregunta de un agente. La tarjeta de un agente que espera solo te lleva a su pestaña, donde respondes tú.

## Sin muesca

En una pantalla sin muesca, Zembil coloca en su lugar una pequeña **cápsula** de cristal en el centro de la barra de menús. Muestra la mascota, lo que se ejecuta (por ejemplo «Claude Code» o el comando), el tema del agente o la carpeta si hay espacio, y cuánto tiempo lleva en marcha o su porcentaje. Las tarjetas y la lista salen de ella igual que de la muesca.

![Una cápsula en la barra de menús: el murciélago, pnpm test ejecutándose en la carpeta web desde hace 42 minutos y el anillo que gira](/img/docs/capsules.webp "La cápsula en una pantalla sin muesca")

La cápsula se queda cerca del centro para no tapar los menús de la app que tienes delante. En una pantalla más estrecha mantiene su forma compacta: la mascota y la marca. Cuando no hay nada que contar se cierra; en un Mac sin ninguna muesca queda una cápsula pequeña como casa de la mascota. Si prefieres no tenerla, desactiva **Mostrar en la barra de menús sin muesca** en Ajustes → **Muesca**.

Mientras una app a pantalla completa oculta la barra de menús, ahí no se muestra el trabajo en curso; las preguntas y los resultados siguen llegando como una tarjeta propia.

Con varias pantallas, la mascota vive en la que tiene muesca. Las cápsulas de las demás reciben una copia más discreta de ella mientras tienen algo que contar.

## Las mascotas

Junto a la muesca vive una pequeña criatura, también cuando no pasa nada. Elige una en Ajustes → **Muesca** → **Mascota**:

- **Murciélago**: la mascota del icono de la app, y la que viene por omisión. Cuelga del borde de la muesca, envuelto en sus alas.
- **Tekir**: un gato atigrado gris tumbado en la muesca, con las patas y la cola por fuera del borde.
- **Alev**: una pequeña llama viva que arde más alto cuanto más hay que hacer.
- **Zembil**: la cesta de mimbre que da nombre a la app, descolgada con una cuerda, con los ojos asomando por el borde.
- **Ninguna**: sin mascota. La isla sigue mostrando sus marcas y tarjetas.

![Murciélago (debajo y al lado de la muesca), Tekir, Alev y Zembil en cada estado de ánimo: en reposo, adormilado, dormido, trabajando, esperando, terminado y con error](/img/docs/mascot-cast.webp "Murciélago, Tekir, Alev y Zembil")

Cada una muestra las noticias de la isla a su manera, pero las señales son comunes, así que puedes leer el estado de ánimo sea quien sea:

| Estado | Señal | Murciélago | Tekir | Alev | Zembil |
|---|---|---|---|---|---|
| En reposo | tranquila, pequeña | envuelto, ojos entornados | patas por fuera del borde | una llama baja | recogida arriba |
| Trabajando | algo con lo que trabajar | anillos de eco | un ovillo de lana | tres lenguas altas | pan y puerro en la cesta |
| Esperando | **una** extremidad arriba, te mira | un ala abierta | una pata arriba | una lengua arriba | bajada con una tarjeta |
| Terminado | **las dos** arriba, riendo | las dos alas | las dos patas | las dos lenguas | riendo, una estrella |
| Error | deformada | colgado de una pata | aplastado, orejas gachas | apagada, humo | volcada |
| Dormida | ojos cerrados | envuelto en su capa | cabeza gacha | una brasa | párpados cerrados |

Tras unos minutos sin que pase nada, la mascota se adormece y luego se duerme. Sus ojos siguen al puntero cuando se acerca, y un puntero que se queda cerca un momento la despierta. Un clic la hace dar un saltito y luego abre el panel, como un clic en la isla.

La mascota se queda quieta mientras tus pantallas están en reposo, la pantalla está bloqueada o una app a pantalla completa oculta la barra de menús.

### Debajo o al lado de la muesca

El murciélago puede colgar **Debajo** de la muesca o sentarse **Al lado**, en el espacio a la izquierda de la cámara. Las demás se sientan siempre al lado. Un murciélago colgado sube cuando el puntero se acerca o el panel se abre, y vuelve a bajar cuando el camino está libre. Cuando debajo de él están los botones de cerrar, minimizar y zoom de una ventana, cuelga un poco hacia un lado, o se queda arriba si no hay espacio.

## Jugar con una mascota

Haz clic derecho (o Control-clic) en la mascota para abrir su pequeño menú. Para el murciélago colgado, haz clic derecho en la muesca de la que cuelga.

- **Dar un paseo**: da un pequeño paseo por la barra de menús y vuelve.
- **Jugar**: empieza al momento un juego con tu puntero.

![El menú de la mascota con Dar un paseo y Jugar](/img/docs/es/mascot-menu.webp "Haz clic derecho en una mascota.")

Una opción solo aparece cuando puede funcionar en ese momento. Por ejemplo, el murciélago no pasea ni juega con el panel bajado, porque cuelga justo donde baja el panel. Con Reducir movimiento activado, el menú no se abre. Se cierra solo al cabo de unos segundos si no eliges nada.

La mascota también hace estas cosas por su cuenta:

- **Pasea**: con movimiento **Juguetona**, cada 4 a 10 minutos; con **Normal**, de vez en cuando (cada 20 a 40 minutos); con **Tranquila**, nunca por sí sola. Nunca en Modo de bajo consumo ni con Reducir movimiento, ni mientras haces una presentación.
- **Juega**: si mantienes el puntero cerca de la mascota, primero mira, luego se molesta, se esconde y al final juega con el puntero. Cuando se cansa, deja el puntero en paz durante un minuto o dos.

Nada de esto toca tu puntero real: Zembil nunca lo mueve, lo oculta ni lo ralentiza. Un paseo termina al momento cuando la isla tiene una noticia, se abre un menú o baja el panel, y uno que empezó por su cuenta también termina cuando tu puntero se dirige a la barra de menús.

## Ajustes de la muesca

Ajustes → **Muesca**:

![La sección Muesca de los ajustes](/img/docs/es/settings-notch.webp "Ajustes → Muesca")

- **La previsualización** de arriba muestra la muesca tal como se ve con tus elecciones. Elige **Inactivo**, **En ejecución**, **Espera**, **Terminado** o **Error** debajo para ver cada estado.
- **Mascota**: Murciélago, Tekir, Alev, Zembil o Ninguna.
- **Lugar**: **Debajo** o **Al lado** (solo el murciélago).
- **Movimiento**: **Tranquila**, **Normal** (por omisión) o **Juguetona**. Con qué frecuencia se mueve y pasea la mascota. No aparece con **Ninguna**.
- **Mostrar el estado con el panel oculto** (activado): las marcas, tarjetas y la lista de la isla. Desactívalo y la isla solo conserva la mascota.
- **Mostrar detalles al pasar el puntero** (activado): dejar el puntero sobre la isla abre sus tarjetas y la lista.
- **Mostrar en la barra de menús sin muesca** (activado): la cápsula en pantallas sin muesca.
- **Tiempo mínimo** (10 s, de 0 a 60): el trabajo más corto que esto nunca aparece en la isla. Las preguntas, siempre. Con 0 todo aparece al momento.
- **Duración** (5 s, de 0 a 15): cuánto tiempo se queda abierta una tarjeta por sí sola. Con **Desactivado**, las tarjetas nunca se abren solas; pasa el puntero o haz clic para verlas.

El botón **Sonidos**, abajo a la derecha de la previsualización, abre los sonidos que puede reproducir la isla: [Sonidos](/es/docs/sounds/).

---
title: Solución de problemas y preguntas frecuentes
description: Respuestas para cuando algo no funciona como esperas.
section: help
order: 2
---

<!--
Writer notes (not shown on the page).
Sources in the app repository: docs/v2/hotkey.md; docs/v2/updates.md; docs/v2/agents.md; docs/v2/accounts.md; docs/v2/settings.md (login item); site: src/i18n/messages/en.json (faq).
-->

## F1 no hace nada

- **La fila superior de tu teclado controla el brillo y el sonido.** En muchos Mac es así. Pulsa <kbd>fn</kbd><kbd>F1</kbd>, o activa **Usar las teclas F1, F2, etc. como teclas de función estándar** en Ajustes del Sistema → Teclado → Funciones rápidas de teclado… → Teclas de función. Cuando tu Mac necesita <kbd>fn</kbd>, Ajustes → **Atajos** lo indica bajo la tecla: «En este Mac, púlsala con fn».
- **Zembil usa F2.** Si otra app ya tenía F1 cuando abriste Zembil por primera vez, Zembil tomó F2 en su lugar y lo dijo: «Zembil usa F2». Pulsa <kbd>F2</kbd> o elige otra tecla en Ajustes → **Atajos**.
- **Otra app también usa F1.** Zembil dice entonces «Otra app está usando F1» en la muesca, en su panel de la barra de menús y en Ajustes → **Atajos**. F1 puede abrir las dos apps a la vez. Haz clic en **Usar F2** (se ofrece salvo que F2 también esté ocupada) o en **Cambiar atajo…** para pulsar una tecla a tu gusto.
- **El sistema rechazó la tecla.** Zembil dice «No se ha podido registrar F1» con un número de error. Elige otra tecla en Ajustes → **Atajos**.
- **Zembil no está abierto.** Busca su icono en la barra de menús. Si no está, abre Zembil desde tu carpeta Aplicaciones.

Algunas apps capturan teclas de formas que ninguna otra app puede ver. Si F1 sigue sin hacer nada, elige otra tecla. Más en [La tecla global](/es/docs/global-key/).

## El panel baja en la pantalla equivocada

El panel baja en la pantalla donde está el puntero. Ocúltalo, lleva el puntero a la pantalla que quieras y vuelve a pulsar <kbd>F1</kbd>.

## El panel no desaparece cuando hago clic en otro sitio

Es a propósito: el panel se queda bajado hasta que lo ocultas, para que puedas vigilar un comando mientras trabajas en otra app. Vuelve a pulsar <kbd>F1</kbd> o haz clic en **Ocultar Zembil** en el panel de la barra de menús. Si prefieres que se aparte solo, consulta [Mostrar y ocultar](/es/docs/panel/#mostrar-y-ocultar).

El panel también desaparece cuando cierras su última pestaña. La próxima vez que baje, te espera una pestaña nueva.

## El texto cuesta de leer sobre mi escritorio

Abre Ajustes → **Panel**. Sube la **Opacidad** o pon **Fondo** en **Opaco**. **Contraste del texto**, debajo, muestra lo legible que es el texto; por debajo de 7:1 aparece un símbolo de aviso. Consulta [El panel](/es/docs/panel/).

## La muesca no muestra nada

- **El panel está bajado.** La isla muestra lo que hacen tus pestañas mientras el panel está oculto. Con el panel bajado, lo muestran las pestañas.
- **El estado está desactivado.** Activa **Mostrar el estado con el panel oculto** en Ajustes → **Muesca**.
- **El comando fue corto.** Los comandos más cortos que el **Tiempo mínimo** (10 segundos al principio) nunca llegan a la muesca. Bájalo en Ajustes → **Muesca**, hasta 0.
- **Las tarjetas están desactivadas.** Con **Duración** en **Desactivado**, ninguna tarjeta se abre sola: el resultado aparece un momento en pocas palabras junto a la muesca. Apunta a la isla para ver más.
- **Tu pantalla no tiene muesca.** Zembil muestra en su lugar una pequeña cápsula en la barra de menús, mientras **Mostrar en la barra de menús sin muesca** esté activado.

Más en [La muesca y las mascotas](/es/docs/notch/).

## No se reconoce un agente

Zembil conoce los agentes que aparecen en [Claude Code y otros agentes](/es/docs/ai-agents/). Los reconoce por el comando que escribiste, el programa que se ejecuta en la pestaña y el título de ventana que pone el agente. Algunas cosas ocultan un agente:

- **Lo inicia un script tuyo.** Zembil ve el script, no el agente. Aun así puede deducirlo por el título de ventana que pone el agente, y a Claude Code por sus propios informes.
- **Se ejecuta dentro de tmux o screen, o en otro ordenador por ssh.** Zembil ve tmux, screen o ssh en la pestaña, así que puede que no reconozca el agente.
- **No está en la lista.** Zembil sigue mostrando cuándo empieza su comando, cuánto dura y cómo termina.

Si la pestaña muestra el agente pero nunca pasa a **espera**: algunos agentes solo preguntan tocando la campana de la terminal o dentro de su propia pantalla, y Zembil no puede leer esas preguntas.

## Los números del panel de agentes parecen incorrectos

El total de tokens del [panel de agentes](/es/docs/agents-dashboard/) de Zembil suele ser distinto de las Stats de `/usage` en Claude Code. Los dos aciertan, pero sobre cosas distintas:

- **Claude Code cuenta una respuesta más de una vez.** Sus archivos tienen una línea por cada parte de una respuesta (un texto, una llamada a una herramienta), y cada línea repite los números de la respuesta. Sus Stats suman todas las líneas: en nuestras mediciones, unas 2,3 veces las respuestas reales. Zembil cuenta cada respuesta una vez.
- **Claude Code deja fuera los agentes de workflows.** Zembil también cuenta los agentes que inician los workflows.
- **Claude Code borra las transcripciones antiguas, a los 30 días salvo que lo hayas cambiado, pero sus Stats conservan sus totales.** Zembil cuenta lo que encuentra en los archivos de tu Mac. Conserva los números de los archivos que Claude Code borra después, pero los días borrados antes de que Zembil los leyera por primera vez no están en su **Histórico**.

Dos cosas más que conviene saber:

- El coste es una estimación con los precios de lista de la API. No tiene en cuenta las suscripciones.
- Cursor no guarda recuentos de tokens en el disco, así que Zembil solo muestra sus sesiones y su tiempo activo.

## Zembil no se abre al iniciar sesión

- Comprueba que **Abrir al iniciar sesión** está activado en Ajustes → **General**.
- Si dice **Esperando tu aprobación en Ajustes del Sistema.**, haz clic en **Abrir ítems de inicio…** y permite Zembil ahí.
- Al iniciar sesión, Zembil se abre en silencio: no baja ningún panel, solo aparece su icono en la barra de menús. Pulsa <kbd>F1</kbd> para bajar el panel.
- macOS abre la copia de Zembil en la que activaste el interruptor. Si ahora usas otra copia, desactiva y vuelve a activar el interruptor en ella.

Más en [Ajustes](/es/docs/settings/).

## La actualización no se instala

Zembil busca una versión nueva una vez al día, la descarga en segundo plano y la instala cuando sales de Zembil. Así que la actualización espera hasta que salgas:

- La muesca dice «Zembil 1.0.1 está listo» (con el número de la versión nueva). Haz clic en **Reiniciar ahora** para instalarla ya. Si hay comandos en ejecución, Zembil pregunta primero, porque al reiniciar se detienen.
- Con el panel bajado, la isla está oculta; el aviso llega cuando ocultas el panel. El panel de Zembil de la barra de menús también muestra la actualización, con **Reiniciar ahora**.
- Si **Descargar e instalar automáticamente** está desactivado (en **Acerca de**), la muesca dice «Zembil 1.0.1 está disponible» con **Ver actualización** y **Más tarde**.

Para buscar a mano, haz clic en **Buscar actualizaciones…** en el panel de Zembil de la barra de menús o en **Acerca de**.

Si instalaste Zembil con Homebrew, se sigue actualizando solo. `brew upgrade` no lo toca. Más en [Actualizaciones](/es/docs/updates/).

## ¿Zembil es gratuito?

Sí. Zembil es de código abierto con la licencia Apache 2.0. El nombre Zembil, el icono y las mascotas no están cubiertos por la licencia.

## ¿Por qué no está en la Mac App Store?

Una terminal tiene que abrir tu shell real, y el sandbox de la App Store no lo permite. Por eso Zembil se descarga de GitHub, firmado con un Developer ID y notarizado por Apple, y se abre como cualquier otra app de Mac.

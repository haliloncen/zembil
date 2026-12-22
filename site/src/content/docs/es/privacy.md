---
title: Privacidad
description: Qué lee Zembil, qué guarda y qué sale de tu Mac.
section: help
order: 1
---

<!--
Writer notes (not shown on the page).
Sources in the app repository: docs/v2/agents.md (what is read, the index); docs/v2/accounts.md (storage, keychain, usage
endpoint, sign-in); docs/v2/updates.md (appcast, Sparkle); docs/v2/zembilpanel.md (menubar.log); preview/bundle/Info.plist
(usage descriptions, no SUEnableSystemProfiling); preview/packaging/homebrew/zembil.rb (zap paths);
preview/Sources/TerminalPreview/Log.swift; HotKeyKit/GlobalHotKey.swift; PtyKit/ZshIntegration.swift.
Site: src/components/sections/Privacy.astro.
-->

Zembil es una terminal, así que ve lo que escribes y lo que muestran tus comandos. Eso se queda en tu Mac. Esta página enumera todo lo que Zembil lee, guarda y envía.

## Sin seguimiento

Zembil no tiene analíticas, ni telemetría, ni envío de informes de fallos, ni anuncios, ni registro. No cuenta cómo lo usas y no envía a ningún sitio lo que pasa en tu terminal.

## Sin permisos especiales

Zembil no pide acceso a Accesibilidad, Monitorización de entrada ni Grabación de pantalla. La [tecla global](/es/docs/global-key/) funciona sin ellos.

Los comandos que ejecutas en Zembil se ejecutan como parte de Zembil. Así que cuando un comando quiere acceder a tus carpetas Escritorio, Documentos o Descargas, a un disco de red o extraíble, a tu red local, a la cámara, al micrófono o a otra app, macOS pregunta en nombre de Zembil, por ejemplo «Un comando que has ejecutado en el terminal quiere acceder a tu carpeta Escritorio». Lo que permitas ahí se aplica a los comandos que ejecutas en Zembil.

## Qué pasa por la red

Solo tres cosas, y las dos últimas solo si tú lo pides.

**Actualizaciones.** Una vez al día, Zembil pregunta a `zembil.halil.works` si hay una versión más reciente. La petición indica al servidor qué versión de Zembil tienes; el perfil del sistema opcional que puede enviar el actualizador (Sparkle) está desactivado. Una versión nueva se descarga de las versiones de Zembil en GitHub, y Zembil comprueba su firma antes de descomprimirla. Puedes elegir instalar las actualizaciones tú: consulta [Actualizaciones](/es/docs/updates/).

**Cuentas de Claude**, solo mientras las tengas activadas en Ajustes → **Cuentas de Claude**. Entonces Zembil pregunta a Anthropic, con el propio inicio de sesión de cada cuenta guardada:

- a `api.anthropic.com`, por los límites de uso y el plan de cada cuenta,
- a `platform.claude.com`, para renovar el inicio de sesión de una cuenta guardada que no está en uso, cuando se lee su uso o cambias a ella.

Zembil nunca renueva el inicio de sesión que está usando Claude Code; eso lo hace Claude Code. Con las cuentas de Claude desactivadas, Zembil no lee ningún inicio de sesión ni envía nada a Anthropic. Consulta [Cuentas de Claude](/es/docs/claude-accounts/).

**Páginas web en la tarjeta de vista previa**, solo después de que hagas clic en **Cargar**. Un archivo HTML que abres en la [tarjeta de vista previa](/es/docs/preview-card/) no puede acceder a internet por su cuenta. Cuando remite a internet, la tarjeta lo dice, y **Cargar** permite que esa página, y solo esa, descargue lo que pida hasta que cierres la tarjeta.

Todo lo demás que ves en Zembil, como la muesca, el panel de agentes y el resto de la tarjeta de vista previa, se genera en tu Mac.

## Qué lee Zembil en tu Mac

- **Lo que se ejecuta en la terminal**, para mostrarlo y saber qué está haciendo una pestaña: el texto, el comando que se ejecuta, su carpeta y cuándo termina. Zembil abre zsh con una pequeña integración propia que informa de esto; tus propios archivos de zsh se leen como siempre y no se modifican. Nada de esto se escribe en el disco ni se registra.
- **Los archivos de sesión de los agentes**, para el [panel de agentes](/es/docs/agents-dashboard/), y solo mientras el panel de agentes está en pantalla: Claude Code (`~/.claude/projects`), Codex (`~/.codex/sessions`), OpenCode (`~/.local/share/opencode`), Gemini CLI (`~/.gemini/tmp`) y Cursor Agent (`~/.cursor/chats`). Zembil solo saca números de ellos: tokens, horas, nombres de modelos, identificadores de sesión y carpetas de proyecto. Se salta el texto de tus conversaciones: nunca se descodifica, se guarda ni se muestra.
- **La lista de procesos en ejecución**, para mostrar qué sesiones de agentes se están ejecutando y qué consumen los comandos de una pestaña (CPU, memoria).
- **Los archivos y carpetas que aparecen en la terminal**, cuando apuntas a ellos: si existen y de qué tipo son y, para la lista de <kbd>⌘</kbd><kbd>Y</kbd>, cuándo cambiaron por última vez. El contenido de un archivo solo se lee cuando lo abres en la [tarjeta de vista previa](/es/docs/preview-card/). Consulta [Rutas y enlaces inteligentes](/es/docs/smart-paths/).
- **Con las cuentas de Claude activadas**: el inicio de sesión de Claude Code en tu llavero (o en `~/.claude/.credentials.json`, si Claude Code lo guarda ahí) y la cuenta con la que tiene la sesión iniciada en `~/.claude.json`, para guardar cuentas y, cuando cambias, cambiarlas.

## Qué guarda Zembil

| Qué | Dónde |
|---|---|
| Tus ajustes | `~/Library/Preferences/works.halil.zembil.plist` |
| El índice del panel de agentes: hasta dónde se leyó cada archivo de agente y sus números, nunca texto | `~/Library/Application Support/Zembil/agents-index.plist` |
| Con las cuentas de Claude activadas: nombres, direcciones de correo, planes, lecturas de uso y el orden de las cuentas, nunca un inicio de sesión | `~/Library/Application Support/Zembil/accounts.json` |
| Con las cuentas de Claude activadas: el historial de las cuentas (cambios con su hora, motivo y porcentajes), nunca un inicio de sesión | `~/Library/Application Support/Zembil/accounts-history.json` |
| Con las cuentas de Claude activadas: los inicios de sesión de tus cuentas guardadas | Tu llavero de inicio de sesión, un ítem por cuenta con `works.halil.zembil.accounts` |
| Los clics en los iconos de la barra de menús, para localizar problemas de la barra de menús: horas, posiciones en la pantalla y lo que decidió Zembil, nunca un título de pestaña, una ruta, una cuenta o texto escrito | `~/Library/Logs/Zembil/menubar.log`, como mucho 64 KB y un archivo anterior |
| Las actualizaciones descargadas hasta que se instalan | `~/Library/Caches/works.halil.zembil` |
| Un archivo vacío que impide que se abra una segunda copia de Zembil | `~/Library/Application Support/Zembil/running.lock` |

macOS también puede guardar una pequeña caché web de la búsqueda de actualizaciones en `~/Library/HTTPStorages/works.halil.zembil`. Zembil escribe algunas líneas sobre sí mismo en el registro del sistema de macOS, como cuándo se abre y qué tecla global tomó, nunca lo que pasa en un shell.

Para eliminarlo todo, consulta [Desinstalar](/es/docs/uninstall/).

## Este sitio web

Este sitio no tiene cookies, ni rastreadores, ni fuentes web, y no carga nada de otros servidores. Donde el sitio muestra un vídeo, el reproductor de YouTube se carga desde `youtube-nocookie.com` solo cuando pulsas Reproducir.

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
preview/Sources/TerminalPreview/Log.swift; HotKeyKit/GlobalHotKey.swift; PtyKit/ZshIntegration.swift; docs/v2/tabs.md ("Restoring tabs");
RestoreKit (SessionStore, SavedOutput, SessionKeeper); TerminalPreview/AppController+Restore.swift; AccountKit/Model/Account.swift
(what accounts.json holds); SmartCardKit (FileKind: the first 8 KB; PageBody, MarkdownPage); GhosttyTerminalFixed TerminalFileStaging (dragged pictures);
SmartKit/CopyQuestion.swift and docs/v2/paste.md, "Programs and the clipboard".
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
- a `platform.claude.com`, para renovar el inicio de sesión de una cuenta guardada que no está en uso, cuando se lee su uso o antes de que Zembil cambie a ella.

Zembil nunca renueva el inicio de sesión que está usando Claude Code; eso lo hace Claude Code. Con las cuentas de Claude desactivadas, Zembil no lee ningún inicio de sesión ni envía nada a Anthropic. Consulta [Cuentas de Claude](/es/docs/claude-accounts/).

**Páginas web y archivos Markdown en la tarjeta de vista previa**, solo después de que hagas clic en **Cargar**. Un archivo HTML o Markdown que abres en la [tarjeta de vista previa](/es/docs/preview-card/) no puede acceder a internet por su cuenta. Cuando remite a internet, la tarjeta lo dice, y **Cargar** permite que esa página, y solo esa, descargue lo que pida hasta que cierres la tarjeta; un archivo Markdown solo descarga sus imágenes.

Todo lo demás que ves en Zembil, como la muesca, el panel de agentes y el resto de la tarjeta de vista previa, se genera en tu Mac.

## Qué lee Zembil en tu Mac

- **Lo que se ejecuta en la terminal**, para mostrarlo y saber qué está haciendo una pestaña: el texto, el comando que se ejecuta, su carpeta y cuándo termina. Zembil abre zsh con una pequeña integración propia que informa de esto; tus propios archivos de zsh se leen como siempre y no se modifican. Nada de esto se registra. Solo se escribe en el disco para recuperar tus pestañas la próxima vez: consulta «Tus pestañas y lo que mostraban» más abajo.
- **Los archivos de sesión de los agentes**, para el [panel de agentes](/es/docs/agents-dashboard/), y solo mientras el panel de agentes está en pantalla: Claude Code (`~/.claude/projects`), Codex (`~/.codex/sessions`), OpenCode (`~/.local/share/opencode`), Gemini CLI (`~/.gemini/tmp`) y Cursor Agent (`~/.cursor/chats`). Zembil solo saca números de ellos: tokens, horas, nombres de modelos, identificadores de sesión y carpetas de proyecto. Se salta el texto de tus conversaciones: nunca se descodifica, se guarda ni se muestra.
- **La lista de procesos en ejecución**, para mostrar qué sesiones de agentes se están ejecutando y qué consumen los comandos de una pestaña (CPU, memoria).
- **Los archivos y carpetas que aparecen en la terminal**, cuando apuntas a ellos: si existen y de qué tipo son y, para la lista de <kbd>⌘</kbd><kbd>Y</kbd>, cuándo cambiaron por última vez y, como mucho, sus primeros 8 KB, para distinguir el texto de otros archivos. El resto de un archivo solo se lee cuando lo abres en la [tarjeta de vista previa](/es/docs/preview-card/) y, si es una página web o un archivo Markdown, también lo que usa: los archivos de la carpeta de la página o las imágenes que nombra el texto. Consulta [Rutas y enlaces inteligentes](/es/docs/smart-paths/).
- **Con las cuentas de Claude activadas**: el inicio de sesión de Claude Code en tu llavero (o en `~/.claude/.credentials.json`, si Claude Code lo guarda ahí) y la cuenta con la que tiene la sesión iniciada en `~/.claude.json`, para guardar cuentas y, al cambiar de cuenta o iniciar sesión de nuevo, modificarlas.

## Tu portapapeles

Lo que copias tú, al seleccionar texto o con <kbd>⌘</kbd><kbd>C</kbd>, va enseguida al portapapeles. Un programa de la terminal solo puede pedirlo, también uno en otro ordenador por ssh, como hacen vim, tmux y Claude Code: Zembil te muestra el texto con la pregunta **¿Copiar este texto?** y no se copia nada hasta que haces clic en **Copiar**. Ningún programa puede leer tu portapapeles a través de Zembil.

## Qué guarda Zembil

| Qué | Dónde |
|---|---|
| Tus ajustes | `~/Library/Preferences/works.halil.zembil.plist` |
| Con **Recuperar las pestañas al abrir Zembil** activado (al principio lo está): tus pestañas y, desde que sales de Zembil hasta que se vuelve a abrir, el texto que mostraban. Más detalles abajo | `~/Library/Application Support/Zembil/Session` |
| El índice del panel de agentes: hasta dónde se leyó cada archivo de agente y sus números, nunca texto | `~/Library/Application Support/Zembil/agents-index.plist` |
| Con las cuentas de Claude activadas: nombres, direcciones de correo, los identificadores de Anthropic de la cuenta y de su organización, el nombre de la organización, planes, lecturas de uso, cuándo caduca cada inicio de sesión y el orden de las cuentas. Tras un nuevo inicio de sesión, también una marca corta e irreversible del que Claude Code tenía antes; con ella no se puede reconstruir ningún inicio de sesión. El archivo nunca contiene un inicio de sesión | `~/Library/Application Support/Zembil/accounts.json` |
| Con las cuentas de Claude activadas: el historial de las cuentas (cambios con su hora, motivo y porcentajes), nunca un inicio de sesión | `~/Library/Application Support/Zembil/accounts-history.json` |
| Con las cuentas de Claude activadas: los inicios de sesión de tus cuentas guardadas, y copias de los que Zembil encontró y no pertenecían a ninguna cuenta guardada | Tu llavero de inicio de sesión, un ítem por inicio de sesión con `works.halil.zembil.accounts` |
| Los clics en los iconos de la barra de menús, para localizar problemas de la barra de menús: horas, posiciones en la pantalla y lo que decidió Zembil, nunca un título de pestaña, una ruta, una cuenta o texto escrito | `~/Library/Logs/Zembil/menubar.log`, como mucho 64 KB y un archivo anterior |
| Una copia de una imagen que arrastras a la terminal desde otra app, como un navegador, para que el programa de la terminal pueda abrirla | `ghostty-paste` en tu carpeta temporal; las copias de más de un día se borran la próxima vez que arrastras una imagen |
| Las actualizaciones descargadas hasta que se instalan | `~/Library/Caches/works.halil.zembil` |
| Un archivo vacío que impide que se abra una segunda copia de Zembil | `~/Library/Application Support/Zembil/running.lock` |

macOS también puede guardar una pequeña caché web de la búsqueda de actualizaciones en `~/Library/HTTPStorages/works.halil.zembil`. Zembil escribe algunas líneas sobre sí mismo en el registro del sistema de macOS, como cuándo se abre y qué tecla global tomó, nunca lo que pasa en un shell.

### Tus pestañas y lo que mostraban

**Recuperar las pestañas al abrir Zembil**, en Ajustes → **General**, está activado al principio. Mientras lo está, Zembil guarda en `~/Library/Application Support/Zembil/Session`:

- **Tus pestañas**: su orden y sus divisiones, la carpeta de cada división, los nombres que diste a las pestañas y en qué divisiones se ejecutaba Claude Code. Zembil lo escribe poco después de cada cambio y al salir.
- **Lo que mostraban tus divisiones**: al salir de Zembil, el texto de cada división, con sus colores y todo lo que podías ver al desplazarte hacia atrás. Son como mucho las últimas 10 000 líneas (4 MB) de una división y 32 MB en total. La pantalla de un programa que ocupa toda la división, como vim, no se guarda.

Este texto puede contener cualquier cosa que mostraran tus comandos, también una contraseña o una clave. Los archivos no están cifrados, pero solo puede leerlos tu cuenta de usuario, y la carpeta queda fuera de las copias de Time Machine.

La próxima vez que se abre, Zembil vuelve a mostrar el texto y borra estos archivos. La lista de pestañas se queda mientras el interruptor esté activado.

Para no guardar nada de esto, desactiva el interruptor: Zembil borra enseguida las pestañas y el texto. La pregunta que hace Zembil cuando sales con comandos en ejecución tiene el mismo interruptor.

Para eliminar todo lo que guarda Zembil, consulta [Desinstalar](/es/docs/uninstall/).

## Este sitio web

Este sitio no tiene cookies, ni rastreadores, ni fuentes web, y no carga nada de otros servidores. Donde el sitio muestra un vídeo, el reproductor de YouTube se carga desde `youtube-nocookie.com` solo cuando pulsas Reproducir.

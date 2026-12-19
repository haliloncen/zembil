---
title: Desinstalar
description: Elimina Zembil y, si quieres, todo lo que guardó.
section: help
order: 3
---

<!--
Writer notes (not shown on the page).
Sources in the app repository: preview/packaging/homebrew/zembil.rb (zap); docs/v2/accounts.md (keychain items); preview/Sources/LoginItemKit.
Checked in the code (v2-pack9): Quit in the menu bar panel's foot (⌘Q while that panel is open) and "Quit Zembil" in the classic menu;
running commands ask first ("Quitting Zembil stops what’s running.", Quit Anyway); the cask's zap removes Application Support/Zembil and
the Caches, HTTPStorages and Preferences entries of the bundle id, but not ~/Library/Logs/Zembil or the keychain items; keychain items use
the service and label works.halil.zembil.accounts (AccountVault.standardService, SystemKeychain); removing an account deletes its item;
Remove Account is only in the menu of a card in Settings → Claude accounts (AccountCardView; the dashboard's cards until feat/acct-settings), the accounts panel's card has Rename only (PanelListCard);
menubar.log is turned over at 64 KB into menubar.1.log (MenuBarTrace.fileLimit);
Open at login and Open Login Items… in Settings → General (LoginItemKit). The bundle id is filled in at release (@BUNDLE_ID@ in the cask),
so the page tells the reader how to read it rather than naming it.
-->

## Salir de Zembil

Haz clic en el icono de Zembil en la barra de menús y elige **Salir** al pie del panel, o pulsa <kbd>⌘</kbd><kbd>Q</kbd> mientras ese panel está abierto. También puedes hacer clic derecho o Control-clic en el icono y elegir **Salir de Zembil**.

Zembil no tiene menú de app, así que <kbd>⌘</kbd><kbd>Q</kbd> en el panel de la terminal no lo cierra.

Si todavía se ejecutan comandos en tus pestañas, Zembil pregunta primero, porque al salir se detienen. Elige **Salir igualmente**, o **Cancelar** para dejar que terminen.

## Evitar que se abra al iniciar sesión

Si activaste **Abrir al iniciar sesión**, desactívalo en Ajustes → **General** antes de eliminar la app. Si la app ya no está, abre Ajustes del Sistema → General → Ítems de inicio y extensiones y quita Zembil de ahí. **Abrir ítems de inicio…**, en los ajustes de Zembil, abre ese mismo sitio.

## Eliminar la app

Arrastra Zembil de la carpeta Aplicaciones a la Papelera.

Si lo instalaste con Homebrew, ejecuta esto en su lugar:

```sh
brew uninstall --cask zembil
```

En ambos casos, tus ajustes, el índice del panel de agentes y tus cuentas de Claude guardadas se quedan en tu Mac, así que Zembil los recupera si lo vuelves a instalar más adelante.

## Eliminar todo lo que guardó Zembil

Homebrew también puede eliminar los datos de Zembil:

```sh
brew uninstall --cask --zap zembil
```

Esto mueve a la Papelera lo siguiente:

| Dónde | Qué |
|---|---|
| `~/Library/Application Support/Zembil` | El índice del panel de agentes y los nombres, direcciones de correo y ajustes de tus cuentas de Claude guardadas (sin inicios de sesión) |
| `~/Library/Preferences/<bundle id>.plist` | Tus ajustes |
| `~/Library/Caches/<bundle id>` y `~/Library/HTTPStorages/<bundle id>` | Las actualizaciones descargadas y lo que guardan las búsquedas de actualizaciones |

`<bundle id>` es el identificador de Zembil. Este comando lo muestra (si ya moviste Zembil a la Papelera, escribe `~/.Trash/Zembil.app` en lugar de `/Applications/Zembil.app`):

```sh
plutil -extract CFBundleIdentifier raw /Applications/Zembil.app/Contents/Info.plist
```

Si no usaste Homebrew, mueve tú mismo esas carpetas y archivos a la Papelera. En el Finder, elige **Ir → Ir a la carpeta…** y escribe la ruta.

`--zap` deja fuera dos cosas. Elimínalas a mano si quieres que desaparezcan:

- **La carpeta de registros** `~/Library/Logs/Zembil`. Contiene un pequeño registro de tus clics en los iconos de Zembil de la barra de menús (como mucho dos archivos de 64 KB), que se guarda para ayudar con los informes de errores.
- **Tus inicios de sesión de Claude guardados.** Están en tu llavero de inicio de sesión, no en un archivo. Ver abajo.

## Eliminar los inicios de sesión de Claude guardados

Cuando usas las [cuentas de Claude](/es/docs/claude-accounts/), Zembil guarda en tu llavero una copia del inicio de sesión de cada cuenta guardada, además de una copia de cualquier inicio de sesión que encontró y no pertenecía a ninguna cuenta guardada, para no perder nunca ninguno.

- **Mientras Zembil sigue instalado:** en Ajustes → **Cuentas de Claude**, haz clic derecho en la tarjeta de la cuenta, elige **Eliminar cuenta** y luego **Eliminar**. Su copia del llavero se borra también.
- **Después:** abre Acceso a Llaveros (búscalo con Spotlight), busca `works.halil.zembil.accounts` y borra los ítems que encuentres. Así también se eliminan las copias de los inicios de sesión que no pertenecían a ninguna cuenta guardada.

> [!NOTE]
> Eliminar Zembil no cierra tu sesión en Claude Code. Claude Code sigue con la sesión iniciada con la última cuenta que usó.

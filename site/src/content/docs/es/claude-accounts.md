---
title: Cuentas de Claude
description: Guarda varias cuentas de Claude, cambia entre ellas y mira cuánto te queda de cada límite.
section: agents
order: 3
---

<!--
Writer notes (not shown on the page).
Sources in the app repository: docs/v2/accounts.md; preview/Sources/AccountKit; preview/Sources/AccountViewKit; preview/Sources/accounts-demo/main.swift.
Pictures: settings-accounts, accounts-list, accounts-history, accounts-menubar (how to make them: site/PICTURES.md).
Note on accounts-settings (feat/acct-settings, 2026-12-19): the account cards moved from the agents dashboard's Claude Code tab to the
settings window's Claude accounts section, right under Account switching; the agents dashboard shows no accounts any more. The old
`accounts-demo cards` picture (accounts-settings) matched no place in the app and is gone; settings-accounts (`settings-demo
--window-pictures`, <code>-dark-7-accounts) shows the section at the window's first size with the cards on top.
Checked against the code: SettingsModel (claudeAccounts off, accountsMenuBar on), AccountSettings (autoSwitch off, readEvery
180 s, choices 180/300/600/900), AutoSwitchRules (90 / 95 in 50-99, gain 10 in 0-30, pause 5 min in 0-30 min, readings 20 min
in 5-60 min, priority, return on), Account.inRotation (on), AccountViewKitStrings (every label), AccountMenu (rows, Auto-switch,
Show accounts…, Rules and order…), AppController+Accounts (Show accounts… and a click on the notch's accounts notice open Settings → Claude accounts),
AccountsSectionView .settingsWindow (Change order… from two accounts, opens the accounts panel), PanelListCard (right-click Rename,
empty name = default), AccountCardView (the settings window's cards: double-click rename, right-click Rename and Remove Account),
accounts.md (switch transaction, immediate even during a turn, sign-in in a scratch folder, claude-swap, accounts.json),
How long a login lasts: AccountViewKit/LoginLine.swift, AccountsLink.islandNotice, AccountMenu.rows; AccountKit Account.loginTime (soon = 3 days), AutoSwitchPolicy, AccountService (sayLoginEnds, finishSignIn);
the 30 days and "using Claude Code does not extend it": code.claude.com/docs/en/authentication and accounts.md, "The end of a login".
-->

Zembil puede guardar los inicios de sesión de varias cuentas de Claude y cambiar Claude Code de una a otra, a mano o por sí solo antes de llegar a un límite de uso. Muestra cuánto se ha usado del límite de 5 horas y del semanal de cada cuenta, en la barra de menús, en la muesca y en la ventana de ajustes.

## Activarlas

Están desactivadas por omisión y, mientras lo estén, Zembil no lee ningún inicio de sesión, ningún archivo de Claude ni nada de la red para ellas.

Abre Ajustes (<kbd>⌘</kbd><kbd>,</kbd>) → **Cuentas de Claude** y activa **Cambio de cuenta**. Más abajo, después de las tarjetas de las cuentas, el interruptor **Mostrar en la barra de menús** (activado por omisión) da a las cuentas su propio icono en la barra de menús.

Una vez activadas, las cuentas aparecen en tres sitios:

- **El icono de la barra de menús**: haz clic para abrir el panel de cuentas.
- **La ventana de ajustes**: en Ajustes → **Cuentas de Claude**, justo debajo de **Cambio de cuenta**, una tarjeta por cuenta, con **Guardar sesión actual** e **Iniciar sesión con otra cuenta** debajo. **Mostrar en la barra de menús** y la tarjeta **Cambio automático** vienen después de las tarjetas; desplázate hacia abajo para verlas. **Mostrar cuentas…** en el menú de la muesca abre esta sección.
- **La muesca**: deja el puntero sobre la isla y la cuenta activa aparece al pie de su lista. Haz clic en esa línea para abrir un menú con todas las cuentas, **Cambio automático**, **Mostrar cuentas…** y **Reglas y orden…**.

![La sección Cuentas de Claude de la ventana de ajustes: Cambio de cuenta, una tarjeta para cada una de las tres cuentas con su plan, su uso de 5 horas y semanal y En cambio automático, y debajo Guardar sesión actual, Iniciar sesión con otra cuenta y Cambiar el orden…](/img/docs/en/settings-accounts.webp "Ajustes → Cuentas de Claude")

## Añadir cuentas

- **Guardar sesión actual** guarda la cuenta con la que Claude Code tiene la sesión iniciada ahora mismo.
- **Iniciar sesión con otra cuenta** abre una pestaña nueva que ejecuta el inicio de sesión de Claude Code en una carpeta temporal aparte, para no tocar tu sesión actual. Zembil evita que el navegador se abra solo: abre el enlace que muestra la pestaña en el navegador donde tengas iniciada la cuenta que quieres. Cuando termina el inicio de sesión, Zembil guarda la nueva cuenta y borra la copia temporal.

Si Claude Code tiene iniciada la sesión con una cuenta que no has guardado, el panel lo dice y ofrece **Guardar**.

Solo se puede cambiar entre inicios de sesión de Claude. Si Claude Code usa una clave de API, Zembil te lo dice y no la toca.

## Cambiar de cuenta

Haz clic en **Cambiar** en la tarjeta de una cuenta (en el panel de cuentas, abre antes la tarjeta) o elige la cuenta en el menú de la muesca. A partir de ese momento, Claude Code usa esa cuenta.

![El panel de cuentas: la cuenta activa arriba con su uso y, debajo, cuatro cuentas por orden de prioridad, la primera abierta con sus detalles](/img/docs/es/accounts-list.webp "El panel de cuentas")

Un cambio, manual o automático, se hace al instante, incluso mientras Claude responde. Claude Code toma la cuenta nueva en unos 30 segundos y sigue; no hace falta reiniciarlo.

Lo que hace un cambio, paso a paso:

1. Zembil comprueba primero que la cuenta elegida todavía puede iniciar sesión; para ello renueva su inicio de sesión con Anthropic. Si Anthropic lo rechaza, no cambia nada y la cuenta muestra **Volver a iniciar sesión**.
2. Toma los mismos bloqueos que usa Claude Code para su inicio de sesión, para que los dos nunca escriban a la vez.
3. Guarda el inicio de sesión actual en la copia de esa cuenta en tu llavero. Un inicio de sesión que no pertenece a ninguna cuenta guardada también se conserva; nunca se pierde.
4. Coloca el inicio de sesión de la cuenta elegida donde lo guarda Claude Code y cambia solo la entrada de la cuenta en `~/.claude.json`. Todos los demás bytes de ese archivo se quedan como estaban.
5. Vuelve a leer ambos. Si algo falla, restaura el inicio de sesión anterior.

Zembil nunca renueva el inicio de sesión de la cuenta activa; eso lo hace Claude Code, y dos programas renovando el mismo inicio de sesión se anularían entre sí.

Tras un cambio, la muesca dice **Se ha cambiado a …** durante unos segundos. Haz clic para abrir Ajustes → **Cuentas de Claude**.

> [!NOTE]
> Si claude-swap está en ejecución, Zembil no cambia de cuenta y dice **claude-swap está gestionando las cuentas**. Sal de claude-swap para que Zembil pueda cambiar.

## Cambio automático

Activa **Cambio automático** en el panel de cuentas, en la tarjeta **Cambio automático** de Ajustes → **Cuentas de Claude** o en el menú de la muesca (está desactivado por omisión). Cuando la cuenta activa llega a su umbral, Zembil cambia a la siguiente cuenta que:

- tenga activado **Usar en cambio automático** (**En cambio automático** en las tarjetas de la ventana de ajustes; todas las cuentas empiezan con él activado),
- tenga la sesión iniciada y sin caducar,
- tenga una lectura reciente, y
- tenga claramente más margen que la cuenta activa.

Las reglas están en la ventana de ajustes: Ajustes → **Cuentas de Claude**, en la tarjeta **Cambio automático**. **Reglas ›** en el panel de cuentas las abre allí. **Reglas y orden…** en el menú de la muesca y **Cambiar el orden…** debajo de las tarjetas de la ventana de ajustes (con dos cuentas o más) abren el panel de cuentas, donde también fijas el orden.

| Regla | Por omisión | Qué hace |
|---|---|---|
| **Umbral de 5 horas** | 90 % | Deja una cuenta cuando su uso de 5 horas llega a este valor (del 50 al 99 %). |
| **Umbral semanal** | 95 % | Deja una cuenta cuando su uso semanal llega a este valor (del 50 al 99 %). |
| **Cuenta siguiente** | **Por prioridad** | **Por prioridad** usa la cuenta más alta de la lista que tenga margen. **Más margen** usa la cuenta con más margen. |
| **Volver a la prioridad** | Activado | Cuando una cuenta más alta se restablece y vuelve a tener margen, vuelve a ella. |

En **Más**:

| Regla | Por omisión | Qué hace |
|---|---|---|
| **Ganancia mínima** | 10 puntos | La siguiente cuenta necesita al menos estos puntos más de margen (de 0 a 30). |
| **Pausa entre cambios** | 5 min | Al menos este tiempo entre dos cambios automáticos, salvo que una cuenta esté en su límite (de ninguna a 30 minutos). |
| **Las lecturas valen** | 20 min | Una lectura más antigua cuenta como desconocida hasta que se vuelva a leer la cuenta (de 5 a 60 minutos). |

El panel también te dice qué pasaría a continuación, por ejemplo «Cambiaría a Personal al 95 % de la semana». La tarjeta **Cambio automático** de los ajustes dice lo mismo.

Algunas cosas que conviene saber:

- **La prioridad es el orden de la lista.** Arrastra una tarjeta de cuenta arriba o abajo en el panel de cuentas para cambiarlo.
- **Un umbral solo cuenta para los límites que tiene una cuenta.** Algunas cuentas no tienen límite de 5 horas o no tienen límite semanal; en lugar de una barra muestran **Sin límite de 5 horas** o **Sin límite semanal**.
- **La vuelta solo sigue a un cambio automático, y solo con Por prioridad.** Si cambias a mano, o inicias tú la sesión con otra cuenta en Claude Code, Zembil te deja ahí.
- **Cuando todas las cuentas están en su límite**, Zembil se queda donde está y lo dice en la muesca, con cuánto falta para que la primera cuenta vuelva a tener margen.

### Cuando una cuenta no se puede usar

Antes de cambiar, Zembil comprueba con Anthropic el inicio de sesión de la cuenta, así que el cambio automático nunca pasa Claude Code a un inicio de sesión que ya no funciona.

- **El inicio de sesión de la cuenta ha caducado:** Zembil pasa directamente a la siguiente cuenta que cumpla las condiciones y te avisa: «Se ha cambiado a Personal · Work debe volver a iniciar sesión».
- **La comprobación falla por otro motivo**, como la falta de conexión o un servidor saturado: Zembil prueba la misma cuenta otra vez a los dos segundos y luego pasa a la siguiente. Más tarde vuelve a intentarlo con esa cuenta: al principio a los 30 segundos y, como mucho, a los 10 minutos.
- **El inicio de sesión de la cuenta en uso caduca o deja de funcionar:** Zembil también deja esa cuenta, sin esperar a que llegue a un umbral. Cuando todas las demás cuentas han pasado su umbral, elige la que tenga más margen y aún no esté en su límite. Si cierras tú la sesión con `/logout`, Zembil no cambia nada.
- **No se puede usar ninguna otra cuenta:** Zembil se queda donde está y dice **No se ha podido usar ninguna otra cuenta**.

## Cuánto dura un inicio de sesión

Un inicio de sesión de Claude caduca unos 30 días después de iniciar la sesión. Usar Claude Code no lo alarga; solo lo hace volver a iniciar sesión ([Anthropic lo explica aquí](https://code.claude.com/docs/en/authentication#check-when-a-stored-login-ends)).

Por eso la tarjeta de cada cuenta, en la ventana de ajustes y en el panel de cuentas, dice cuánto le queda a su inicio de sesión, por ejemplo **Sesión: caduca en 24 días**. Deja el puntero sobre esta línea para ver la fecha. Claude puede cerrar la sesión unos días antes. Si un inicio de sesión no dice cuándo caduca, la tarjeta dice **Sesión: fin desconocido**; la fecha aparece después del siguiente inicio de sesión.

- **En los últimos 3 días**, la línea se convierte en un aviso con el botón **Renovar sesión…**. (En la lista del panel, abre la tarjeta para ver el botón.) Abre una pestaña nueva con el inicio de sesión de esa cuenta, igual que **Iniciar sesión con otra cuenta**. La muesca también te avisa, una sola vez: **Sesión: caduca en 3 días**, con el nombre de la cuenta. No dice nada de una cuenta que no está en uso y tiene **Usar en cambio automático** desactivado.
- **También puedes iniciar sesión antes.** Haz clic derecho en la tarjeta de la cuenta en la ventana de ajustes y elige **Renovar sesión…**. Si es la cuenta en uso, Zembil pasa enseguida el nuevo inicio de sesión a Claude Code.
- **Cuando un inicio de sesión ha caducado**, la tarjeta dice **Sesión caducada** y muestra **Volver a iniciar sesión**. No puedes cambiar a esa cuenta hasta que inicies sesión.

Cuando caduca el inicio de sesión de la cuenta en uso, **Cambio automático** pasa a una cuenta cuyo inicio de sesión siga vigente. Si ninguna cuenta puede tomar el relevo, la muesca dice **Sesión caducada; no hay otra cuenta disponible**. Si **Cambio automático** está desactivado, dice **Sesión caducada; debe volver a iniciar sesión**.

## Historial

El panel de cuentas guarda un historial de lo que les ha pasado a tus cuentas: tras una noche de agentes trabajando, ves qué hizo el cambio automático. Haz clic en el reloj al final de la línea **Reglas ›** del panel de cuentas; **Atrás** o <kbd>Esc</kbd> te devuelve a las cuentas. Si no hay ninguna cuenta guardada, el reloj está arriba del panel.

**Historial** muestra, de lo más reciente a lo más antiguo, bajo **Hoy**, **Ayer** y fechas anteriores:

- cada cambio, **Manual** o **Automático**, con su motivo (por ejemplo «límite de 5 horas al 95 %») y el uso de 5 horas y semanal de las cuentas en ese momento,
- los cambios que fallaron, y por qué,
- los inicios de sesión cambiados fuera de Zembil, como `/login` en una terminal (**Cambio fuera de Zembil**),
- las cuentas añadidas o eliminadas, los inicios de sesión rechazados y los momentos en que todas las cuentas estaban en su límite.

![La página Historial del panel de cuentas: cambios manuales y automáticos bajo Hoy, Ayer y un día anterior, cada uno con su hora, las dos cuentas, el motivo y el uso en ese momento; al pie, Se guarda 30 días, hasta 1000 entradas y Borrar…](/img/docs/es/accounts-history.webp "Historial")

Las entradas se guardan 30 días, hasta 1000; las más antiguas se van primero. Se ven las 100 primeras, y **Ver anteriores** añade 100 más. **Borrar…** al pie de la página pregunta en la propia página y luego borra todo el historial.

## El icono de la barra de menús

El icono de las cuentas muestra una persona dentro de un anillo; la parte iluminada del anillo es el uso de la cuenta activa. En **En la barra de menús**, dentro del panel de cuentas, eliges qué aparece a su lado:

| Opción | Lo que muestra el icono |
|---|---|
| **Auto** (por omisión) | Lo que tiene la cuenta: las dos cifras apiladas, o la del único límite que tenga |
| **5 h** | La cifra de 5 horas |
| **Semana** | La cifra semanal |
| **5 h + semana** | Las dos cifras, apiladas |
| **Barras** | Una barra diminuta por cada límite |
| **Icono** | Solo el icono |

**Mostrar el nombre de la cuenta** pone el nombre de la cuenta activa delante de las cifras; una cuenta que nunca renombraste muestra ahí sus iniciales. El icono se vuelve ámbar cuando la cuenta activa llega a su umbral, y rojo al 100 % o cuando su inicio de sesión ha caducado. En el panel de cuentas, el uso se vuelve ámbar a 15 puntos del umbral y coral al llegar a él.

![El icono de las cuentas en la barra de menús con cada uno de sus aspectos](/img/docs/es/accounts-menubar.webp "El icono de la barra de menús")

Para ocultar el icono, desactiva **Mostrar en la barra de menús** en Ajustes → **Cuentas de Claude**. Todo sigue accesible desde la muesca y la ventana de ajustes. **En la barra de menús** y **Mostrar el nombre de la cuenta** también están en esa sección.

## Nombres

Al principio, una cuenta lleva el nombre de su dirección de correo, la parte anterior a la @. Para darle un nombre que reconozcas, haz clic derecho en su tarjeta en el panel de cuentas o en la ventana de ajustes y elige **Renombrar** (o haz clic en el lápiz junto al correo en una tarjeta abierta del panel de cuentas), o haz doble clic en su nombre en una tarjeta de la ventana de ajustes. Escribe el nombre y pulsa <kbd>↩</kbd>. Un nombre vacío vuelve al nombre por omisión.

Para eliminar una cuenta, haz clic derecho en su tarjeta en Ajustes → **Cuentas de Claude**, elige **Eliminar cuenta** y luego **Eliminar**. Su copia en tu llavero se borra con ella.

## Con qué frecuencia lee Zembil los límites

**Intervalo de lectura**, en el panel de cuentas, define cada cuánto se lee el uso de la cuenta activa: 3 (por omisión), 5, 10 o 15 minutos. Anthropic solo responde a unas 30 consultas de uso por cuenta y hora, así que Zembil nunca lee con más frecuencia que cada 3 minutos. **Actualizar** vuelve a leer, pero no antes de que pase ese mismo intervalo. Las cuentas que no estás usando se leen con menos frecuencia, salvo que el cambio automático necesite una lectura reciente de ellas.

Si Anthropic responde «demasiadas peticiones», Zembil espera más por sí solo antes de volver a preguntar. Una cuenta cuyo inicio de sesión ha caducado muestra **Volver a iniciar sesión** y no se lee hasta que lo hagas.

## Dónde están los datos

- **Inicios de sesión**: Zembil guarda sus copias en tu llavero de inicio de sesión, un ítem propio por cada cuenta guardada, y nunca en un archivo propio.
- **Todo lo demás** (nombres, correos, planes, las últimas lecturas, cuándo caduca cada inicio de sesión, el orden y el estado de las reglas) está en `~/Library/Application Support/Zembil/accounts.json`, que solo puedes leer tú. No contiene ningún token ni contraseña.
- **El historial** está en `~/Library/Application Support/Zembil/accounts-history.json`, que solo puedes leer tú: nombres de cuentas, horas, porcentajes y motivos. No contiene ningún token ni contraseña.
- **Los archivos de ajustes** que exportas llevan el interruptor de activación y las reglas, nunca las cuentas.
- **Red**: Zembil pide a Anthropic el uso y el plan de cada cuenta guardada, y renueva el inicio de sesión de una cuenta guardada cuando la lee o cambia a ella. Nada más.

Más en [Privacidad](/es/docs/privacy/).

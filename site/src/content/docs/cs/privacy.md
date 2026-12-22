---
title: Soukromí
description: Co Zembil čte, co si ukládá a co opouští váš Mac.
section: help
order: 1
---

Zembil je terminál, takže vidí, co píšete a co vaše příkazy vypisují. To zůstává na vašem Macu. Tato stránka uvádí všechno, co Zembil čte, ukládá a odesílá.

## Žádné sledování

Zembil nemá žádnou analytiku, telemetrii, odesílání pádů, reklamy ani registraci. Nepočítá, jak ho používáte, a nikam neposílá, co se děje ve vašem terminálu.

## Žádná zvláštní oprávnění

Zembil nežádá o přístup ke zpřístupnění, ke sledování vstupu ani k nahrávání obrazovky. [Globální klávesa](/docs/global-key/) funguje i bez nich.

Příkazy, které v Zembilu spustíte, běží jako součást Zembilu. Když tedy příkaz chce přistupovat ke složce Plocha, Dokumenty nebo Stažené soubory, k síťovému nebo vyměnitelnému disku, k místní síti, ke kameře, k mikrofonu nebo k jiné aplikaci, macOS se zeptá jménem Zembilu, například „Příkaz, který jste spustili v terminálu, chce přistupovat ke složce Plocha.“ Co tam povolíte, platí pro příkazy, které v Zembilu spouštíte.

## Co jde přes síť

Jen tři věci, a ty poslední dvě jen tehdy, když si je sami vyžádáte.

**Aktualizace.** Jednou denně se Zembil zeptá `zembil.halil.works`, jestli je k dispozici novější verze. Požadavek sdělí serveru, jakou verzi Zembilu máte; volitelný profil systému, který může aktualizační systém (Sparkle) posílat, je vypnutý. Nová verze se stahuje z vydání Zembilu na GitHubu a Zembil před rozbalením ověří její podpis. Můžete si zvolit, že aktualizace budete instalovat sami: viz [Aktualizace](/docs/updates/).

**Účty Claude**, jen když jste je zapnuli v Nastavení → **Účty Claude**. Zembil se pak ptá Anthropicu, s vlastním přihlášením každého uloženého účtu:

- `api.anthropic.com` na limity využití a tarif každého účtu,
- `platform.claude.com` kvůli obnovení přihlášení uloženého účtu, který se nepoužívá, když se měří jeho využití nebo na něj přepnete.

Zembil nikdy neobnovuje přihlášení, které používá Claude Code; to dělá Claude Code sám. Když jsou účty Claude vypnuté, Zembil nečte žádné přihlášení a Anthropicu nic neposílá. Viz [Účty Claude](/docs/claude-accounts/).

**Webové stránky na kartě náhledu**, až když kliknete na **Načíst**. Soubor HTML, který otevřete na [kartě náhledu](/docs/preview-card/), se sám k internetu nedostane. Když na internet odkazuje, karta to řekne a **Načíst** dovolí této jedné stránce stahovat, co potřebuje, dokud kartu nezavřete.

Vše ostatní, co v Zembilu vidíte, například výřez, přehled agentů nebo zbytek karty náhledu, vzniká na vašem Macu.

## Co Zembil na vašem Macu čte

- **Co běží v terminálu**, aby to mohl ukázat a věděl, co panel dělá: text, běžící příkaz, jeho složku a kdy skončí. Zembil spouští zsh s malou vlastní integrací, která tyto údaje hlásí; vaše vlastní soubory zsh se načítají jako obvykle a nemění se. Nic z toho se nezapisuje na disk ani do logu.
- **Soubory relací agentů**, pro [přehled agentů](/docs/agents-dashboard/), a jen když je přehled na obrazovce: Claude Code (`~/.claude/projects`), Codex (`~/.codex/sessions`), OpenCode (`~/.local/share/opencode`), Gemini CLI (`~/.gemini/tmp`) a Cursor Agent (`~/.cursor/chats`). Zembil z nich bere jen čísla: tokeny, časy, názvy modelů, identifikátory relací a složky projektů. Text vašich konverzací přeskakuje: nikdy se nedekóduje, neukládá ani nezobrazuje.
- **Seznam běžících procesů**, aby ukázal, které relace agentů právě běží a co spotřebovávají příkazy panelu (CPU, paměť).
- **Soubory a složky, které se objeví v terminálu**, když na ně ukážete: jestli existují a jakého jsou druhu, a pro seznam <kbd>⌘</kbd><kbd>Y</kbd> i kdy se naposledy změnily. Obsah souboru se čte, jen když ho otevřete na [kartě náhledu](/docs/preview-card/). Viz [Chytré cesty a odkazy](/docs/smart-paths/).
- **Se zapnutými účty Claude**: přihlášení Claude Code ve vaší Klíčence (nebo v `~/.claude/.credentials.json`, pokud ho tam Claude Code uchovává) a účet, ke kterému je přihlášený, v `~/.claude.json`, aby mohl účty ukládat a při přepnutí je měnit.

## Co si Zembil ukládá

| Co | Kde |
|---|---|
| Vaše nastavení | `~/Library/Preferences/works.halil.zembil.plist` |
| Index přehledu: jak daleko byl každý soubor agenta načten a jeho čísla, nikdy text | `~/Library/Application Support/Zembil/agents-index.plist` |
| Se zapnutými účty Claude: názvy, e-mailové adresy, tarify, měření využití a pořadí účtů, nikdy přihlášení | `~/Library/Application Support/Zembil/accounts.json` |
| Se zapnutými účty Claude: historie účtů (přepnutí s časem, důvodem a procenty), nikdy přihlášení | `~/Library/Application Support/Zembil/accounts-history.json` |
| Se zapnutými účty Claude: přihlášení vašich uložených účtů | Vaše přihlašovací Klíčenka, jedna položka na účet pod `works.halil.zembil.accounts` |
| Kliknutí na ikony v řádku nabídek, kvůli hledání problémů s řádkem nabídek: časy, místa na obrazovce a co Zembil rozhodl, nikdy název panelu, cesta, účet ani napsaný text | `~/Library/Logs/Zembil/menubar.log`, nejvýš 64 KB a jeden starší soubor |
| Stažené aktualizace, dokud se nenainstalují | `~/Library/Caches/works.halil.zembil` |
| Prázdný soubor, který brání spuštění druhé kopie Zembilu | `~/Library/Application Support/Zembil/running.lock` |

macOS si může pro kontrolu aktualizací ponechat i malou webovou mezipaměť v `~/Library/HTTPStorages/works.halil.zembil`. Zembil zapisuje do systémového logu macOS pár řádků o sobě, například kdy se spustil a jakou globální klávesu si vzal, nikdy ne to, co se děje v shellu.

Jak to všechno odstranit, najdete v části [Odinstalace](/docs/uninstall/).

## Tento web

Tento web nemá cookies, sledovací kódy ani webová písma a nic nenačítá z jiných serverů. Tam, kde web ukazuje video, se přehrávač YouTube načte z `youtube-nocookie.com` až po stisknutí tlačítka Přehrát.

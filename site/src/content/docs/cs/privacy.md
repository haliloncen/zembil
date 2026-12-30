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
- `platform.claude.com` kvůli obnovení přihlášení uloženého účtu, který se nepoužívá, když se měří jeho využití nebo než na něj Zembil přepne.

Zembil nikdy neobnovuje přihlášení, které používá Claude Code; to dělá Claude Code sám. Když jsou účty Claude vypnuté, Zembil nečte žádné přihlášení a Anthropicu nic neposílá. Viz [Účty Claude](/docs/claude-accounts/).

**Webové stránky a soubory Markdown na kartě náhledu**, až když kliknete na **Načíst**. Soubor HTML nebo Markdown, který otevřete na [kartě náhledu](/docs/preview-card/), se sám k internetu nedostane. Když na internet odkazuje, karta to řekne a **Načíst** dovolí této jedné stránce stahovat, co potřebuje, dokud kartu nezavřete; soubor Markdown stahuje jen své obrázky.

Vše ostatní, co v Zembilu vidíte, například výřez, přehled agentů nebo zbytek karty náhledu, vzniká na vašem Macu.

## Co Zembil na vašem Macu čte

- **Co běží v terminálu**, aby to mohl ukázat a věděl, co panel dělá: text, běžící příkaz, jeho složku a kdy skončí. Zembil spouští zsh s malou vlastní integrací, která tyto údaje hlásí; vaše vlastní soubory zsh se načítají jako obvykle a nemění se. Nic z toho se nezapisuje do logu. Na disk se to zapisuje jen proto, aby se příště obnovily vaše panely: viz „Vaše panely a co ukazovaly“ níže.
- **Soubory relací agentů**, pro [přehled agentů](/docs/agents-dashboard/), a jen když je přehled na obrazovce: Claude Code (`~/.claude/projects`), Codex (`~/.codex/sessions`), OpenCode (`~/.local/share/opencode`), Gemini CLI (`~/.gemini/tmp`) a Cursor Agent (`~/.cursor/chats`). Zembil z nich bere jen čísla: tokeny, časy, názvy modelů, identifikátory relací a složky projektů. Text vašich konverzací přeskakuje: nikdy se nedekóduje, neukládá ani nezobrazuje.
- **Seznam běžících procesů**, aby ukázal, které relace agentů právě běží a co spotřebovávají příkazy panelu (CPU, paměť).
- **Soubory a složky, které se objeví v terminálu**, když na ně ukážete: jestli existují a jakého jsou druhu, a pro seznam <kbd>⌘</kbd><kbd>Y</kbd> i kdy se naposledy změnily a nejvýš jejich prvních 8 KB, aby se poznal text od jiných souborů. Zbytek souboru se čte, jen když ho otevřete na [kartě náhledu](/docs/preview-card/), a u webové stránky nebo souboru Markdown i to, co používá: soubory ve složce stránky nebo obrázky, na které text odkazuje. Viz [Chytré cesty a odkazy](/docs/smart-paths/).
- **Se zapnutými účty Claude**: přihlášení Claude Code ve vaší Klíčence (nebo v `~/.claude/.credentials.json`, pokud ho tam Claude Code uchovává) a účet, ke kterému je přihlášený, v `~/.claude.json`, aby mohl účty ukládat a při přepnutí nebo novém přihlášení je měnit.

## Vaše schránka

Co zkopírujete sami, výběrem textu nebo pomocí <kbd>⌘</kbd><kbd>C</kbd>, jde do schránky hned. Program v terminálu o to může jen požádat, a to i program na jiném počítači přes ssh, jak to dělají vim, tmux a Claude Code: Zembil vám text ukáže s otázkou **Zkopírovat tento text?** a nic se nezkopíruje, dokud nekliknete na **Kopírovat**. Žádný program nemůže přes Zembil číst vaši schránku.

## Co si Zembil ukládá

| Co | Kde |
|---|---|
| Vaše nastavení | `~/Library/Preferences/works.halil.zembil.plist` |
| Se zapnutou volbou **Obnovit panely při otevření Zembilu** (na začátku je zapnutá): vaše panely a od ukončení Zembilu do jeho dalšího otevření i text, který ukazovaly. Více níže | `~/Library/Application Support/Zembil/Session` |
| Index přehledu: jak daleko byl každý soubor agenta načten a jeho čísla, nikdy text | `~/Library/Application Support/Zembil/agents-index.plist` |
| Se zapnutými účty Claude: názvy, e-mailové adresy, identifikátory účtu a jeho organizace u Anthropicu, název organizace, tarify, měření využití, konec platnosti každého přihlášení a pořadí účtů. Po novém přihlášení také krátká jednosměrná značka přihlášení, které měl Claude Code předtím; žádné přihlášení se z ní získat nedá. Nikdy samotné přihlášení | `~/Library/Application Support/Zembil/accounts.json` |
| Se zapnutými účty Claude: historie účtů (přepnutí s časem, důvodem a procenty), nikdy přihlášení | `~/Library/Application Support/Zembil/accounts-history.json` |
| Se zapnutými účty Claude: přihlášení vašich uložených účtů a kopie přihlášení, která Zembil našel a která nepatřila žádnému uloženému účtu | Vaše přihlašovací Klíčenka, jedna položka na přihlášení pod `works.halil.zembil.accounts` |
| Kliknutí na ikony v řádku nabídek, kvůli hledání problémů s řádkem nabídek: časy, místa na obrazovce a co Zembil rozhodl, nikdy název panelu, cesta, účet ani napsaný text | `~/Library/Logs/Zembil/menubar.log`, nejvýš 64 KB a jeden starší soubor |
| Kopie obrázku, který do terminálu přetáhnete z jiné aplikace, třeba z prohlížeče, aby ho program v terminálu mohl otevřít | `ghostty-paste` ve vaší dočasné složce; kopie starší než jeden den zmizí, až příště nějaký obrázek přetáhnete |
| Stažené aktualizace, dokud se nenainstalují | `~/Library/Caches/works.halil.zembil` |
| Prázdný soubor, který brání spuštění druhé kopie Zembilu | `~/Library/Application Support/Zembil/running.lock` |

macOS si může pro kontrolu aktualizací ponechat i malou webovou mezipaměť v `~/Library/HTTPStorages/works.halil.zembil`. Zembil zapisuje do systémového logu macOS pár řádků o sobě, například kdy se spustil a jakou globální klávesu si vzal, nikdy ne to, co se děje v shellu.

### Vaše panely a co ukazovaly

Volba **Obnovit panely při otevření Zembilu** v Nastavení → **Obecné** je na začátku zapnutá. Dokud je zapnutá, Zembil uchovává v `~/Library/Application Support/Zembil/Session`:

- **Vaše panely**: jejich pořadí a rozdělení, složku každého podokna, názvy, které jste panelům dali, a ve kterých podoknech běžel Claude Code. Zembil to zapisuje chvilku po každé změně a při ukončení.
- **Co ukazovala vaše podokna**: při ukončení Zembilu text každého podokna, s barvami a se vším, k čemu jste se mohli posunout zpět. Je to nejvýš posledních 10 000 řádků (4 MB) podokna a celkem 32 MB. Obrazovka celoobrazovkového programu, například vim, se vynechává.

V tomto textu může být cokoli, co vaše příkazy vypsaly, i heslo nebo klíč. Soubory nejsou šifrované, ale číst je může jen váš uživatelský účet a složka se nedostane do záloh Time Machine.

Až se Zembil příště otevře, text znovu ukáže a tyto soubory smaže. Seznam panelů zůstává, dokud je volba zapnutá.

Pokud nechcete uchovávat nic z toho, volbu vypněte: Zembil panely i text hned smaže. Stejný přepínač je i v dotazu, který Zembil zobrazí, když ho ukončujete a příkazy ještě běží.

Jak odstranit všechno, co si Zembil ukládá, najdete v části [Odinstalace](/docs/uninstall/).

## Tento web

Tento web nemá cookies, sledovací kódy ani webová písma a nic nenačítá z jiných serverů. Tam, kde web ukazuje video, se přehrávač YouTube načte z `youtube-nocookie.com` až po stisknutí tlačítka Přehrát.

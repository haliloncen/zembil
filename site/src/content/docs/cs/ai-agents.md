---
title: Claude Code a další agenti
description: Jak Zembil vidí Claude Code a další programovací agenty a jak vám dá vědět, když vás potřebují.
section: agents
order: 1
---

Spusťte v panelu Zembilu Claude Code, Codex nebo jiného programovacího agenta, skryjte okno a věnujte se něčemu jinému. Panel, výřez a řádek nabídek vám řeknou, kdy agent pracuje, kdy je hotový a kdy vás potřebuje.

## Bez nastavování

Do agenta není třeba nic instalovat ani nic nastavovat. Zembil agenta pozná podle toho, co už v panelu vidí:

- podle příkazu, který jste napsali, i přes `npx` nebo `pnpm dlx`;
- podle programu, který v panelu běží, když ho spustil alias nebo funkce shellu;
- podle názvu okna, který agent nastaví.

Co agent dělá, se Zembil dozví z postupu a oznámení, které agent posílá terminálu, a ze znamení v jeho názvu. Claude Code navíc hlásí svůj stav Zembilu přímo: zeptá se terminálu, jestli těmto hlášením rozumí, a Zembil odpoví, že ano.

Když se Zembil dívá na program běžící v panelu, čte jen název programu a jeho první dva argumenty. Text, který přichází od agenta, například otázka, se zobrazuje jako prostý text.

## Kteří agenti

Zembil zná Claude Code, Codex, OpenCode, Cursor Agent, Gemini CLI, Aider, Copilot CLI, Amp a Crush. Každý dostane na svém panelu malou značku. Claude Code, Codex, OpenCode, Cursor a Gemini CLI mají vlastní značky; ostatní sdílejí značku pro agenty.

![Značky Claude Code, Codex, Gemini CLI, OpenCode a Cursor, světlé na tmavém](/img/docs/tool-marks.webp "Značky jsou vlastní kresby Zembilu, ne loga jejich tvůrců.")

Zembil zná i běžné nástroje a dává jim značky: npm, pnpm, yarn, bun, deno, make, cargo, go, swift, gradle, pytest, vitest a jest; docker, docker compose, podman, kubectl, helm, k9s a terraform; git, lazygit a tig; ssh a mosh; vim, nvim, helix, nano, emacs, less, htop, btop a top.

## Co uvidíte

Agent je vždy v jednom z těchto stavů:

| Stav | Co Zembil říká | Na panelu |
|---|---|---|
| Pracuje | Claude Code pracuje | Světlo, které se točí v kroužku |
| Čeká na vás | Claude Code čeká na schválení, má dotaz, vyžaduje přihlášení nebo na vás čeká | Otazník a slovo **čeká** |
| Hotovo | Claude Code je hotov | Fajfka |
| Chyba | Claude Code narazil na chybu | Křížek |
| Připraven | Claude Code je připraven (otevřený, čeká na váš další pokyn) | Značka agenta |

Stav vidíte na třech místech:

- **Na panelu.** Když je název panelu nastavený na **Automaticky** (Nastavení → **Vzhled**), panel vedle značky agenta ukazuje, čeho se relace týká, například „Fix the login form“. Toto téma najde Claude Code sám ve vaší konverzaci; když relaci pojmenujete příkazem `/rename`, bude tam místo něj váš název. Dokud žádné téma není, stojí na panelu „Claude Code“.
- **Ve výřezu**, když je okno skryté. Ostrůvek ukazuje značku agenta a to, co dělá. Ukažte na ostrůvek a uvidíte všechny panely, ve kterých se něco děje. Více v části [Výřez a maskoti](/docs/notch/).
- **V řádku nabídek.** Položka Zembilu v řádku nabídek převezme značku panelu, který vás potřebuje nejvíc. Klikněte na ni a uvidíte každý panel se stavem vedle něj, například **běží**, **čeká na vás** nebo **hotovo**.

## Když vás agent potřebuje

Když agent žádá o schválení nebo se vás ptá, zatímco je okno skryté:

1. Ostrůvek otevře kartu: značku agenta, na co čeká, a jeho otázku, pokud ji agent poslal.
2. Zembil přehraje zvuk **Čeká na vás**, pokud jste ho nevypnuli. Viz [Zvuky](/docs/sounds/).
3. Klikněte na kartě na **Otevřít panel**. Okno sjede s tímto panelem a podokno agenta je připravené na vaši odpověď.

Karta zůstane otevřená po dobu nastavenou v **Zůstane otevřeno** (Nastavení → **Výřez**, výchozí je 5 sekund) a dokud je na ní ukazatel, pak se schová do výřezu. Když je **Zůstane otevřeno** nastaveno na **Vyp.**, žádná karta se sama neotevře. Otázka do výřezu dorazí vždy, i když agent pracoval kratší dobu, než je **Min. doba** (viz níže).

Odpovídáte přímo v panelu, stejně jako byste to dělali bez Zembilu.

> [!NOTE]
> Někteří agenti se ptají jen zazvoněním terminálového zvonku nebo uvnitř své vlastní obrazovky. Takové otázky Zembil přečíst nedokáže, a proto se jejich panel na **čeká** nepřepne.

## Další dlouhé příkazy

Buildy, běhy testů a nasazení dostanou stejnou péči. Shell Zembilu mu hlásí, kdy každý příkaz začíná a končí.

- Dokud příkaz běží, jeho panel ukazuje točící se kroužek. Program, který hlásí svůj postup, kroužek místo toho postupně plní.
- Když skončí příkaz, který chvíli běžel, ostrůvek ukáže, jestli skončil úspěšně nebo selhal, a jak dlouho trval.
- U běhů testů Zembil spočítá výsledky z vlastního výstupu běhu, například „214 passed“ nebo „3 failed“. Funguje to s jest, vitest, pytest, cargo, go, deno, bun, mocha, XCTest, Swift Testing a gradle. Běh se selhanými testy se počítá jako neúspěšný, i když příkaz skončil bez chyby.

Příkazy kratší než **Min. doba** (Nastavení → **Výřez**, výchozí je 10 sekund) se do výřezu nikdy nedostanou, takže rychlé `ls` zůstane potichu. Nastavte ji na 0 a uvidíte každý příkaz.

Kolik tokenů vaši agenti spotřebovali, uvidíte v [přehledu agentů](/docs/agents-dashboard/).

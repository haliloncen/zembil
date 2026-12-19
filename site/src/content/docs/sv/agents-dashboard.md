---
title: Agentöversikten
description: "Se vad dina agenter har gjort: sessioner, token, modeller och projekt, idag eller över tid."
section: agents
order: 2
---

<!--
Writer notes (not shown on the page).
Sources in the app repository: docs/v2/agents.md; preview/Sources/AgentPanelKit; preview/Sources/AgentKit; preview/Sources/agents-demo/main.swift.
Pictures: agents-summary, agents-claude (how to make them: site/PICTURES.md).
Checked in the code (v2-pack9): AgentSnapshot.windowDays = 30 (docs/v2/agents.md still says 14); the ranges are "Today", "30 days" and
"All time" (AgentPanelKitStrings.days), the chart is "Last 30 days" with "New" under it; the By agent switch starts on 30 days and is not
stored (DashboardModel.range); the tab is stored (agentsTab); tabs = agents with a session in the 30 days or a process running;
PriceTable.standard (2026-11-03) prices Claude models only; active time = clock hours with an answer, capped at the session's span;
longest sessions = top 5 in the 30 days, 3 shown (DashboardContent LongestList prefix(3)); readers read the default places only (AgentPlaces: no CLAUDE_CONFIG_DIR, CODEX_HOME);
ClaudeCodeReader counts one line per message.id+requestId, skips forkedFrom lines and toolUseResult.usage, reads subagents/ and
subagents/workflows/; gone Claude Code files keep their numbers (AgentIndex.history); stats-cache.json is never read.
No Claude accounts in any tab since feat/acct-settings (2026-12-19): their cards are in Settings → Claude accounts (docs/v2/agents.md).
-->

## Öppna översikten

Tryck på <kbd>⇧</kbd><kbd>⌘</kbd><kbd>A</kbd> eller klicka på diagramknappen till höger om flikraden. I Zembils menyradspanel är det rutan **Agenter**, i den klassiska menyn för symbolen i menyraden **Visa agenter**; båda fäller också ned panelen.

Översikten öppnas som en ruta till höger i fliken du står i, som en delning. Dra i avdelaren för att ge den mer eller mindre plats. Stäng den med samma tangent eller knapp, med rutans stängningsmärke eller med <kbd>⌘</kbd><kbd>W</kbd> medan den har fokus.

Första gången läser Zembil alla sessionsfiler det hittar och visar hur det går (”Läser 120 av 2 848 filer”). Därefter läser det bara det som har ändrats, medan du kan se översikten, och ingenting när du inte kan det.

## Flikar

Högst upp i översikten finns dess egna flikar: **Översikt**, sedan en för varje agent som har en session under de senaste 30 dagarna eller körs just nu. Zembil känner till Claude Code, Codex, OpenCode, Gemini CLI och Cursor. En liten punkt på en agents flik betyder att en av dess sessioner körs just nu.

Klicka på en flik, eller använd <kbd>←</kbd> och <kbd>→</kbd> medan översikten har fokus (<kbd>Home</kbd> och <kbd>End</kbd> för den första och den sista). Översikten öppnas på fliken du valde senast.

## Översikt

Fliken Översikt samlar alla agenter.

![Fliken Översikt i agentöversikten: summor för idag, 30 dagar och totalt, sedan agenterna sida vid sida](/img/docs/sv/agents-summary.webp "Översikt")

Högst upp visar en tabell **Idag**, **30 dagar** och **Totalt** sida vid sida: **Token**, **Indata**, **Utdata**, **Lästa ur cachen**, **Skrivna till cachen**, **Cacheträffar**, **Sessioner**, **Aktiv tid** och **Uppskattning** när det finns en.

Under **Per agent** staplar ett diagram varje dags token per agent, i agenternas färger, och varje agent får en rad: dess token och andel av totalen, dess sessioner, token per session, cacheträffar och dess uppskattning. Reglaget bredvid rubriken väljer vilken period raderna jämför: **Idag**, **30 dagar** (där det börjar) eller **Totalt**. Klicka på en rad, eller på **Detaljer ›**, för att öppna agentens flik.

Därunder kommer sessionerna som körs just nu, för alla agenter, och uppskattningen.

## En agent

En agents flik visar samma siffror för just den agenten.

![Fliken Claude Code i agentöversikten: token idag, cacheträffar, sessioner som körs nu och de senaste 30 dagarna](/img/docs/sv/agents-claude.webp "Fliken Claude Code")

- Tre rutor: **Token idag** (med ny indata och utdata under), **Cacheträffar** (med det som skrevs till cachen idag) och **Körs nu** (med antalet sessioner idag).
- Samma tabell med **Idag**, **30 dagar** och **Totalt**.
- **Senaste 30 dagarna**: en stapel för varje dag, dagens märkt **Idag** där ordet får plats. Under den visar **Nya** på en egen skala bara ny indata och utdata, de token som inte kom från cachen. De är en liten del av totalen och skulle knappt synas i det första diagrammet.
- **Aktiva sessioner**: var och en med sin mapp, hur länge sedan den startade, sin modell och sina token idag.
- **Modeller** och **Projekt**: token per modell och per projektmapp.
- **Längsta sessioner**: de tre sessionerna under de senaste 30 dagarna med mest aktiv tid. Var och en visar sin aktiva tid och hur länge den pågick från början till slut.
- Uppskattningen.

Dina sparade Claude-konton finns inte i översikten: deras kort finns i Inställningar → **Claude-konton**. Se [Claude-konton](/sv/docs/claude-accounts/).

Cursors flik är kortare. Cursor sparar inga tokenantal i sina filer, så fliken säger det och visar dess sessioner, deras aktiva tid och de som körs just nu, utan token eller uppskattning.

## Idag, 30 dagar och Totalt

- **Idag** är dagens datum enligt din Macs klocka, från midnatt.
- **30 dagar** är idag och de 29 dagarna före, diagrammets dagar.
- **Totalt** är alla sessioner i filerna som Zembil har läst, även Claude Code-filer som nu är borta (se nedan).

En session räknas i en period när den har ett svar i den perioden. **Aktiv tid** summerar för varje session de timmar då dess modell svarade, men aldrig mer än tiden från sessionens första svar till dess sista. Två agenter som arbetar under samma timme räknas som två timmar.

## Så räknas token

Varje svar från en modell bär fyra tal, och Zembil summerar dem:

| | Vad det är |
|---|---|
| **Indata** | Det som skickades till modellen på nytt, inte från cachen |
| **Utdata** | Det som modellen skrev |
| **Skrivna till cachen** | Indata som modellen lade i sin promptcache |
| **Lästa ur cachen** | Indata som modellen läste tillbaka ur cachen, vilket kostar mycket mindre |

**Token** är summan av de fyra. **Cacheträffar** är andelen av all indata som kom från cachen.

Varje svar räknas en gång. Claude Code skriver ett svar i sin fil en gång för varje del av det (text, ett verktygsanrop, ett till verktygsanrop), varje rad med samma tal; Zembil räknar svaret, inte raderna. Rader som Claude Code kopierar till en förgrenad session räknas inte igen, och inte heller den summa som en underagent rapporterar tillbaka till sin förälder, eftersom underagentens egen fil räknas. Underagenter och arbetsflödesagenter har egna filer, och de räknas.

För Codex, som räknar den cachade delen inne i sin indata, tar Zembil ut den cachade delen, så att de fyra talen betyder samma sak för alla agenter.

## Varför siffrorna skiljer sig från Claude Codes egen statistik

Fliken Stats i Claude Codes `/usage` och Zembils översikt räknar olika, så deras summor stämmer sällan överens. Zembil läser sessionsfilerna på din Mac och räknar varje svar en gång. Claude Codes Stats:

- **Räknar varje svar flera gånger.** Den summerar varje rad som ett svar skrevs på, en per del. Där det mättes blev det ungefär 2,3 gånger det verkliga antalet svar.
- **Utelämnar arbetsflödesagenter.** Zembil räknar dem.
- **Behåller dagar vars filer är borta.** Claude Code raderar sessionsfiler efter 30 dagar om du inte ändrar dess inställning `cleanupPeriodDays`, och behåller deras summor i sin Stats. Zembil behåller siffrorna från alla Claude Code-filer som det har läst, så dess **Totalt** krymper inte när filerna försvinner. Men det kan inte räkna filer som raderades innan det någonsin läste dem, så dagar från innan du installerade Zembil kan saknas.

## Uppskattningen

Uppskattningen är vad dina token skulle kosta enligt modellernas API-listpriser, från en pristabell som är daterad i noten under den (”API-listpriser från 3 nov. 2026”). Cacheskrivningar prissätts till 1,25 gånger indatapriset när de sparas i 5 minuter och 2 gånger när de sparas i en timme.

Det är inte din faktura. Abonnemang som Claude Pro eller Max faktureras på annat sätt, och priser ändras. Tabellen innehåller bara Claude-modeller: token från andra modeller räknas, och noten säger hur många som saknar känt pris.

## Det här läser Zembil

Zembil läser agenternas egna filer på deras vanliga platser, och inget annat:

| Agent | Filer |
|---|---|
| Claude Code | `~/.claude/projects` |
| Codex | `~/.codex/sessions` |
| OpenCode | `~/.local/share/opencode` |
| Gemini CLI | `~/.gemini/tmp` |
| Cursor | `~/.cursor/chats` |

Zembil tar bara tal, tider, modellnamn, sessions-id:n och mappnamn från dem. Det sparar eller visar aldrig texten i dina meddelanden, och ett projekt visas bara med sin mapps namn. Sessioner som sparas någon annanstans, som en Claude Code-profil i en annan mapp (`CLAUDE_CONFIG_DIR`), räknas inte.

Zembil sparar sitt index över de här talen i `~/Library/Application Support/Zembil/agents-index.plist`, så att det inte behöver läsa allt igen vid varje start. Mer i [Integritet](/sv/docs/privacy/).

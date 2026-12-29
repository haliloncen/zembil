---
title: Integritet
description: Vad Zembil läser, vad det sparar och vad som lämnar din Mac.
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

Zembil är en terminal, så det ser vad du skriver och vad dina kommandon skriver ut. Det stannar på din Mac. Den här sidan listar allt som Zembil läser, sparar och skickar.

## Ingen spårning

Zembil har ingen analys, ingen telemetri, inga kraschuppladdningar, ingen reklam och ingen registrering. Det räknar inte hur du använder det, och det skickar inte vad som händer i din terminal någonstans.

## Inga särskilda behörigheter

Zembil ber inte om åtkomst till Hjälpmedel, Indataövervakning eller Skärminspelning. Den [globala tangenten](/sv/docs/global-key/) fungerar utan dem.

Kommandon som du kör i Zembil körs som en del av Zembil. Så när ett kommando vill komma åt mappen Skrivbord, Dokument eller Hämtade filer, en nätverksskiva eller flyttbar skiva, ditt lokala nätverk, kameran, mikrofonen eller en annan app frågar macOS i Zembils namn, till exempel ”Ett kommando som du körde i terminalen vill komma åt mappen Skrivbord.” Det du tillåter där gäller för kommandona som du kör i Zembil.

## Det här går över nätverket

Bara tre saker, och de två sista bara om du ber om dem.

**Uppdateringar.** En gång om dagen frågar Zembil `zembil.halil.works` om det finns en nyare version. Förfrågan berättar för servern vilken version av Zembil du har; den valfria systemprofil som uppdateraren (Sparkle) kan skicka är avstängd. En ny version hämtas från Zembils versioner på GitHub, och Zembil kontrollerar signaturen innan den packas upp. Du kan välja att installera uppdateringar själv: se [Uppdateringar](/sv/docs/updates/).

**Claude-konton**, bara medan du har slagit på dem i Inställningar → **Claude-konton**. Zembil frågar då Anthropic, med varje sparat kontos egen inloggning:

- `api.anthropic.com` efter varje kontos användningsgränser och plan,
- `platform.claude.com` för att förnya inloggningen för ett sparat konto som inte används, när dess användning läses av eller innan Zembil byter till det.

Zembil förnyar aldrig inloggningen som Claude Code använder; det gör Claude Code själv. Med Claude-konton avstängda läser Zembil ingen inloggning och skickar ingenting till Anthropic. Se [Claude-konton](/sv/docs/claude-accounts/).

**Webbsidor och Markdown-filer i förhandsvisningskortet**, först när du har klickat på **Läs in**. En HTML- eller Markdown-fil som du öppnar i [förhandsvisningskortet](/sv/docs/preview-card/) kan inte nå internet av sig själv. När den hänvisar till internet säger kortet det, och **Läs in** låter just den sidan hämta det den ber om tills du stänger kortet; en Markdown-fil hämtar bara sina bilder.

Allt annat du ser i Zembil, som notchen, översikten och resten av förhandsvisningskortet, skapas på din Mac.

## Det här läser Zembil på din Mac

- **Det som körs i terminalen**, för att visa det och veta vad en flik gör: texten, kommandot som körs, dess mapp och när det slutar. Zembil startar zsh med en liten egen integration som rapporterar detta; dina egna zsh-filer läses som vanligt och ändras inte. Inget av det loggas. Det skrivs till disk bara för att återställa dina flikar nästa gång: se ”Dina flikar och vad de visade” nedan.
- **Agenternas sessionsfiler**, för [agentöversikten](/sv/docs/agents-dashboard/), och bara medan översikten visas: Claude Code (`~/.claude/projects`), Codex (`~/.codex/sessions`), OpenCode (`~/.local/share/opencode`), Gemini CLI (`~/.gemini/tmp`) och Cursor Agent (`~/.cursor/chats`). Zembil tar bara ut tal ur dem: token, tider, modellnamn, sessions-id:n och projektmappar. Det hoppar över texten i dina konversationer: den avkodas, sparas eller visas aldrig.
- **Listan över processer som körs**, för att visa vilka agentsessioner som körs nu och vad en fliks kommandon använder (CPU, minne).
- **Filer och mappar som visas i terminalen**, när du pekar på dem: om de finns och vad de är för slag, och för listan för <kbd>⌘</kbd><kbd>Y</kbd> när de senast ändrades och högst deras första 8 kB, för att skilja text från andra filer. Resten av en fil läses bara när du öppnar den i [förhandsvisningskortet](/sv/docs/preview-card/), och för en webbsida eller Markdown-fil även det den använder: filer i sidans mapp eller bilderna som texten hänvisar till. Se [Smarta sökvägar och länkar](/sv/docs/smart-paths/).
- **Med Claude-konton på**: Claude Codes inloggning i din nyckelring (eller i `~/.claude/.credentials.json`, om Claude Code sparar den där) och kontot som den är inloggad med i `~/.claude.json`, för att spara konton och, vid ett byte eller en ny inloggning, för att ändra dem.

## Ditt urklipp

Det du själv kopierar, genom att markera text eller med <kbd>⌘</kbd><kbd>C</kbd>, hamnar direkt i urklipp. Ett program i terminalen kan bara be om det, även ett på en annan dator via ssh, som vim, tmux och Claude Code gör: Zembil visar texten med frågan **Kopiera den här texten?**, och inget kopieras förrän du klickar på **Kopiera**. Inget program kan läsa ditt urklipp genom Zembil.

## Det här sparar Zembil

| Vad | Var |
|---|---|
| Dina inställningar | `~/Library/Preferences/works.halil.zembil.plist` |
| Med **Återställ flikar när Zembil öppnas** på (det är på från början): dina flikar och, från det att Zembil avslutas tills det öppnas igen, texten de visade. Mer nedan | `~/Library/Application Support/Zembil/Session` |
| Översiktens index: hur långt varje agentfil har lästs och dess tal, aldrig text | `~/Library/Application Support/Zembil/agents-index.plist` |
| Med Claude-konton på: namn, e-postadresser, Anthropics id:n för kontot och dess organisation, organisationens namn, planer, användningsavläsningar, när varje inloggning går ut och kontonas ordning. Efter en ny inloggning också ett kort märke av inloggningen som Claude Code hade tidigare; det går inte att återskapa någon inloggning från det. Filen innehåller aldrig en inloggning | `~/Library/Application Support/Zembil/accounts.json` |
| Med Claude-konton på: kontonas historik (byten med tid, orsak och procent), aldrig en inloggning | `~/Library/Application Support/Zembil/accounts-history.json` |
| Med Claude-konton på: inloggningarna för dina sparade konton, och kopior av inloggningar som Zembil hittade och som inte hörde till något sparat konto | Din inloggningsnyckelring, ett objekt per inloggning under `works.halil.zembil.accounts` |
| Klick på symbolerna i menyraden, för att hitta problem med menyraden: tider, platser på skärmen och vad Zembil beslutade, aldrig en fliktitel, sökväg, ett konto eller skriven text | `~/Library/Logs/Zembil/menubar.log`, högst 64 kB och en äldre fil |
| En kopia av en bild som du drar till terminalen från en annan app, till exempel en webbläsare, så att programmet i terminalen kan öppna den | `ghostty-paste` i din temporära mapp; kopior som är äldre än ett dygn tas bort nästa gång du drar in en bild |
| Hämtade uppdateringar tills de är installerade | `~/Library/Caches/works.halil.zembil` |
| En tom fil som hindrar en andra kopia av Zembil från att starta | `~/Library/Application Support/Zembil/running.lock` |

macOS kan också spara en liten webbcache för uppdateringssökningen i `~/Library/HTTPStorages/works.halil.zembil`. Zembil skriver några rader om sig självt i macOS systemlogg, till exempel när det startar och vilken global tangent det tog, aldrig vad som händer i ett skal.

### Dina flikar och vad de visade

**Återställ flikar när Zembil öppnas** i Inställningar → **Allmänt** är på från början. Medan det är på sparar Zembil i `~/Library/Application Support/Zembil/Session`:

- **Dina flikar**: deras ordning och delningar, varje rutas mapp, namnen du gav flikarna och i vilka rutor Claude Code kördes. Zembil skriver detta en kort stund efter att något ändrats och när det avslutas.
- **Vad dina rutor visade**: när Zembil avslutas, texten i varje ruta, med färger och det du kunde rulla tillbaka till. Det är högst de sista 10 000 raderna (4 MB) i en ruta och 32 MB totalt. Skärmen i ett helskärmsprogram, till exempel vim, sparas inte.

Texten kan innehålla allt som dina kommandon skrev ut, även ett lösenord eller en nyckel. Filerna är inte krypterade, men bara ditt användarkonto kan läsa dem, och mappen tas inte med i Time Machine-säkerhetskopior.

Nästa gång Zembil öppnas visar det texten igen och raderar de här filerna. Listan över flikar finns kvar så länge reglaget är på.

Om du inte vill att något av detta sparas stänger du av reglaget: Zembil raderar flikarna och texten direkt. Frågan som Zembil ställer när du avslutar medan kommandon körs har samma reglage.

Om du vill ta bort allt som Zembil sparar, se [Avinstallera](/sv/docs/uninstall/).

## Den här webbplatsen

Den här webbplatsen har inga cookies, inga spårare och inga webbtypsnitt, och den läser inte in något från andra servrar. Där webbplatsen visar en video läses YouTubes spelare in från `youtube-nocookie.com` först när du trycker på Spela upp.

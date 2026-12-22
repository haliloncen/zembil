---
title: Claude Code och andra agenter
description: Hur Zembil ser Claude Code och andra kodagenter, och säger till när de behöver dig.
section: agents
order: 1
---

<!--
Writer notes (not shown on the page).
Sources in the app repository: docs/v2/tools.md; docs/v2/busy.md; preview/Sources/ToolKit; preview/Sources/NotchKit.
Pictures: tool-marks (how to make them: site/PICTURES.md).
-->

Kör Claude Code, Codex eller en annan kodagent i en flik i Zembil, göm panelen och ägna dig åt något annat. Fliken, notchen och menyraden säger till när agenten arbetar, när den är klar och när den behöver dig.

## Ingen konfiguration

Det finns inget att installera i agenten och inget att ställa in. Zembil känner igen en agent utifrån det som redan syns i fliken:

- kommandot du skrev, även via `npx` eller `pnpm dlx`;
- programmet som körs i fliken, när ett alias eller en skalfunktion startade det;
- fönstertiteln som agenten sätter.

Vad agenten gör framgår av framstegen och notiserna den skickar till terminalen, och av tecknen i dess titel. Claude Code rapporterar också sitt läge direkt till Zembil: den frågar terminalen om den förstår de här rapporterna, och Zembil svarar ja.

När Zembil tittar på programmet som körs i en flik läser det bara programmets namn och dess två första argument. Text som kommer från agenten, som en fråga, visas som ren text.

## Vilka agenter

Zembil känner till Claude Code, Codex, OpenCode, Cursor Agent, Gemini CLI, Aider, Copilot CLI, Amp och Crush. Var och en får ett litet märke på sin flik. Claude Code, Codex, OpenCode, Cursor och Gemini CLI har egna märken; de andra delar på märket för agenter.

![Märkena för Claude Code, Codex, Gemini CLI, OpenCode och Cursor, ljusa på mörkt](/img/docs/tool-marks.webp "Märkena är Zembils egna teckningar, inte tillverkarnas logotyper.")

Zembil känner också till vardagsverktygen och ger dem märken: npm, pnpm, yarn, bun, deno, make, cargo, go, swift, gradle, pytest, vitest och jest; docker, docker compose, podman, kubectl, helm, k9s och terraform; git, lazygit och tig; ssh och mosh; vim, nvim, helix, nano, emacs, less, htop, btop och top.

## Det här ser du

En agent är alltid i ett av de här lägena:

| Läge | Vad Zembil säger | På fliken |
|---|---|---|
| Arbetar | Claude Code arbetar | Ett ljus som snurrar i en ring |
| Väntar på dig | Claude Code behöver godkännande, har en fråga, vill att du loggar in eller väntar på dig | Ett frågetecken och ordet **väntar** |
| Klar | Claude Code är klar | En bock |
| Fel | Claude Code stötte på ett fel | Ett kryss |
| Redo | Claude Code är redo (öppen, väntar på din nästa prompt) | Agentens märke |

Du ser läget på tre ställen:

- **På fliken.** När fliktiteln är inställd på **Automatiskt** (Inställningar → **Utseende**) visar fliken vad sessionen handlar om, till exempel ”Fix the login form”, bredvid agentens märke. Claude Code hittar själv ämnet i din konversation; om du ger sessionen ett namn med `/rename` visas det i stället. Så länge det inte finns något ämne står det ”Claude Code” på fliken.
- **I notchen**, medan panelen är gömd. Ön visar agentens märke och vad den gör. Peka på ön för att se alla flikar där något pågår. Mer i [Notchen och maskotarna](/sv/docs/notch/).
- **I menyraden.** Zembils objekt i menyraden tar märket från den flik som behöver dig mest. Klicka på det för att se varje flik med dess läge bredvid, till exempel **körs**, **väntar på dig** eller **klar**.

## När en agent behöver dig

När en agent ber om godkännande eller ställer en fråga medan panelen är gömd:

1. Ön öppnar ett kort: agentens märke, vad den väntar på och dess fråga när agenten skickade en.
2. Zembil spelar ljudet **Väntar på dig**, om du inte har stängt av det. Se [Ljud](/sv/docs/sounds/).
3. Klicka på **Öppna flik** på kortet. Panelen fälls ned på den fliken, med agentens ruta redo för ditt svar.

Kortet förblir öppet den tid som är inställd i **Förblir öppen** (Inställningar → **Notch**, 5 sekunder från början) och medan pekaren är på det, och krymper sedan in i notchen. När **Förblir öppen** är **Av** öppnas inget kort av sig självt. En fråga når alltid notchen, även när agenten arbetade kortare än **Minsta tid** (se nedan).

Du svarar i själva fliken, precis som du skulle göra utan Zembil.

> [!NOTE]
> Vissa agenter frågar bara genom att ringa i terminalklockan eller inne på sin egen skärm. Zembil kan inte läsa de frågorna, så deras flik växlar inte till **väntar**.

## Andra långa kommandon

Byggen, testkörningar och driftsättningar får samma omsorg. Zembils skal berättar när varje kommando startar och slutar.

- Medan ett kommando körs visar dess flik den snurrande ringen. Ett program som rapporterar sina framsteg fyller i stället ringen allt eftersom.
- När ett kommando som har pågått en stund slutar visar ön om det blev klart eller misslyckades och hur lång tid det tog.
- För testkörningar räknar Zembil resultaten ur körningens egen utdata, till exempel ”214 godkända” eller ”3 misslyckades”. Det fungerar med jest, vitest, pytest, cargo, go, deno, bun, mocha, XCTest, Swift Testing och gradle. En körning med misslyckade tester räknas som misslyckad, även när kommandot slutade utan fel.

Kommandon som är kortare än **Minsta tid** (Inställningar → **Notch**, 10 sekunder från början) når aldrig notchen, så ett snabbt `ls` förblir tyst. Ställ in den på 0 för att se alla kommandon.

Om du vill se hur många token dina agenter har använt öppnar du [Agentöversikten](/sv/docs/agents-dashboard/).

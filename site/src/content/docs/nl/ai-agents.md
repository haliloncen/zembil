---
title: Claude Code en andere agents
description: Hoe Zembil Claude Code en andere codeeragents ziet, en je laat weten wanneer ze je nodig hebben.
section: agents
order: 1
---

Draai Claude Code, Codex of een andere codeeragent in een tabblad van Zembil, verberg het paneel en ga iets anders doen. Het tabblad, de notch en de menubalk laten je weten wanneer de agent bezig is, wanneer hij klaar is en wanneer hij je nodig heeft.

## Niets in te stellen

Je hoeft niets in de agent te installeren en niets te configureren. Zembil herkent een agent aan wat het al in het tabblad kan zien:

- de opdracht die je typte, ook via `npx` of `pnpm dlx`;
- het programma dat in het tabblad draait, als een alias of shellfunctie het heeft gestart;
- de venstertitel die de agent instelt.

Wat de agent doet, haalt Zembil uit de voortgang en de meldingen die hij naar de terminal stuurt, en uit de tekens in zijn titel. Claude Code meldt zijn toestand ook rechtstreeks aan Zembil: het vraagt de terminal of die deze meldingen begrijpt, en Zembil zegt ja.

Als Zembil kijkt naar het programma dat in een tabblad draait, leest het alleen de naam van het programma en de eerste twee argumenten. Tekst die van de agent komt, zoals een vraag, wordt als platte tekst getoond.

## Welke agents

Zembil kent Claude Code, Codex, OpenCode, Cursor Agent, Gemini CLI, Aider, Copilot CLI, Amp en Crush. Elk ervan krijgt een klein teken op zijn tabblad. Claude Code, Codex, OpenCode, Cursor en Gemini CLI hebben een eigen teken; de andere delen het teken voor agents.

![De tekens van Claude Code, Codex, Gemini CLI, OpenCode en Cursor, licht op donker](/img/docs/tool-marks.webp "De tekens zijn eigen tekeningen van Zembil, niet de logo's van de makers.")

Zembil kent ook de alledaagse tools en geeft ze een teken: npm, pnpm, yarn, bun, deno, make, cargo, go, swift, gradle, pytest, vitest en jest; docker, docker compose, podman, kubectl, helm, k9s en terraform; git, lazygit en tig; ssh en mosh; vim, nvim, helix, nano, emacs, less, htop, btop en top.

## Wat je ziet

Een agent is altijd in een van deze toestanden:

| Toestand | Wat Zembil zegt | Op het tabblad |
|---|---|---|
| Bezig | Claude Code is bezig | Een lichtje dat in een ring rondgaat |
| Wacht op jou | Claude Code vraagt toestemming, heeft een vraag, wil dat je inlogt, of wacht op jou | Een vraagteken, en het woord **wacht** |
| Klaar | Claude Code is klaar | Een vinkje |
| Fout | Claude Code stuitte op een fout | Een kruisje |
| Gereed | Claude Code is gereed (open, wacht op je volgende prompt) | Het teken van de agent |

Je ziet de toestand op drie plekken:

- **Op het tabblad.** Staat de tabbladtitel op **Automatisch** (Instellingen → **Weergave**), dan zegt het tabblad waar de sessie over gaat, bijvoorbeeld "Fix the login form", naast het teken van de agent. Claude Code haalt dit onderwerp zelf uit je gesprek; geef je de sessie een naam met `/rename`, dan komt die ervoor in de plaats. Zolang er geen onderwerp is, staat er "Claude Code" op het tabblad.
- **In de notch**, zolang het paneel verborgen is. Het eiland toont het teken van de agent en wat hij doet. Wijs het eiland aan om alle tabbladen te zien waar iets gebeurt. Meer in [De notch en de mascottes](/docs/notch/).
- **In de menubalk.** Het menubalkonderdeel van Zembil neemt het teken over van het tabblad dat je het hardst nodig heeft. Klik erop om elk tabblad met zijn toestand ernaast te zien, zoals **bezig**, **wacht op jou** of **klaar**.

## Als een agent je nodig heeft

Vraagt een agent om toestemming of stelt hij je een vraag terwijl het paneel verborgen is:

1. Het eiland opent een kaart: het teken van de agent, waar hij op wacht, en zijn vraag als de agent er een stuurde.
2. Zembil speelt het geluid **Wacht op jou** af, tenzij je dat hebt uitgezet. Zie [Geluiden](/docs/sounds/).
3. Klik op **Open tabblad** op de kaart. Het paneel zakt naar beneden op dat tabblad, met het deelvenster van de agent klaar voor je antwoord.

De kaart blijft open zo lang als is ingesteld bij **Blijft open** (Instellingen → **Notch**, in het begin 5 seconden) en zolang de aanwijzer erop staat, en krimpt daarna in de notch. Staat **Blijft open** op **Uit**, dan opent er geen kaart vanzelf. Een vraag komt altijd bij de notch aan, ook als de agent korter dan de **Minimale tijd** bezig was (zie hieronder).

Je antwoordt in het tabblad zelf, zoals je zonder Zembil ook zou doen.

> [!NOTE]
> Sommige agents vragen iets alleen door de terminalbel te laten gaan of in hun eigen scherm. Die vragen kan Zembil niet lezen, dus hun tabblad springt niet op **wacht**.

## Andere lange opdrachten

Builds, testruns en deployments krijgen dezelfde zorg. De shell van Zembil meldt wanneer elke opdracht begint en eindigt.

- Zolang een opdracht loopt, toont het tabblad de draaiende ring. Een programma dat zijn voortgang meldt, laat de ring in plaats daarvan gaandeweg vollopen.
- Eindigt een opdracht die een tijdje liep, dan toont het eiland of hij voltooid of mislukt is en hoe lang hij duurde.
- Bij testruns telt Zembil de resultaten uit de eigen uitvoer van de run, zoals "214 passed" of "3 failed". Dat werkt met jest, vitest, pytest, cargo, go, deno, bun, mocha, XCTest, Swift Testing en gradle. Een run met mislukte tests telt als mislukt, ook als de opdracht zonder fout eindigde.

Opdrachten die korter duren dan de **Minimale tijd** (Instellingen → **Notch**, in het begin 10 seconden), komen nooit bij de notch, dus een snelle `ls` blijft stil. Zet hem op 0 om elke opdracht te zien.

Wil je zien hoeveel tokens je agents hebben gebruikt, open dan [Het agentsdashboard](/docs/agents-dashboard/).

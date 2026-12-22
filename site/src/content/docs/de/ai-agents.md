---
title: Claude Code und andere Agenten
description: Wie Zembil Claude Code und andere Coding-Agenten erkennt und dir sagt, wann sie dich brauchen.
section: agents
order: 1
---

Starte Claude Code, Codex oder einen anderen Coding-Agenten in einem Zembil-Tab, blende das Panel aus und mach etwas anderes. Tab, Notch und Menüleiste sagen dir, wann der Agent arbeitet, wann er fertig ist und wann er dich braucht.

## Keine Einrichtung

Im Agenten ist nichts zu installieren und nichts einzustellen. Zembil erkennt einen Agenten an dem, was es im Tab ohnehin sieht:

- dem Befehl, den du getippt hast, auch über `npx` oder `pnpm dlx`;
- dem Programm, das im Tab läuft, wenn ein Alias oder eine Shell-Funktion es gestartet hat;
- dem Fenstertitel, den der Agent setzt.

Was der Agent gerade tut, kommt aus dem Fortschritt und den Mitteilungen, die er an das Terminal schickt, und aus den Zeichen in seinem Titel. Claude Code meldet seinen Zustand außerdem direkt an Zembil: Es fragt das Terminal, ob es diese Meldungen versteht, und Zembil sagt ja.

Schaut Zembil auf das Programm, das in einem Tab läuft, liest es nur den Namen des Programms und seine ersten beiden Argumente. Text, der vom Agenten kommt, etwa eine Frage, wird als reiner Text angezeigt.

## Welche Agenten

Zembil kennt Claude Code, Codex, OpenCode, Cursor Agent, Gemini CLI, Aider, Copilot CLI, Amp und Crush. Jeder bekommt ein kleines Zeichen auf seinem Tab. Claude Code, Codex, OpenCode, Cursor und Gemini CLI haben eigene Zeichen; die anderen teilen sich das Zeichen für Agenten.

![Die Zeichen von Claude Code, Codex, Gemini CLI, OpenCode und Cursor, hell auf dunkel](/img/docs/tool-marks.webp "Die Zeichen sind Zembils eigene Zeichnungen, nicht die Logos der Hersteller.")

Zembil kennt auch die Alltagswerkzeuge und gibt ihnen Zeichen: npm, pnpm, yarn, bun, deno, make, cargo, go, swift, gradle, pytest, vitest und jest; docker, docker compose, podman, kubectl, helm, k9s und terraform; git, lazygit und tig; ssh und mosh; vim, nvim, helix, nano, emacs, less, htop, btop und top.

## Was du siehst

Ein Agent ist immer in einem dieser Zustände:

| Zustand | Was Zembil sagt | Auf dem Tab |
|---|---|---|
| Arbeitet | Claude Code arbeitet | Ein Licht, das im Kreis läuft |
| Wartet auf dich | Claude Code braucht Freigabe, hat eine Frage, wartet auf Anmeldung oder wartet auf dich | Ein Fragezeichen und das Wort **wartet** |
| Fertig | Claude Code ist fertig | Ein Häkchen |
| Fehler | Claude Code meldet einen Fehler | Ein Kreuz |
| Bereit | Claude Code ist bereit (offen, wartet auf deinen nächsten Prompt) | Das Zeichen des Agenten |

Den Zustand siehst du an drei Stellen:

- **Auf dem Tab.** Ist der Tabtitel auf **Automatisch** gestellt (Einstellungen → **Darstellung**), sagt der Tab, worum es in der Sitzung geht, etwa „Fix the login form“, neben dem Zeichen des Agenten. Claude Code findet dieses Thema selbst in deiner Unterhaltung; gibst du der Sitzung mit `/rename` einen Namen, steht der stattdessen da. Solange es noch kein Thema gibt, steht auf dem Tab „Claude Code“.
- **In der Notch**, solange das Panel ausgeblendet ist. Die Insel zeigt das Zeichen des Agenten und was er tut. Zeig auf die Insel, um jeden Tab zu sehen, in dem etwas los ist. Mehr unter [Die Notch und die Maskottchen](/docs/notch/).
- **In der Menüleiste.** Das Menüleistensymbol von Zembil übernimmt das Zeichen des Tabs, der dich am dringendsten braucht. Klick darauf, um jeden Tab mit seinem Zustand daneben zu sehen, etwa **läuft**, **wartet auf dich** oder **fertig**.

## Wenn ein Agent dich braucht

Fragt ein Agent um Freigabe oder stellt dir eine Frage, während das Panel ausgeblendet ist:

1. Die Insel öffnet eine Karte: das Zeichen des Agenten, worauf er wartet, und seine Frage, wenn er eine geschickt hat.
2. Zembil spielt den Ton **Wartet auf dich**, sofern du ihn nicht ausgeschaltet hast. Siehe [Töne](/docs/sounds/).
3. Klick auf der Karte auf **Tab öffnen**. Das Panel kommt auf diesem Tab herunter, und der Bereich des Agenten ist bereit für deine Antwort.

Die Karte bleibt so lange offen, wie unter **Anzeigedauer** eingestellt ist (Einstellungen → **Notch**, anfangs 5 Sekunden), und solange der Zeiger auf ihr ist. Dann schrumpft sie in die Notch. Steht **Anzeigedauer** auf **Aus**, öffnet sich keine Karte von selbst. Eine Frage erreicht die Notch immer, auch wenn der Agent kürzer als die **Mindestdauer** gearbeitet hat (siehe unten).

Du antwortest im Tab selbst, wie du es ohne Zembil tun würdest.

> [!NOTE]
> Manche Agenten fragen nur, indem sie die Terminalglocke läuten, oder in ihrem eigenen Bildschirm. Diese Fragen kann Zembil nicht lesen, ihr Tab springt also nicht auf **wartet**.

## Andere lange Befehle

Builds, Testläufe und Deployments bekommen dieselbe Aufmerksamkeit. Die Shell von Zembil meldet ihm, wann jeder Befehl beginnt und endet.

- Solange ein Befehl läuft, zeigt sein Tab den drehenden Ring. Ein Programm, das seinen Fortschritt meldet, füllt den Ring stattdessen nach und nach.
- Endet ein Befehl, der eine Weile lief, zeigt die Insel, ob er erfolgreich war oder fehlschlug und wie lange er gedauert hat.
- Bei Testläufen zählt Zembil die Ergebnisse aus der Ausgabe des Laufs selbst, etwa „214 passed“ oder „3 failed“. Das klappt mit jest, vitest, pytest, cargo, go, deno, bun, mocha, XCTest, Swift Testing und gradle. Ein Lauf mit fehlgeschlagenen Tests gilt als fehlgeschlagen, auch wenn der Befehl ohne Fehler endete.

Befehle, die kürzer als die **Mindestdauer** sind (Einstellungen → **Notch**, anfangs 10 Sekunden), erreichen die Notch nie, ein schnelles `ls` bleibt also still. Stell sie auf 0, um jeden Befehl zu sehen.

Wie viele Tokens deine Agenten verbraucht haben, siehst du in der [Agentenübersicht](/docs/agents-dashboard/).

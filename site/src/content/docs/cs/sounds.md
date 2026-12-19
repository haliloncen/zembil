---
title: Zvuky
description: Krátké zvuky, když vás potřebuje agent nebo skončí dlouhý příkaz, a jak je změnit nebo ztlumit.
section: look
order: 3
---

Zembil umí přehrát krátký zvuk, když se něco stane v panelu, na který se nedíváte: agent se vás na něco ptá, skončí dlouhý build, selžou testy. Každý zvuk patří ke zprávě, kterou ukazuje i [výřez](/docs/notch/), takže se můžete od obrazovky odvrátit a stejně víte, kdy se vrátit.

## Kdy Zembil přehraje zvuk

| Událost | Kdy | Zvuk |
|---|---|---|
| **Čeká na vás** | Agent žádá o schválení nebo odpověď | Glass |
| **Agent dokončil** | Agent dokončí svůj tah | Hero |
| **Dlouhý příkaz dokončen** | Příkaz, který běžel aspoň tak dlouho, jak určuje **Min. doba** výřezu (výchozí je 10 sekund), skončí úspěšně | Bottle |
| **Chyba** | Takový dlouhý příkaz nebo agent skončí chybou | Basso |
| **Zvonek terminálu** | Program zazvoní nebo pošle oznámení | Tink |
| **Účet přepnut** | [Účty Claude](/docs/claude-accounts/) se přepnuly samy | Purr, ve výchozím stavu vypnuto |

Všechno jsou to krátké zvuky samotného macOS. **Účet přepnut** se v seznamu objeví, jen když jsou účty Claude zapnuté, a zazní jen při přepnutí, které Zembil provedl sám (při limitu nebo zpět na účet výš ve vašem pořadí), nikdy při přepnutí, které jste provedli vy. Když je připravená aktualizace, její oznámení ve výřezu přehraje vlastní zvuk, Submarine, pokud je zapnuté **Přehrávat zvuky**. V seznamu nemá řádek a ztlumení umlčí i jeho.

## Jedna chvíle, jeden zvuk

Zembil drží zvuky v klidu:

- **Jen tam, kam se nedíváte.** Pokud máte panel před sebou, zůstane potichu. Dívat se znamená: okno je vysunuté a má klávesnici, panel je ten zobrazený a jste u jeho nejnovějšího řádku, ne odrolovaní zpět.
- **Jeden zvuk za celou dávku.** Zprávy, které přijdou během půl sekundy, přehrají jeden zvuk, ten nejdůležitější: **Čeká na vás**, pak **Chyba**, **Agent dokončil**, **Dlouhý příkaz dokončen**, **Účet přepnut** a **Zvonek terminálu**. Šest buildů, které skončí zároveň, udělá jeden zvuk.
- **Žádné opakování.** Stejná zpráva ze stejného panelu během 5 sekund zazní jednou. Mezi zvuky je aspoň 1,2 sekundy a stejná událost zazní nejvýš jednou za 4 sekundy. Když se druhý agent zeptá krátce po prvním, stejně ho uslyšíte, 4 sekundy po prvním.
- **Zvonek, který patří ke zprávě, neuslyšíte dvakrát.** Mnoho programů zazvoní, když skončí nebo se na něco ptá. Zvonek do 2 sekund od jiné zprávy ze stejného panelu se bere jako její součást. Proto samotný zvonek zazní asi o 2 sekundy později.
- **Tichý začátek.** Během prvních 8 sekund po spuštění Zembilu ani během prvních 3 sekund nového panelu nebo podokna nic nezazní, takže první výzva shellu není zpráva.

## Změna zvuků

Otevřete nastavení a v postranním panelu zvolte **Zvuky** (<kbd>⌘</kbd><kbd>5</kbd>). Vede tam i kapsle **Zvuky** vpravo dole u obrázku výřezu v části **Výřez** (je na ní **Zap.** nebo **Vyp.**). Část obsahuje:

- **Přehrávat zvuky**: hlavní vypínač.
- **Hlasitost**: jak nahlas, jako podíl vlastní hlasitosti vašeho Macu. Výchozí je 60 %. Zembil hlasitost Macu nikdy nemění. Když posuvník pustíte, novou úroveň jednou uslyšíte.
- **Události**: jeden řádek pro každou událost, s tlačítkem pro přehrání, vybraným zvukem a vypínačem.
- **I když se dívám**: přehrává zvuky i pro panel, který máte před sebou. Ve výchozím stavu vypnuto.
- **Výchozí zvuky** vpravo nahoře: vrátí zvuk a vypínač každé události, hlasitost a **I když se dívám** do původního stavu. Hlavní vypínač zůstane, jak je.

Kliknutím na zvuk vyberete jiný ze seznamu: **Bez zvuku**, zvuky macOS a **Vaše zvuky**. Výběrem se zvuk jednou přehraje a událost se zapne; výběr **Bez zvuku** nechá vypínač, jak je.

![Část Zvuky v okně nastavení: Přehrávat zvuky, Hlasitost a každá událost se svým zvukem a vypínačem](/img/docs/cs/settings-sounds.webp "Nastavení → Zvuky")

## Vlastní zvuky

Dejte zvukové soubory do složky `Sounds` ve své knihovně (`~/Library/Sounds`), nebo do `/Library/Sounds` pro všechny uživatele Macu. V seznamech se objeví v části **Vaše zvuky**. Zembil čte soubory AIFF, WAV, CAF, MP3, M4A, SND a AU; uvádí je podle názvu a přehrává je přes macOS, aniž by je kopíroval.

Zembil seznam načte, když poprvé otevřete nastavení. Zvuk, který přidáte, zatímco Zembil běží, se objeví, až Zembil ukončíte a znovu otevřete.

Pokud vybraný zvuk později zmizí, událost místo něj přehraje svůj výchozí zvuk a seznam ukáže chybějící název s poznámkou „Na tomto Macu není“.

## Ztlumení

Kliknutím na reproduktor vpravo nahoře v [rozbalovacím okně v řádku nabídek](/docs/menu-bar/) ztlumíte všechny zvuky najednou; dalším kliknutím je vrátíte. Klasická nabídka (pravé kliknutí na ikonu Zembilu) má stejnou volbu: **Ztlumit zvuky**, nebo při ztlumení **Zapnout zvuky**. Obě vypínají a zapínají **Přehrávat zvuky** a ztlumení zastaví i právě hrající zvuk. Rozbalovací okno přitom zůstane otevřené a vidíte, jak se reproduktor změní.

> [!NOTE]
> Soustředění a režim Nerušit v macOS zvuky Zembilu neztiší. macOS nedovolí aplikaci jako Zembil zjistit, zda je Soustředění zapnuté, aniž by žádala o další oprávnění. Použijte místo toho reproduktor v rozbalovacím okně v řádku nabídek.

Zembil přehrává zvuky přes výstup vybraný v Nastavení systému → Zvuk → **Výstup**. Volba **Přehrávat zvukové efekty přes** se na ně nevztahuje.

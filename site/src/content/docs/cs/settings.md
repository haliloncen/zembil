---
title: Nastavení
description: Otevřete nastavení, zorientujte se v něm a přeneste ho na jiný Mac.
section: app
order: 2
---

Nastavení Zembilu se otevírá ve vlastním okně, s částmi v postranním panelu vlevo. Nemá tlačítko Uložit: každá změna platí hned a vidíte ji, zatímco ji děláte.

## Otevření nastavení

- Stiskněte <kbd>⌘</kbd><kbd>,</kbd> při vysunutém okně terminálu.
- Nebo klikněte na ozubené kolečko v horní liště okna.
- Nebo klikněte na položku Zembilu v řádku nabídek a vyberte **Nastavení**.

Okno nastavení je samostatné: jeho otevření nevysune okno terminálu a to se schovává a vrací podle svých vlastních pravidel, i když je nastavení otevřené. Okno nastavení se otevře na obrazovce, na které právě pracujete, s naposledy zvolenou částí, a pamatuje si svou velikost. Zembil dál nemá ikonu v Docku; když se okno nastavení schová za jiné aplikace, ozubené kolečko, <kbd>⌘</kbd><kbd>,</kbd> nebo **Nastavení** ho vrátí dopředu.

Zavřete ho červeným tlačítkem, klávesami <kbd>⌘</kbd><kbd>W</kbd> nebo klávesou <kbd>Esc</kbd>. Okno je světlé nebo tmavé podle nastavení vašeho Macu; barva zvýraznění ovládacích prvků pochází z motivu terminálu.

## Části

Klikněte na část v postranním panelu, pohybujte se v něm šipkami, nebo stiskněte <kbd>⌘</kbd><kbd>1</kbd> až <kbd>⌘</kbd><kbd>9</kbd>:

| ⌘ | Část | Co v ní je | Více |
|---|---|---|---|
| ⌘1 | **Vzhled** | Motiv, písmo, velikost textu, řádkování, název panelu | [Motivy a vzhled](/docs/themes/) |
| ⌘2 | **Okno** | Poloha, velikost, rohy, pozadí, krytí | [Okno](/docs/panel/) |
| ⌘3 | **Zkratky** | Globální klávesa a vlastní zkratky aplikace | [Globální klávesa](/docs/global-key/), [Klávesové zkratky](/docs/shortcuts/) |
| ⌘4 | **Výřez** | Co ukazuje ostrůvek, maskoti | [Výřez a maskoti](/docs/notch/) |
| ⌘5 | **Zvuky** | Zvuk pro každou událost, hlasitost | [Zvuky](/docs/sounds/) |
| ⌘6 | **Chytré odkazy** | Chytré cesty a odkazy, nápovědy, ⌘-kliknutí na složku, editor pro ⌘O | [Chytré cesty a odkazy](/docs/smart-paths/) |
| ⌘7 | **Účty Claude** | Přepínání účtů, karty účtů, položka v řádku nabídek, automatické přepínání a jeho pravidla | [Účty Claude](/docs/claude-accounts/) |
| ⌘8 | **Obecné** | Jazyk, spuštění po přihlášení | Níže |
| ⌘9 | **O aplikaci** | Verze, aktualizace a poděkování | [Aktualizace](/docs/updates/) |

Dole v postranním panelu, viditelné z každé části: **Export** a **Import** (viz níže) a **Prohlídka**, která spustí prohlídku znovu.

> [!TIP]
> <kbd>Tab</kbd> přechází mezi ovládacími prvky. Posuvník posunete šipkami, dvojitým kliknutím ho vrátíte na výchozí hodnotu a kliknutím na jeho číslo můžete hodnotu napsat.

## Obecné

![Část Obecné v okně nastavení s volbami Jazyk a Otevřít při přihlášení](/img/docs/cs/settings-general.webp "Nastavení → Obecné")

- **Jazyk**: **Systém** se řídí jazykem vašeho Macu, nebo si vyberte jeden z 20 jazyků Zembilu. Nový jazyk se projeví při příštím otevření Zembilu: Zembil se nikdy sám nerestartuje, protože ukončení by zastavilo příkazy běžící ve vašich panelech.
- **Otevřít při přihlášení**: spouštět Zembil při přihlášení k Macu. Viz níže.

Volby aktualizací tu nejsou, najdete je v části **O aplikaci**: viz [Aktualizace](/docs/updates/).

## Otevřít při přihlášení

Zapněte **Otevřít při přihlášení** a Zembil se spustí, když se přihlásíte k Macu. Spustí se potichu: na obrazovce se nic neobjeví, jeho položka čeká v řádku nabídek a <kbd>F1</kbd> funguje jako obvykle. Vypínač je vypnutý, dokud ho nezapnete.

Vypínač ukazuje, co říká macOS, ne vlastní nastavení Zembilu. Pokud Zembil odeberete z položek otevíraných po přihlášení v Nastavení systému, vypínač se vypne i tady.

Někdy macOS chce, abyste položku otevíranou po přihlášení nejdřív povolili. Vypínač pak zůstane zapnutý a ukáže **Čeká na vaše schválení v Nastavení systému.** Klikněte na **Otevřít položky po přihlášení…** a povolte Zembil v seznamu, který se otevře. Řádek zmizí, jakmile macOS schválení ohlásí.

Pokud macOS změnu odmítne, řádek s výstražnou značkou ukáže **Zembil nelze přidat do položek otevíraných po přihlášení.** nebo **Zembil nelze odebrat z položek otevíraných po přihlášení.** Zkuste vypínač znovu.

## Přenesení nastavení na jiný Mac

Celé vaše nastavení se vejde do jednoho malého souboru, který si můžete vzít na jiný Mac nebo si ho nechat jako zálohu.

**Export:**

1. Klikněte dole v postranním panelu nastavení na **Export**.
2. Vyberte, kam soubor uložit. Zembil navrhne název s dnešním datem, například `Nastavení Zembil 2026-12-18.json`.

**Import:**

1. Na druhém Macu klikněte na **Import** a vyberte soubor. Nebo soubor přetáhněte z Finderu na nastavení: okraj se rozsvítí a dole se objeví **Pusťte sem soubor nastavení**.
2. Samotné načtení souboru zatím nic nezmění. Karta ukáže, co by soubor změnil, například **Motiv** Wombat → Nord, a cokoli, co na tomto Macu použít nejde.
3. Kliknutím na **Použít** převezmete nastavení ze souboru, kliknutím na **Zrušit** necháte vše, jak je. Zavření nastavení také ruší.

Po **Použít** karta řekne, kolik nastavení se změnilo, a tlačítko **Odvolat** zůstane 20 sekund. **Odvolat** vrátí jen to, co změnil soubor: nastavení, které jste potom změnili ručně, zůstane, jak jste ho nastavili.

Soubor obsahuje vaše nastavení a nic o vás: žádné složky, žádné názvy panelů, žádný název vašeho Macu.

> [!NOTE]
> Když na druhém Macu chybí něco, co soubor uvádí, toto nastavení zůstane, jak je, a karta to řekne. Například písmo, které tam není nainstalované, zvuk, který na tom Macu není, nebo globální klávesa, kterou systém Zembilu nepřidělí.

Zembil čte jen vlastní soubory nastavení. Odmítne soubor, který jím není („Toto není soubor nastavení Zembil.“), nebo který je větší než 1 MB. Funguje i soubor z novější verze Zembilu: nastavení, která tato verze zná, se načtou a zbytek se přeskočí.

## Co se nepřenáší

Některé věci patří k jednomu Macu a zůstávají na něm:

- **Jazyk**
- **Otevřít při přihlášení**
- Vaše uložené účty Claude a jejich pořadí. Samotná nastavení účtů, například pravidla autopřepínání, se přenášejí.
- Volby aktualizací v části **O aplikaci**

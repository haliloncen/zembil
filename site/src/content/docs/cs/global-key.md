---
title: Globální klávesa
description: Zobrazujte a skrývejte Zembil z libovolné aplikace klávesou F1, nebo si vyberte jinou.
section: start
order: 3
---

Zembil má jednu klávesu, která funguje všude: <kbd>F1</kbd>. Stiskněte ji v jakékoli aplikaci a okno terminálu sjede z horního okraje obrazovky. Stiskněte ji znovu a okno zmizí.

## Stiskněte F1

<kbd>F1</kbd> okno zobrazí, když je skryté, a skryje, když je vidět. Funguje bez ohledu na to, která aplikace je vepředu.

Klávesa nepotřebuje žádné oprávnění: Zembil nežádá o přístup ke zpřístupnění ani ke sledování vstupu. Funguje dál i ve chvíli, kdy má jiná aplikace otevřené pole pro heslo a macOS skrývá klávesnici před většinou aplikací.

Rozbalovací okno v řádku nabídek vám klávesu připomíná pod názvem Zembilu („**F1** zobrazí a skryje“) a klasická nabídka ji ukazuje za položkou **Zobrazit okno**, tedy „Zobrazit okno (F1)“. Viz [Řádek nabídek](/docs/menu-bar/).

> [!NOTE]
> Dokud je <kbd>F1</kbd> klávesou Zembilu, aplikace vepředu ji nedostane. Některé aplikace používají <kbd>F1</kbd> pro nápovědu. Pokud ji tam potřebujete, vyberte si níže jinou klávesu.

## F1 místo toho mění jas

Na mnoha klávesnicích Macu ovládá horní řada jas, hlasitost a podobně a klávesy F potřebují <kbd>fn</kbd>. Máte dvě možnosti:

- Stiskněte <kbd>fn</kbd><kbd>F1</kbd>. Na novějších klávesnicích je <kbd>fn</kbd> klávesa se zeměkoulí.
- Nebo nastavte horní řadu, aby posílala klávesy F: Nastavení systému → Klávesnice → **Klávesové zkratky…** → **Funkční klávesy** a zapněte **Používat klávesy F1, F2 atd. jako standardní funkční klávesy**.

Když váš Mac potřebuje <kbd>fn</kbd>, nastavení Zembilu to napíše pod klávesu: „Na tomto Macu ji tiskněte s fn“.

## Výběr jiné klávesy

1. Otevřete nastavení: <kbd>⌘</kbd><kbd>,</kbd> při vysunutém okně, nebo **Nastavení** v rozbalovacím okně v řádku nabídek.
2. Přejděte do části **Zkratky**.
3. V části **Zobrazit a skrýt okno** klikněte na velkou klávesu („Klikněte pro změnu“).
4. Když se objeví „Stiskněte novou zkratku“, stiskněte požadované klávesy.

Nová klávesa funguje hned a zůstane uložená.

![Část Zkratky v nastavení: velká klávesa F1 pod Zobrazit a skrýt okno a pod ní seznam vlastních zkratek aplikace](/img/docs/cs/settings-shortcuts.webp "Nastavení → Zkratky")

Které klávesy můžete použít:

- **F1 až F20** fungují samostatně nebo s <kbd>⌘</kbd>, <kbd>⌥</kbd>, <kbd>⌃</kbd> či <kbd>⇧</kbd>.
- **Jakákoli jiná klávesa** potřebuje <kbd>⌘</kbd>, <kbd>⌥</kbd> nebo <kbd>⌃</kbd>, například <kbd>⌃</kbd><kbd>⌥</kbd><kbd>Space</kbd>. Klávesa jako písmeno nebo <kbd>Space</kbd>, samotná nebo jen s <kbd>⇧</kbd>, by tu klávesu přestala všude psát, a proto ji Zembil odmítne, například: „Mezerník nefunguje samostatně; přidejte ⌘, ⌥ nebo ⌃“.

Zatímco Zembil čeká na novou klávesu, ta stará nic nedělá. Chcete-li skončit beze změny, stiskněte <kbd>Esc</kbd>, klikněte na **Zrušit** nebo znovu na velkou klávesu.

Pokud jste vybrali jinou klávesu, tlačítko **Použít F1** nad velkou klávesou vás vrátí k výchozí.

Když macOS klávesu odmítne, Zembil to napíše pod klávesu, například „Klávesu ⌃⌥Mezerník nelze zaregistrovat (chyba -50). Zkuste jinou.“, a dál čeká na jinou.

Seznam v části **V aplikaci** ukazuje ostatní zkratky Zembilu. Ty měnit nelze; všechny najdete na stránce [Klávesové zkratky](/docs/shortcuts/).

## Když klávesu už používá jiná aplikace

macOS dovolí dvěma aplikacím vzít si stejnou klávesu. Stisknutí pak může otevřít obě aplikace, nebo jen tu druhou. Proto Zembil předtím, než si klávesu vezme, zkontroluje, jestli ji už nedrží jiná aplikace.

Pokud ano, Zembil si klávesu stejně vezme, aby fungovala aspoň tam, kde to jde, a řekne vám to:

- **Ve výřezu**, na 30 sekund: „F1 používá jiná aplikace“, s tlačítky **Použít F2** a **Změnit zkratku…**. Kliknutím na kartu otevřete nastavení zkratek.
- **V Nastavení → Zkratky**: stejná věta oranžově pod klávesou, se stejnými dvěma tlačítky.
- **V rozbalovacím okně v řádku nabídek**: varování místo „F1 zobrazí a skryje“, se stejnými dvěma tlačítky. Klasická nabídka má položku „F1 používá jiná aplikace; vyberte jinou zkratku…“.

Tlačítka:

- **Použít F2** hned přepne na <kbd>F2</kbd> a ponechá ji. Zembil ho nabízí jen tehdy, když o žádné jiné aplikaci není známo, že by <kbd>F2</kbd> držela.
- **Změnit zkratku…** otevře Nastavení → Zkratky a čeká na novou klávesu.

Dokud je klávesa sdílená, Zembil ji ve svých nabídkách a ve výřezu neuvádí, protože nemusí dělat, co slibuje. Když se druhá aplikace ukončí, Zembil si o klávesu požádá znovu. Pokud je teď volná, varování zmizí a klávesa se do nabídek vrátí.

Pokud výřez varování zobrazit nemůže (v Nastavení → **Výřez** jste vypnuli **Zobrazit stav, když je okno skryté**, nebo vaše obrazovka nemá výřez a kapsle v řádku nabídek je vypnutá), okno to jednou oznámí nahoře v terminálu, až příště sjede.

> [!NOTE]
> Zembil vidí jen aplikace, které si klávesu berou jako zkratku obvyklým způsobem. Nevidí aplikaci, která sleduje klávesnici jinak, a nepozná, že je horní řada vaší klávesnice nastavená na ovládání jasu (viz výše). Pokud klávesa otevírá i něco jiného a Zembil nic neříká, vyberte si v Nastavení → Zkratky jinou klávesu.

## Když Zembil začne na F2

Při prvním spuštění Zembil zkusí <kbd>F1</kbd>. Pokud <kbd>F1</kbd> už má jiná aplikace, Zembil si místo ní vezme <kbd>F2</kbd>, ponechá si ji a jednou to oznámí ve výřezu: „Zembil používá F2“ a „F1 používá jiná aplikace“, s tlačítkem **Změnit zkratku…**. Pokud je obsazená i <kbd>F2</kbd>, Zembil zůstane na sdílené <kbd>F1</kbd> a nabídne jen **Změnit zkratku…**.

Rané zkušební verze Zembilu používaly <kbd>F2</kbd>. První spuštění verze s <kbd>F1</kbd> jednou přesune samotnou <kbd>F2</kbd> na <kbd>F1</kbd>. Jakákoli jiná klávesa, kterou jste si vybrali, zůstane, jak je. Pokud chcete <kbd>F2</kbd> zpět, vyberte si ji v nastavení: přesun už nikdy neproběhne znovu. Pokud v tu chvíli drží <kbd>F1</kbd> jiná aplikace, Zembil zůstane na <kbd>F2</kbd> a oznámí „Zembil zůstává na F2“.

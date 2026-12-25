---
title: Karta náhledu
description: Podívejte se do souboru, aniž byste opustili terminál, a rychle ho upravte.
section: terminal
order: 5
---

Když příkaz nebo agent vypíše název souboru, můžete se do něj podívat, aniž byste opustili terminál. Karta náhledu se otevře uvnitř okna, vedle názvu, na který jste klikli. Nikdy ten název nezakryje a nikdy nezmění velikost terminálu.

## Otevření karty

- Klikněte s <kbd>⌘</kbd> na soubor, který příkaz vypsal: zdrojový kód, text, Markdown, tabulku, log. (Obrázky a PDF se místo toho otevřou v Náhledu a webové odkazy v prohlížeči.)
- Složka se po kliknutí s <kbd>⌘</kbd> otevře ve Finderu. Chcete-li vidět její obsah na kartě, klikněte na ni s <kbd>⌥</kbd><kbd>⌘</kbd>. Nebo v Nastavení → **Chytré odkazy** nastavte **⌘-klik na složku** na **Zobrazí náhled** a kartu ukáže i obyčejné kliknutí s <kbd>⌘</kbd>.
- Klikněte s <kbd>⌘</kbd> pravým tlačítkem na soubor nebo složku a vyberte **Rychlý náhled**. (U obrázků a PDF nabízí tato nabídka místo toho **Otevřít v Náhledu**.)
- <kbd>⌘</kbd><kbd>Y</kbd> vypíše všechny cesty a odkazy na obrazovce. Stisknutím <kbd>Space</kbd> zobrazíte vybranou položku na kartě.

![Karta náhledu vedle terminálu se souborem TypeScript a tlačítky Upravit a VS Code v záhlaví](/img/docs/cs/smart-card.webp "Karta náhledu")

Jak se cesty hledají a ověřují a jaké nápovědy uvidíte, když na některou ukážete: [Chytré cesty a odkazy](/docs/smart-paths/).

## Co karta ukazuje

| Soubor | Na kartě |
|---|---|
| Kód a text | Text s čísly řádků, kód barevně. Když příkaz uvedl řádek (`app.ts:45`), je ten řádek označený. |
| Markdown | **Zobrazení** ukazuje vykreslenou podobu, kterou můžete posouvat a vybírat v ní text. **Zdroj** ukazuje text. Soubor Markdown nad 2 MB se otevře jako text. |
| CSV a TSV | **Zobrazení** ukazuje tabulku s nejvýš 1 000 řádky. **Zdroj** ukazuje text. |
| Soubory nad 12 MB | Posledních 5 000 řádků, nebo 5 000 řádků kolem uvedeného řádku. Jen ke čtení. |
| Obrázky | Obrázek na šířku karty. |
| Video a zvuk | Přehrávač s tlačítkem přehrávání, časem, posuvníkem, na který můžete kliknout nebo ho přetáhnout, a ztlumením. Nic se nepřehrává, dokud přehrávání nespustíte. |
| PDF | Stránky, které můžete posouvat a přibližovat a vybírat v nich text. Webové odkazy se otevřou v prohlížeči. Zamčené PDF se zeptá na heslo. |
| Webové stránky (HTML) | **Zobrazení** ukazuje stránku a její tlačítka, formuláře a skripty fungují. **Zdroj** ukazuje text. |
| Dokumenty Office a jiné soubory | Náhled z Rychlého náhledu macOS. |
| Složky | 12 nejnovějších položek s velikostí a stářím, potom kolik jich je ještě. Skryté soubory se vynechávají. Dvojitým kliknutím položku otevřete na téže kartě. |

Karta nosí motiv a písmo vašeho terminálu.

Některé náhledy vznikají mimo Zembil: kreslí je rozšíření Rychlého náhledu z macOS nebo z jiné aplikace, například u písem, archivů nebo 3D souborů. Na kartě je posouvat nejde. Když to zkusíte, karta ukáže **Tady nelze posouvat · Zobrazit ve Finderu**: klikněte v záhlaví karty na **Zobrazit ve Finderu** a soubor otevřete odtud.

## Video a zvuk

Kliknutím na tlačítko přehrávání nebo na obraz přehrávání spustíte, dalším kliknutím ho pozastavíte. Jakmile má karta klávesy, <kbd>Space</kbd> přehrává a pozastavuje, <kbd>←</kbd> a <kbd>→</kbd> posouvají o 5 sekund zpět a vpřed a <kbd>M</kbd> ztlumí zvuk.

Video nikdy nehraje, když ho nevidíte. Když skryjete okno, pozastaví se, a až se okno vrátí, bude na stejném místě. Zavřením karty přehrávání skončí, a stejně tak přechodem na jiný panel.

Formáty, které macOS přehrát neumí, například WebM a MKV, ukážou místo toho náhled z Rychlého náhledu.

## Markdown

Soubory Markdown kreslí Zembil sám. Text posouváte kolečkem myši a trackpadem, a jakmile má karta klávesy, i klávesami uvedenými níže.

- **Obrázky** z vašeho Macu, na které text odkazuje, se ukážou na svém místě. U obrázků z internetu karta ukáže **Tato stránka načítá obsah z internetu**; dokud nekliknete na **Načíst**, uvidíte místo nich jejich popisy.
- **Odkazy** na webové adresy se otevřou v prohlížeči. Odkaz na jiný soubor na vašem disku se otevře na kartě.
- **Bloky kódu**, které uvádějí svůj jazyk, jsou barevné. Diagramy, například Mermaid, a vzorce se nekreslí: uvidíte jejich kód.
- **Hledání textu** pomocí <kbd>⌘</kbd><kbd>F</kbd> funguje v zobrazení **Zdroj**.

## Webové stránky

Soubor HTML z vašeho disku funguje na kartě stejně jako v prohlížeči: můžete klikat na tlačítka, vyplňovat formuláře a přehrávat videa. Když příkaz uvedl řádek (`index.html:42`), karta se otevře na tomto řádku v zobrazení **Zdroj**.

- **Nic z internetu bez vašeho svolení.** Když stránka odkazuje na internet, karta ukáže **Tato stránka načítá obsah z internetu** a nic nenačte, dokud nekliknete na **Načíst**. Stránka může číst jen soubory ve své vlastní složce.
- **Odkazy** na webové adresy se otevřou v prohlížeči. Odkaz na jiný soubor na vašem disku se otevře na kartě.
- **Klávesy**: klikněte do stránky a klávesy převezme ona, takže můžete psát do jejích polí. <kbd>Esc</kbd> kartu zavře.

## Velikost, zalamování a umístění

- **Šířka**: karta s textem nebo kódem se otevře tak široká, jak potřebují nejdelší řádky souboru, nejvýš asi na tři čtvrtiny terminálu. Obrázky, složky a tabulky si ponechají vlastní velikost.
- **Dlouhé řádky**: kulaté tlačítko se šipkou nového řádku v záhlaví, nebo <kbd>⌥</kbd><kbd>Z</kbd>, jakmile má karta klávesy, vypíná a zapíná zalamování řádků. Bez zalamování zůstanou dlouhé řádky celé a posouváte se do strany. Zembil si volbu zapamatuje pro další kartu.
- **Velikost**: táhněte za kterýkoli okraj nebo roh karty. Karta s textem nebo kódem, jejíž velikost jste změnili, si ji ponechá i pro další karty, dokud Zembil neukončíte.
- **Umístění**: kartu přesunete tažením za záhlaví (ne za tlačítka). Zůstane tam, dokud je otevřená; další karta se zase umístí vedle svého názvu.

## Psaní zůstává v terminálu

Karta nepřijímá žádné klávesy, dokud na ni nekliknete. Do té doby jde vše, co napíšete, jako dřív programu v terminálu a v záhlaví karty stojí **Klávesy v terminálu**. Karta tak nikdy nevezme klávesu, na kterou čekal Claude Code nebo váš shell.

Klikněte na kartu a v jejím záhlaví bude **Mezerník · Esc zavře**, u videa nebo zvuku **Mezerník přehraje · Esc zavře**. (Úzká karta na tato slova nemá místo.) Teď patří klávesy kartě. Když zrovna neupravujete, dělají toto:

| Klávesy | Co dělají |
|---|---|
| <kbd>↑</kbd> <kbd>↓</kbd> <kbd>Page Up</kbd> <kbd>Page Down</kbd> <kbd>Home</kbd> <kbd>End</kbd> | Posouvání |
| <kbd>⌘</kbd><kbd>F</kbd> | Hledání textu v souboru |
| <kbd>⌘</kbd><kbd>C</kbd>, <kbd>⌘</kbd><kbd>A</kbd> | Kopírovat, vybrat vše |
| <kbd>⌥</kbd><kbd>Z</kbd> | Zalamovat dlouhé řádky, nebo ne |
| <kbd>⌘</kbd><kbd>O</kbd> | Otevřít soubor v editoru |
| <kbd>⌥</kbd><kbd>⌘</kbd><kbd>R</kbd> | Zobrazit soubor ve Finderu |
| <kbd>Space</kbd> nebo <kbd>Esc</kbd> | Zavřít kartu (u videa nebo zvuku <kbd>Space</kbd> přehrává a pozastavuje) |
| <kbd>Return</kbd> nebo písmeno | Zavřít kartu a poslat klávesu dál programu |
| <kbd>⌘</kbd><kbd>W</kbd> | Zavřít kartu (ne panel) |

## Otevření jinde

Tlačítka v záhlaví karty záleží na souboru:

- **VS Code** (<kbd>⌘</kbd><kbd>O</kbd>) otevře soubor v editoru, na daném řádku. Tlačítko se tak jmenuje vždy, ale otevře editor vybraný v položce **Editor pro ⌘O** v Nastavení → **Chytré odkazy**.
- **Otevřít v Náhledu** u obrázků a PDF.
- **Otevřít v prohlížeči** u webových stránek.
- **Zobrazit ve Finderu** (<kbd>⌥</kbd><kbd>⌘</kbd><kbd>R</kbd>) u každého souboru a složky: tlačítko s tímto nápisem, nebo kulaté tlačítko se složkou vedle **✕**.
- **✕** kartu zavře.

Na úzké kartě mají tlačítka místo slov symboly. Podržte ukazatel nad tlačítkem a přečtete si, co dělá.

## Úpravy a ukládání

Na rychlou opravu editor nepotřebujete:

1. Klikněte na **Upravit** nebo dvakrát klikněte na řádek. Kurzor přejde na ten řádek.
2. Pište. Tečka vedle názvu souboru znamená neuložené změny.
3. Stiskněte <kbd>⌘</kbd><kbd>S</kbd> nebo klikněte na **Uložit**.

<kbd>⌘</kbd><kbd>Z</kbd> odvolá a <kbd>⇧</kbd><kbd>⌘</kbd><kbd>Z</kbd> zopakuje. Nic se neuloží, dokud nestisknete <kbd>⌘</kbd><kbd>S</kbd>. <kbd>Esc</kbd> úpravy ukončí, a pokud něco není uložené, nejdřív se zeptá.

Soubory nad 12 MB jsou jen ke čtení.

## Když agent soubor změní

Agenti často zapisují do souboru, na který se právě díváte. Karta drží krok:

- **Žádné neuložené změny:** karta sleduje soubor na disku a krátce zvýrazní první změněný řádek (**Aktualizováno · řádek 12**).
- **Neuložené změny:** karta ukáže **Změněno na disku** a nabídne **Načíst znovu**. To načte novou verzi a <kbd>⌘</kbd><kbd>Z</kbd> vám vrátí vaše úpravy, pokud je chcete.
- **Přesto stisknete Uložit:** Zembil novější soubor nepřepíše. Karta ukáže **Neuloženo: na disku je novější verze**. Načtěte soubor znovu a změnu udělejte ještě jednou.
- **Soubor byl smazán nebo přesunut:** karta ukáže **Soubor zmizel**.

Vykreslený Markdown, webová stránka, PDF nebo video po změně ukáže novou verzi a zůstane na stejném místě.

Soubory nad 12 MB se nesledují. Nové řádky uvidíte, když kartu otevřete znovu.

## Zavření karty

- Jakmile má karta klávesy, stiskněte <kbd>Esc</kbd> nebo <kbd>⌘</kbd><kbd>W</kbd>. (Dokud na kartu nekliknete, <kbd>⌘</kbd><kbd>W</kbd> jako obvykle zavře podokno.)
- Klikněte na **✕**.
- Klikněte kamkoli do terminálu mimo kartu. Toto kliknutí jen zavře kartu; program ho nedostane.

Pokud máte neuložené změny, karta se nejdřív zeptá: **Neuložené změny**, s tlačítky **Uložit**, **Zahodit** a **Zrušit**. <kbd>Return</kbd> uloží, <kbd>Esc</kbd> zruší. Totéž se Zembil zeptá, než zavřete podokno nebo panel, ze kterého soubor pochází, a než aplikaci ukončíte.

Skrytím okna karta i vaše úpravy zůstanou. Až okno sjede, jsou zpět a video, které se přehrávalo, je pozastavené.

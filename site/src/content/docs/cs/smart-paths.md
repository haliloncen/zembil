---
title: Chytré cesty a odkazy
description: Otevírejte soubory, složky a odkazy, které se objeví v terminálu, kliknutím s ⌘.
section: terminal
order: 4
---

Příkazy a agenti neustále vypisují názvy souborů, složky a webové adresy. V Zembilu je můžete otevřít přímo tam, kde jsou, pomocí <kbd>⌘</kbd>. Bez <kbd>⌘</kbd> se nic nemění: každé kliknutí a každá klávesa jde jako dřív programu v terminálu.

## Kliknutí s ⌘ na cestu nebo odkaz

Podržte <kbd>⌘</kbd> a najeďte ukazatelem na cestu nebo webovou adresu. Zembil ověří, že soubor nebo složka opravdu existuje, a pak ji označí: podbarvením s podtržením, ukazatel se změní na ruku a malý štítek na konci řádku ukáže celou cestu a to, co kliknutí udělá. Text, který jen vypadá jako cesta, nebo soubor, který neexistuje, zůstane neoznačený.

Klikněte, stále s <kbd>⌘</kbd>:

| Na co kliknete | Co se stane |
|---|---|
| Webový odkaz (http nebo https) | Otevře se v prohlížeči na pozadí, takže zůstanete v terminálu. |
| Obrázek nebo PDF | Otevře se v Náhledu. |
| Složka | Otevře se ve Finderu (můžete to změnit, viz [Složky](#složky)). |
| Jakýkoli jiný soubor | Otevře se na [kartě náhledu](/docs/preview-card/), uvnitř terminálu. |
| Aplikace, program nebo balík projektu jako `.xcodeproj` | Jen se zobrazí ve Finderu, nikdy se nespustí. |
| Odkaz jiného druhu | Zembil se nejdřív zeptá: „Otevřít tento odkaz?“, s adresou a aplikací, která by ho otevřela. |

Webový odkaz se nejdřív zeptá i tehdy, když by vás jeho adresa mohla oklamat: obsahuje uživatelské jméno nebo heslo, jeho název používá podobně vypadající písmena, nebo text, který vidíte, jmenuje jiný web než ten, který otevře.

Odkazy, které mohou spustit kód, například `javascript:` nebo `smb:`, se nikdy neotevřou: štítek řekne „neotevřeno: tento typ odkazu může spustit kód“.

Zembil najde cesty v mnoha podobách: s číslem řádku (`src/app.ts:12:3`), v uvozovkách nebo v Markdownu, rozdělené na dva řádky, adresy `file://` i cesty `a/` a `b/` z výstupu git diff. Relativní cesty hledá od složky, ve které je váš shell, a od složky programu, který v něm běží.

## Otevření souboru v editoru

Podržte <kbd>⌘</kbd> nad souborem a stiskněte <kbd>O</kbd> (<kbd>⌘</kbd><kbd>O</kbd>). Soubor se otevře ve vašem editoru na řádku, který terminál uvedl.

Zembil zná Visual Studio Code, Cursor, Zed, Sublime Text, Nova, BBEdit, Xcode a TextEdit. Použije ten, který jste vybrali v položce **Editor pro ⌘O** v Nastavení → **Chytré odkazy**; když není nainstalovaný, použije první nainstalovaný z tohoto seznamu. TextEdit soubor otevře, ale na řádek nepřejde.

Na odkazu jde <kbd>⌘</kbd><kbd>O</kbd> jako obvykle programu v terminálu.

## Nabídka: kliknutí pravým tlačítkem s ⌘

Podržte <kbd>⌘</kbd> a klikněte pravým tlačítkem na označenou cestu nebo odkaz; otevře se jeho nabídka. Co nabízí, záleží na tom, na co jste klikli:

- **Soubor**: **Rychlý náhled** (karta náhledu), **Otevřít v aplikaci Visual Studio Code na řádku 12** (s názvem vašeho editoru a s řádkem, pokud ho terminál uvedl), **Zobrazit ve Finderu**, **Kopírovat cestu**
- **Složka**: **Rychlý náhled**, **Otevřít ve Finderu**, **Nový panel zde**, **Kopírovat cestu**
- **Obrázek nebo PDF**: **Otevřít v Náhledu**, **Zobrazit ve Finderu**, **Kopírovat cestu**
- **Aplikace**: **Zobrazit ve Finderu**, **Kopírovat cestu**
- **Odkaz**: **Otevřít v prohlížeči**, **Kopírovat odkaz**

Pokud máte vybraný text, je první položkou **Kopírovat**. Volbu vyberete šipkami a <kbd>Return</kbd>, nabídku zavřete klávesou <kbd>Esc</kbd>. Obyčejné kliknutí pravým tlačítkem, bez <kbd>⌘</kbd>, dál ukazuje obvyklou nabídku terminálu.

## Vše na obrazovce: ⌘Y

<kbd>⌘</kbd><kbd>Y</kbd> vypíše u pravého okraje terminálu v části **Na obrazovce** všechny soubory, složky a odkazy na obrazovce. Nejdřív v části **Právě změněno** soubory a složky změněné za posledních 10 minut, pak **Ostatní** a pak **Odkazy**.

- <kbd>↑</kbd> a <kbd>↓</kbd> procházejí seznamem.
- <kbd>Space</kbd> zobrazí nebo skryje náhled vybraného souboru vedle seznamu.
- <kbd>⌥</kbd><kbd>⌘</kbd><kbd>R</kbd> zobrazí vybraný soubor ve Finderu.
- <kbd>Return</kbd> provede hlavní akci: kód a textové soubory se otevřou v editoru, obrázky a PDF v Náhledu, odkazy v prohlížeči a složky a ostatní soubory se zobrazí ve Finderu.
- <kbd>Esc</kbd> nebo další <kbd>⌘</kbd><kbd>Y</kbd> seznam zavře. Zavře ho i napsání písmene a písmeno dostane program.

![Seznam Na obrazovce u pravého okraje terminálu se soubory a odkazy nalezenými na obrazovce](/img/docs/cs/smart-list.webp "Seznam ⌘Y")

## Přes ssh a v jiných programech

Zembil ověřuje cesty na vašem Macu, a proto je opatrný tam, kde mohou patřit jinému počítači:

- **ssh, mosh, et, kubectl, docker, podman, orb a limactl**: označují se jen webové odkazy a štítek jmenuje program, například „ssh · jen odkazy“. Cesty jsou tam na druhém počítači. Totéž platí, když váš shell hlásí, že jeho složka je na jiném počítači.
- **tmux**: označují se jen úplné cesty (`/…` a `~/…`), protože Zembil nepozná, ve které složce podokno tmuxu je.
- **Jiné programy vepředu**, například vim nebo psql: cesty se označí s „místní:“ ve štítku, aby vám připomněly, že byly nalezeny na tomto Macu.

Složky na síťových discích se nikdy neověřují, takže se tam cesty neoznačují. Pomalý disk nikdy nezdrží terminál: Zembil se vzdá hledání, které trvá příliš dlouho.

## Nápovědy při najetí

Když ukazatel chvíli spočine na cestě nebo odkazu bez <kbd>⌘</kbd>, Zembil ji podtrhne přerušovanou čarou. Prvních několikrát ukáže i malý tip, například „Kliknutím s ⌘ zobrazíte náhled · ⌘O otevře v editoru“ nebo „Kliknutím s ⌘ otevřete ve Finderu“. Po prvních pěti tipech jednoho druhu uvidíte nejvýš jeden denně, a jakmile kliknutí s ⌘ na ten druh použijete, jeho tip přestane. Nic jiného se nemění: ukazatel i program se chovají jako dřív.

Kolik toho uvidíte, vyberete v Nastavení → **Chytré odkazy** → **Při najetí**:

- **Vyp.**: žádné nápovědy.
- **Jen čára**: přerušovaná čára, bez tipu.
- **Čára a tip** (výchozí).

## Složky

Nastavení → **Chytré odkazy** → **⌘-klik na složku** určuje, co udělá kliknutí s ⌘ na složku:

- **Otevře ve Finderu** (výchozí): složka se otevře v okně Finderu. Chcete-li složku místo toho vidět na kartě náhledu, klikněte na ni s <kbd>⌥</kbd><kbd>⌘</kbd>.
- **Zobrazí náhled**: obsah složky se zobrazí na [kartě náhledu](/docs/preview-card/), uvnitř terminálu.

Symbolický odkaz na složku, například `/tmp`, se počítá jako složka.

![Část Chytré odkazy v nastavení se zapnutými Chytrými cestami a odkazy, volbou Při najetí, ⌘-klik na složku a Editor pro ⌘O](/img/docs/cs/settings-smart-links.webp "Nastavení → Chytré odkazy")

## Vypnutí

V Nastavení → **Chytré odkazy** vypněte **Chytré cesty a odkazy**. Terminál se pak chová přesně jako bez této funkce: <kbd>⌘</kbd> nic neoznačuje, <kbd>⌘</kbd><kbd>O</kbd> a <kbd>⌘</kbd><kbd>Y</kbd> jdou programu a žádné nápovědy se nezobrazují.

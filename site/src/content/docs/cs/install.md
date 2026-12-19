---
title: Instalace Zembilu
description: Stáhněte Zembil z GitHubu nebo ho nainstalujte přes Homebrew a poprvé ho otevřete.
section: start
order: 1
---

## Co potřebujete

Mac s čipem Apple a se systémem macOS 26 nebo novějším. Zembil je zdarma a open source.

## Stažení obrazu disku

1. Stáhněte `Zembil-<version>.dmg` z [GitHub Releases](https://github.com/haliloncen/zembil/releases/latest).
2. Otevřete ho a v jeho okně přetáhněte Zembil na složku Aplikace.
3. Obraz disku vysuňte.

Zembil je podepsaný certifikátem Developer ID a notarizovaný společností Apple, takže se otevře jako každá jiná aplikace pro Mac. Při prvním otevření se vás macOS může zeptat, jestli chcete otevřít aplikaci staženou z internetu: zvolte **Otevřít**.

## Instalace přes Homebrew

```sh
brew install --cask haliloncen/tap/zembil
```

Homebrew stáhne stejný obraz disku z GitHubu a umístí Zembil do složky Aplikace.

> [!NOTE]
> Zembil se aktualizuje sám, takže ho `brew upgrade` nechá být, pokud nepřidáte `--greedy`. Viz [Aktualizace](/docs/updates/).

## Otevření Zembilu

Otevřete Zembil ze složky Aplikace nebo přes Spotlight. Poprvé sjede okno z horního okraje obrazovky a začne krátká prohlídka: [První spuštění a prohlídka](/docs/first-launch/).

Od té doby okno zobrazíte a skryjete klávesou <kbd>F1</kbd>. Pokud horní řada vaší klávesnice ovládá jas a hlasitost, stiskněte <kbd>fn</kbd><kbd>F1</kbd>, nebo si vyberte jinou klávesu: [Globální klávesa](/docs/global-key/).

Zembil vždy běží jen v jedné kopii. Když ho otevřete znovu, zatímco běží, okno sjede dolů.

## Kde Zembil bydlí

Zembil nemá ikonu v Docku ani okno v přepínači aplikací. Bydlí v řádku nabídek, kde kliknutím na netopýra otevřete rozbalovací okno Zembilu, a ve výřezu, který ukazuje, co dělají vaše panely. Viz [Řádek nabídek](/docs/menu-bar/) a [Výřez a maskoti](/docs/notch/).

## Oprávnění

Zembil nežádá o žádné zvláštní oprávnění. Globální klávesa funguje bez přístupu ke zpřístupnění i ke sledování vstupu a funguje dál, i když má klávesnici pole pro heslo.

Když příkaz, který v Zembilu spustíte, chce přistupovat ke složce Plocha, Dokumenty nebo Stažené soubory, k vyměnitelnému nebo síťovému disku, k místní síti, k mikrofonu nebo kameře, nebo chce ovládat jinou aplikaci, macOS se vás zeptá a uvede přitom Zembil, protože příkaz běží uvnitř něj. V dotazu stojí „Příkaz, který jste spustili v terminálu, chce přistupovat ke…“. Jako v každém terminálu platí vaše odpověď pro všechny příkazy, které v Zembilu spustíte.

## Spuštění po přihlášení

Zembil se po přihlášení sám nespustí, dokud v Nastavení → **Obecné** nezapnete **Otevřít při přihlášení**. Viz [Nastavení](/docs/settings/).

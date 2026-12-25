---
title: Odinstalace
description: Odstraňte Zembil a, pokud chcete, i vše, co si uložil.
section: help
order: 3
---

## Ukončení Zembilu

Klikněte na ikonu Zembilu v řádku nabídek a dole v rozbalovacím okně vyberte **Ukončit**, nebo při otevřeném okně stiskněte <kbd>⌘</kbd><kbd>Q</kbd>. Můžete také kliknout na ikonu pravým tlačítkem nebo s klávesou Control a vybrat **Ukončit Zembil**.

Zembil nemá nabídku aplikace, takže <kbd>⌘</kbd><kbd>Q</kbd> v okně terminálu ho neukončí.

Pokud ve vašich panelech ještě běží příkazy, Zembil se nejdřív zeptá, protože je ukončení zastaví. Zvolte **Přesto ukončit**, nebo **Zrušit**, aby mohly doběhnout.

## Zastavení spouštění po přihlášení

Pokud jste zapnuli **Otevřít při přihlášení**, vypněte ho v Nastavení → **Obecné** dřív, než aplikaci odstraníte. Pokud už aplikace není, otevřete Nastavení systému → Obecné → Položky a rozšíření otevírané po přihlášení a Zembil odstraňte tam. Tlačítko **Otevřít položky po přihlášení…** v nastavení Zembilu otevírá totéž místo.

## Odstranění aplikace

Přetáhněte Zembil ze složky Aplikace do koše.

Pokud jste ho instalovali přes Homebrew, spusťte místo toho:

```sh
brew uninstall --cask zembil
```

V obou případech na vašem Macu zůstane vaše nastavení, index přehledu agentů, vaše uložené účty Claude a vaše panely s textem, který ukazovaly při posledním ukončení, takže je Zembil znovu převezme, pokud ho později nainstalujete. Pokud po sobě nechcete nechat žádné panely ani text, vypněte v Nastavení → **Obecné** volbu **Obnovit panely při otevření Zembilu**, než Zembil naposledy ukončíte.

## Odstranění všeho, co si Zembil uložil

Homebrew umí odstranit i data Zembilu:

```sh
brew uninstall --cask --zap zembil
```

Tím se do koše přesune toto:

| Kde | Co |
|---|---|
| `~/Library/Application Support/Zembil` | Index přehledu agentů, názvy, e-mailové adresy, nastavení a historie vašich uložených účtů Claude (žádná přihlášení) a vaše panely s textem, který ukazovaly při posledním ukončení |
| `~/Library/Preferences/<bundle id>.plist` | Vaše nastavení |
| `~/Library/Caches/<bundle id>` a `~/Library/HTTPStorages/<bundle id>` | Stažené aktualizace a to, co si ukládají kontroly aktualizací |
| `~/Library/Logs/Zembil` | Malý log vašich kliknutí na ikony Zembilu v řádku nabídek (nejvýš dva soubory po 64 KB), který pomáhá při hlášení chyb |

`<bundle id>` je identifikátor Zembilu. Ukáže ho tento příkaz (pokud jste Zembil už přesunuli do koše, napište místo `/Applications/Zembil.app` cestu `~/.Trash/Zembil.app`):

```sh
plutil -extract CFBundleIdentifier raw /Applications/Zembil.app/Contents/Info.plist
```

Pokud jste Homebrew nepoužili, přesuňte stejné složky a soubory do koše sami. Ve Finderu zvolte **Otevřít → Přejít do složky…** a napište cestu.

`--zap` vynechá **vaše uložená přihlášení Claude**. Jsou ve vaší přihlašovací Klíčence, ne v souboru. Pokud je chcete pryč, odstraňte je ručně: viz níže.

## Odstranění uložených přihlášení Claude

Když používáte [účty Claude](/docs/claude-accounts/), Zembil uchovává ve vaší Klíčence kopii přihlášení každého uloženého účtu a navíc kopii každého nalezeného přihlášení, které nepatřilo žádnému uloženému účtu, aby žádné neztratil.

- **Dokud je Zembil ještě nainstalovaný:** v Nastavení → **Účty Claude** klikněte pravým tlačítkem na kartu účtu, vyberte **Odstranit účet** a pak **Odstranit**. Zmizí i jeho kopie v Klíčence.
- **Potom:** otevřete aplikaci Klíčenka (najdete ji přes Spotlight), vyhledejte `works.halil.zembil.accounts` a smažte nalezené položky. Tím se odstraní i kopie přihlášení, která nepatřila žádnému uloženému účtu.

> [!NOTE]
> Odstraněním Zembilu se z Claude Code neodhlásíte. Claude Code zůstane přihlášený k účtu, který použil naposledy.

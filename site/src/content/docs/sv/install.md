---
title: Installera Zembil
description: Hämta Zembil från GitHub eller med Homebrew och öppna det för första gången.
section: start
order: 1
---

<!--
Writer notes (not shown on the page).
Sources in the app repository: docs/v2/updates.md (DMG, Homebrew cask, signing and notarization); preview/packaging/homebrew/zembil.rb; preview/scripts/release.sh.
Checked in the code (v2-pack9): LSMinimumSystemVersion 26.0 and LSUIElement in preview/bundle/Info.plist; the DMG holds the app and a link to
Applications (release.sh); cask auto_updates true; first ordinary launch shows the panel and the tour's welcome (AppController+Tour);
reopening shows the panel (applicationShouldHandleReopen); one copy per user (UpdateKit/OneCopy); global key through RegisterEventHotKey
(no permission); folder and device questions come from the NS…UsageDescription texts in Info.plist.
-->

## Det här behöver du

En Mac med Apple-chip och macOS 26 eller senare. Zembil är gratis och har öppen källkod.

## Hämta skivavbilden

1. Hämta `Zembil-<version>.dmg` från [GitHub Releases](https://github.com/haliloncen/zembil/releases/latest).
2. Öppna den och dra Zembil till mappen Program i fönstret.
3. Mata ut skivavbilden.

Zembil är signerat med ett Developer ID och notariserat av Apple, så det öppnas som vilken annan Mac-app som helst. Första gången du öppnar det kan macOS fråga om du vill öppna en app som hämtats från internet: välj **Öppna**.

## Installera med Homebrew

```sh
brew install --cask haliloncen/tap/zembil
```

Homebrew hämtar samma skivavbild från GitHub och lägger Zembil i Program.

> [!NOTE]
> Zembil uppdaterar sig självt, så `brew upgrade` låter det vara om du inte lägger till `--greedy`. Se [Uppdateringar](/sv/docs/updates/).

## Öppna Zembil

Öppna Zembil från Program eller med Spotlight. Första gången fälls panelen ned från skärmens överkant och en kort rundtur börjar: [Första start och rundturen](/sv/docs/first-launch/).

Därefter trycker du på <kbd>F1</kbd> för att visa och gömma panelen. Om den översta raden på tangentbordet styr ljusstyrka och volym trycker du på <kbd>fn</kbd><kbd>F1</kbd>, eller väljer en annan tangent: [Den globala tangenten](/sv/docs/global-key/).

Bara en kopia av Zembil körs åt gången. Om du öppnar det igen medan det körs fälls panelen ned.

## Var Zembil finns

Zembil har ingen symbol i Dock och inget fönster i appväxlaren. Det finns i menyraden, där ett klick på fladdermusen öppnar Zembils menyradspanel, och i notchen, som visar vad dina flikar gör. Se [Menyraden](/sv/docs/menu-bar/) och [Notchen och maskotarna](/sv/docs/notch/).

## Behörigheter

Zembil ber inte om någon särskild behörighet. Den globala tangenten fungerar utan åtkomst till Hjälpmedel eller Indataövervakning, och den fortsätter att fungera medan ett lösenordsfält har tangentbordet.

När ett kommando som du kör i Zembil vill komma åt mappen Skrivbord, Dokument eller Hämtade filer, en flyttbar skiva eller nätverksskiva, ditt lokala nätverk, mikrofonen, kameran eller styra en annan app, frågar macOS dig och nämner Zembil, eftersom kommandot körs i Zembil. Frågan lyder ”Ett kommando som du körde i terminalen vill komma åt …”. Precis som i alla terminaler gäller ditt svar för alla kommandon som du kör i Zembil.

## Starta vid inloggning

Zembil startar inte av sig självt när du loggar in förrän du slår på **Öppna vid inloggning** i Inställningar → **Allmänt**. Se [Inställningar](/sv/docs/settings/).

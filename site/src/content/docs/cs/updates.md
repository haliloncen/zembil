---
title: Aktualizace
description: Jak Zembil hledá a instaluje aktualizace a jak je zkontrolovat ručně.
section: app
order: 3
---

## Automatické aktualizace

Zembil jednou denně hledá novou verzi. Když nějakou najde, stáhne ji na pozadí a nainstaluje ji, až Zembil příště ukončíte. Nemusíte nic dělat a Zembil se vás neptá, jestli smí kontrolovat.

Každá aktualizace je podepsaná. Zembil ověří podpis dřív, než cokoli rozbalí, a aktualizaci, která nesedí, odmítne. Seznam verzí přichází z `zembil.halil.works`, samotná aktualizace z vydání projektu na GitHubu.

## Když je aktualizace připravená

Když se aktualizace stáhne, výřez to na minutu oznámí: **Zembil 1.0.1 je připraven** a „Nainstaluje se při ukončení.“, se dvěma tlačítky: Když jsou zvuky zapnuté, oznámení přehraje vlastní zvuk, Submarine (viz [Zvuky](/docs/sounds/)).

- **Restartovat** ukončí Zembil, nainstaluje aktualizaci a znovu Zembil otevře.
- **Poznámky k verzi** otevře stránku vydání na GitHubu, kde uvidíte, co se změnilo.

Kliknutím na samotné oznámení otevřete O aplikaci Zembil. Pokud je v tu chvíli okno vysunuté, oznámení počká, až ho schováte. Otevře se v části **O aplikaci** okna nastavení.

Restartovat hned nemusíte. Dokud aplikaci neukončíte, aktualizace čeká na třech místech:

- V rozbalovacím okně Zembilu v řádku nabídek, jako řádek s tlačítkem **Restartovat**.
- V klasické nabídce, kterou otevřete kliknutím na ikonu v řádku nabídek pravým tlačítkem nebo s klávesou Control, jako **Restartovat a nainstalovat Zembil 1.0.1**.
- V okně O aplikaci Zembil, s tlačítkem **Restartovat** a textem „Zembil 1.0.1 se nainstaluje při ukončení“.

![Rozbalovací okno Zembilu v řádku nabídek s řádkem Zembil 1.0.1 je připraven a tlačítkem Restartovat](/img/docs/cs/menu-update.webp "Aktualizace čeká v rozbalovacím okně v řádku nabídek.")

Pokud ve vašich panelech ještě běží příkazy, když zvolíte **Restartovat**, Zembil se nejdřív zeptá: „Stále běží 2 příkazy. Restart kvůli instalaci aktualizace je ukončí.“ Zvolte **Přesto restartovat**, nebo **Zrušit**, aby mohly doběhnout.

Při prvním spuštění nové verze výřez ukáže **Zembil aktualizován** s číslem nové verze.

## Ruční kontrola

Zvolte **Zkontrolovat aktualizace…**. Najdete to na třech místech:

- dole v rozbalovacím okně Zembilu v řádku nabídek;
- v klasické nabídce ikony v řádku nabídek;
- v okně O aplikaci Zembil, pod číslem verze.

Ruční kontrola používá standardní okno aktualizací, které sdílí mnoho aplikací pro Mac: řekne vám, že je Zembil aktuální, nebo ukáže novou verzi s poznámkami a nabídne její instalaci. Když už aktualizace čeká na ukončení, rozbalovací okno v řádku nabídek tuto položku vynechá: její místo zaujme řádek s tlačítkem **Restartovat**.

O aplikaci Zembil vám také řekne, kdy Zembil naposledy kontroloval („Zkontrolováno před 3 min“), nebo že právě kontroluje. O aplikaci otevřete dole v rozbalovacím okně v řádku nabídek, položkou **O aplikaci Zembil** v klasické nabídce nebo tlačítkem **O aplikaci** v postranním panelu okna nastavení.

![O aplikaci Zembil: verze, Zkontrolovat aktualizace… s časem poslední kontroly a vypínač Automaticky stahovat a instalovat](/img/docs/cs/about-updates.webp "O aplikaci Zembil")

## Instalace aktualizací sami

Pokud chcete o čase instalace rozhodovat sami, vypněte v okně O aplikaci Zembil volbu **Automaticky stahovat a instalovat**. Zembil bude dál hledat jednou denně, ale sám nic nestáhne. Když najde novou verzi, výřez ukáže **K dispozici je Zembil 1.0.1** a „Nainstalujte, kdy chcete.“:

- **Zobrazit aktualizaci** otevře okno aktualizací s poznámkami k verzi a tlačítkem pro instalaci.
- **Později** oznámení schová. Rozbalovací okno Zembilu v řádku nabídek si ponechá řádek **K dispozici je Zembil 1.0.1** s tlačítkem **Zobrazit aktualizaci** a klasická nabídka položku stejného názvu, až budete připraveni.

Tento vypínač patří systému aktualizací, ne nastavení Zembilu, takže ho soubor, který uloží **Export** dole v postranním panelu nastavení, neobsahuje.

## Homebrew

Pokud jste Zembil nainstalovali přes Homebrew, aktualizuje se stejně sám, jak je popsáno zde. Proto ho `brew upgrade` nechává být; `brew upgrade --greedy` ho aktualizuje i přes Homebrew. Obě cesty nainstalují stejnou podepsanou aplikaci.

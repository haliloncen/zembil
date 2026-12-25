---
title: Účty Claude
description: Mějte několik účtů Claude, přepínejte mezi nimi a sledujte, kolik z každého limitu zbývá.
section: agents
order: 3
---

Zembil umí uchovávat přihlášení několika účtů Claude a přepínat mezi nimi Claude Code, ručně nebo sám ještě před dosažením limitu využití. Ukazuje, kolik z pětihodinového a týdenního limitu každého účtu je využito, a to v řádku nabídek, ve výřezu a v okně nastavení.

## Zapnutí

Ve výchozím stavu je funkce vypnutá, a dokud je vypnutá, Zembil kvůli ní nečte žádné přihlášení, žádný soubor Claude a nic ze sítě.

Otevřete Nastavení (<kbd>⌘</kbd><kbd>,</kbd>) → **Účty Claude** a zapněte **Přepínání účtů**. Níže, za kartami účtů, je vypínač **Zobrazit v řádku nabídek** (ve výchozím stavu zapnutý), který dá účtům vlastní položku v řádku nabídek.

Po zapnutí se účty objeví na třech místech:

- **Položka v řádku nabídek**: kliknutím na ni otevřete panel účtů.
- **Okno nastavení**: v Nastavení → **Účty Claude**, hned pod **Přepínání účtů**, karta pro každý účet a pod nimi **Uložit aktuální přihlášení** a **Přihlásit další účet**. **Zobrazit v řádku nabídek** a karta **Autopřepínání** následují za kartami účtů; posuňte se k nim dolů. **Zobrazit účty…** v nabídce výřezu otevře tuto část.
- **Výřez**: podržte ukazatel nad ostrůvkem a aktivní účet najdete dole v jeho seznamu. Kliknutím na ten řádek otevřete nabídku se všemi účty, **Autopřepínání**, **Zobrazit účty…** a **Pravidla a pořadí…**.

![Část Účty Claude v okně nastavení: Přepínání účtů, karta pro každý ze tří účtů s tarifem, pětihodinovým a týdenním využitím a V autopřepínání, pak Uložit aktuální přihlášení, Přihlásit další účet, Změnit pořadí… a Zobrazit v řádku nabídek](/img/docs/en/settings-accounts.webp "Nastavení → Účty Claude")

## Přidání účtů

- **Uložit aktuální přihlášení** uloží účet, ke kterému je Claude Code právě přihlášený.
- **Přihlásit další účet** otevře nový panel, který spustí přihlášení Claude Code v samostatné dočasné složce, takže se vašeho současného přihlášení nedotkne. Zembil zabrání tomu, aby se prohlížeč otevřel sám: odkaz, který panel vypíše, otevřete v prohlížeči, kde je přihlášený účet, který chcete. Po dokončení přihlášení Zembil nový účet uloží a dočasnou kopii odstraní.

Pokud je Claude Code přihlášený k účtu, který jste neuložili, panel vám to řekne a nabídne **Uložit**.

Přepínat lze jen přihlášení ke Claude. Pokud Claude Code používá klíč API, Zembil vám to řekne a nechá ho být.

## Přepnutí

Klikněte na **Přepnout** na kartě účtu (v panelu kartu nejdřív otevřete), nebo vyberte účet v nabídce výřezu. Od té chvíle Claude Code používá tento účet.

![Panel účtů: nahoře aktivní účet s využitím, pod ním čtyři účty v pořadí priority, první z nich otevřený s podrobnostmi](/img/docs/cs/accounts-list.webp "Panel účtů")

Přepnutí, ruční i automatické, proběhne okamžitě, i když Claude právě odpovídá. Claude Code si nový účet převezme zhruba do 30 sekund a pokračuje dál, restartovat ho není třeba.

Co přepnutí dělá, krok za krokem:

1. Zembil nejdřív ověří, že se k vybranému účtu dá stále přihlásit: obnoví jeho přihlášení u Anthropicu. Pokud ho Anthropic odmítne, nic se nezmění a účet ukáže **Znovu přihlásit**.
2. Vezme si stejné zámky, jaké Claude Code používá pro své přihlášení, takže oba nikdy nezapisují současně.
3. Uloží aktuální přihlášení do kopie daného účtu ve vaší Klíčence. Uloží i přihlášení, které nepatří žádnému uloženému účtu, takže se nikdy neztratí.
4. Dá přihlášení vybraného účtu tam, kde ho Claude Code uchovává, a v `~/.claude.json` změní jen údaj o účtu. Každý další bajt tohoto souboru zůstane, jak byl.
5. Obojí přečte zpět. Pokud cokoli selže, vrátí staré přihlášení.

Zembil nikdy neobnovuje přihlášení aktivního účtu; to dělá Claude Code sám a dva programy obnovující stejné přihlášení by se navzájem rušily.

Po přepnutí výřez na několik sekund ukáže **Přepnuto na …**. Kliknutím na něj otevřete Nastavení → **Účty Claude**.

> [!NOTE]
> Pokud běží claude-swap, Zembil vůbec nepřepíná a ukáže **Účty spravuje claude-swap**. Chcete-li, aby přepínal Zembil, ukončete claude-swap.

## Přepínání samo od sebe

Zapněte **Autopřepínání** v panelu, na kartě **Autopřepínání** v Nastavení → **Účty Claude** nebo v nabídce výřezu (ve výchozím stavu je vypnuté). Když aktivní účet dosáhne své hranice, Zembil přepne na další účet, který:

- má zapnuté **Použít v autopřepínání** (na kartách v okně nastavení **V autopřepínání**; každý účet ho má na začátku zapnuté),
- je přihlášený a jeho přihlášení nevypršelo,
- má čerstvé měření a
- má zřetelně větší rezervu než aktivní účet.

Pravidla jsou v okně nastavení: Nastavení → **Účty Claude**, na kartě **Autopřepínání**. **Pravidla ›** v panelu účtů je otevře tam. **Pravidla a pořadí…** v nabídce výřezu a **Změnit pořadí…** pod kartami v okně nastavení (u dvou a více účtů) otevřou panel účtů, kde nastavíte i pořadí.

| Pravidlo | Výchozí | Co dělá |
|---|---|---|
| **Hranice 5 hodin** | 90 % | Opustí účet, když jeho využití za 5 hodin dosáhne této hodnoty (50 až 99 %). |
| **Týdenní hranice** | 95 % | Opustí účet, když jeho týdenní využití dosáhne této hodnoty (50 až 99 %). |
| **Další účet** | **Podle priority** | **Podle priority** použije nejvyšší účet v seznamu, který má rezervu. **Největší rezerva** použije účet s největší rezervou. |
| **Vracet se podle priority** | Zapnuto | Když se výše postavený účet obnoví a má zase rezervu, vrátí se na něj. |

V části **Další**:

| Pravidlo | Výchozí | Co dělá |
|---|---|---|
| **Minimální zisk** | 10 bodů | Další účet potřebuje alespoň o tolik bodů větší rezervu (0 až 30). |
| **Pauza mezi přepnutími** | 5 min | Nejméně tak dlouho mezi dvěma automatickými přepnutími, pokud některý účet není na limitu (žádná až 30 minut). |
| **Měření platí** | 20 min | Starší měření se počítá jako neznámé, dokud se účet znovu nezměří (5 až 60 minut). |

Panel vám také řekne, co by se stalo dál, například „Přepnul by na Osobní při 95 % z týdne“. Karta **Autopřepínání** v nastavení říká totéž.

Pár věcí, které stojí za to vědět:

- **Priorita je pořadí v seznamu.** Změníte ji přetažením karty účtu v panelu nahoru nebo dolů.
- **Hranice platí jen pro limity, které účet má.** Některé účty nemají pětihodinový nebo týdenní limit; místo pruhu ukazují **Bez 5hodinového limitu** nebo **Bez týdenního limitu**.
- **Návrat se týká jen automatického přepnutí, a jen s volbou Podle priority.** Když přepnete ručně nebo se v Claude Code sami přihlásíte k jinému účtu, Zembil vás tam nechá.
- **Když jsou všechny účty na limitu**, Zembil zůstane, kde je, a řekne to ve výřezu, i s tím, za jak dlouho bude mít první účet zase rezervu.

### Když účet nejde použít

Než Zembil přepne, ověří přihlášení účtu u Anthropicu, takže autopřepínání nikdy nepřevede Claude Code na přihlášení, které už nefunguje.

- **Přihlášení účtu vypršelo:** Zembil jde rovnou na další vhodný účet a řekne vám to: „Přepnuto na Personal · Work se musí znovu přihlásit“.
- **Ověření selže z jiného důvodu**, například kvůli chybějícímu připojení nebo vytíženému serveru: Zembil zkusí stejný účet po dvou sekundách ještě jednou a pak přejde na další. K přeskočenému účtu se vrátí později: poprvé po 30 sekundách, potom po čím dál delší pauze, nejvýš 10 minut.
- **Přihlášení používaného účtu vyprší nebo přestane fungovat:** Zembil opustí i tento účet a nečeká, až dosáhne své hranice. Když jsou všechny ostatní účty za svou hranicí, vezme z těch, které ještě nejsou na limitu, ten s největší rezervou. Když se sami odhlásíte příkazem `/logout`, Zembil nic nezmění.
- **Žádný jiný účet nejde použít:** Zembil zůstane, kde je, a ukáže **Žádný jiný účet se nepodařilo použít**.

## Jak dlouho přihlášení platí

Přihlášení ke Claude vyprší zhruba 30 dní po tom, co se přihlásíte. Používání Claude Code ho neprodlouží; to udělá jen nové přihlášení ([Anthropic to vysvětluje zde](https://code.claude.com/docs/en/authentication#check-when-a-stored-login-ends)).

Karta každého účtu, v okně nastavení i v panelu účtů, proto říká, jak dlouho ještě jeho přihlášení platí, například **Přihlášení: ještě 24 dnů**. Když na tomto řádku podržíte ukazatel, uvidíte datum. Claude může přihlášení ukončit i o pár dní dřív. Pokud není známo, kdy přihlášení skončí, karta ukáže **Přihlášení: konec neznámý**; datum se objeví po dalším přihlášení.

- **V posledních 3 dnech** se řádek změní ve varování s tlačítkem **Obnovit přihlášení…**. (V seznamu v panelu účtů kartu otevřete, abyste tlačítko viděli.) Otevře nový panel s přihlášením k tomuto účtu, stejně jako **Přihlásit další účet**. Jednou vám to řekne i výřez: **Přihlášení: ještě 3 dny**, s názvem účtu. O účtu, který se nepoužívá a má vypnuté **Použít v autopřepínání**, neřekne nic.
- **Přihlásit se můžete i dřív.** Klikněte pravým tlačítkem na kartu účtu v okně nastavení a vyberte **Obnovit přihlášení…**. Pokud je to právě používaný účet, Zembil nové přihlášení hned předá Claude Code.
- **Když přihlášení vypršelo**, karta ukáže **Přihlášení vypršelo** a nabídne **Znovu přihlásit**. Dokud se nepřihlásíte, na tento účet přepnout nejde.

Když vyprší přihlášení používaného účtu, **Autopřepínání** přejde na účet, jehož přihlášení ještě platí. Pokud ho žádný účet nemůže nahradit, výřez ukáže **Přihlášení vypršelo; jiný účet není k dispozici**. Je-li **Autopřepínání** vypnuté, ukáže **Přihlášení vypršelo; je třeba se znovu přihlásit**.

## Historie

Panel účtů vede historii toho, co se s vašimi účty dělo: po noci, kdy pracovali agenti, uvidíte, co udělalo autopřepínání. Klikněte na hodiny na konci řádku **Pravidla ›** v panelu účtů; **Zpět** nebo <kbd>Esc</kbd> vás vrátí k účtům. Když není uložený žádný účet, jsou hodiny nahoře v panelu.

**Historie** ukazuje, od nejnovějších, pod nadpisy **Dnes**, **Včera** a staršími daty:

- každé přepnutí, **Ručně** nebo **Automaticky**, s důvodem (například „5hodinový limit na 95 %“) a pětihodinovým a týdenním využitím účtů v tu chvíli,
- přepnutí, která selhala, a proč,
- přihlášení změněná mimo Zembil, třeba `/login` v terminálu (**Změněno mimo Zembil**),
- přidané nebo odebrané účty, odmítnutá přihlášení a chvíle, kdy byl každý účet na limitu.

![Stránka Historie v panelu účtů: ruční a automatická přepnutí pod Dnes, Včera a starším dnem, každé s časem, oběma účty, důvodem a využitím v tu chvíli; dole Uchovává se 30 dní, nejvýše 1000 záznamů a Vymazat…](/img/docs/cs/accounts-history.webp "Historie")

Záznamy se uchovávají 30 dní, nejvýše 1000; nejstarší mizí první. Zobrazí se prvních 100 a **Zobrazit starší** přidá dalších 100. **Vymazat…** dole na stránce se zeptá přímo na stránce a pak vymaže celou historii.

## Položka v řádku nabídek

Položka účtů ukazuje postavu v kroužku; rozsvícená část kroužku je využití aktivního účtu. V části **Řádek nabídek ukazuje** v panelu vyberete, co bude vedle ní:

| Volba | Co položka ukazuje |
|---|---|
| **Auto** (výchozí) | Co účet má: obě hodnoty nad sebou, nebo ten jeden limit, který má |
| **5 h** | Pětihodinovou hodnotu |
| **Týden** | Týdenní hodnotu |
| **5 h + týden** | Obě hodnoty nad sebou |
| **Pruhy** | Drobný pruh pro každý limit |
| **Ikona** | Jen ikonu |

**Zobrazit název účtu** dá před hodnoty název aktivního účtu; účet, který jste nikdy nepřejmenovali, tam ukazuje své iniciály. Položka zjantarová, když aktivní účet dosáhne své hranice, a zčervená při 100 % nebo když jeho přihlášení vyprší. V panelu se využití zbarví jantarově 15 bodů před hranicí a korálově na hranici.

![Položka účtů v řádku nabídek ve všech svých podobách](/img/docs/cs/accounts-menubar.webp "Položka v řádku nabídek")

Chcete-li položku skrýt, vypněte v Nastavení → **Účty Claude** volbu **Zobrazit v řádku nabídek**. Všechno zůstane dostupné z výřezu a z okna nastavení. **Řádek nabídek ukazuje** a **Zobrazit název účtu** jsou v té části také.

## Názvy

Na začátku se účet jmenuje podle své e-mailové adresy, podle části před @. Chcete-li mu dát název, který poznáte, klikněte na jeho kartu v panelu nebo v okně nastavení pravým tlačítkem a vyberte **Přejmenovat** (nebo klikněte na tužku vedle e-mailu v otevřené kartě v panelu), nebo dvakrát klikněte na jeho název na kartě v okně nastavení. Napište název a stiskněte <kbd>↩</kbd>. Prázdný název vrátí výchozí.

Chcete-li účet odstranit, klikněte na jeho kartu v Nastavení → **Účty Claude** pravým tlačítkem a vyberte **Odstranit účet** a pak **Odstranit**. Spolu s ním zmizí i jeho kopie ve vaší Klíčence.

## Jak často Zembil čte limity

**Interval měření** v panelu nastavuje, jak často se měří využití aktivního účtu: 3 (výchozí), 5, 10 nebo 15 minut. Anthropic odpovídá jen na zhruba 30 dotazů na využití na účet za hodinu, takže Zembil nikdy nečte častěji než jednou za 3 minuty. **Obnovit** změří znovu, ale ne dřív, než uplyne stejný interval. Účty, které nepoužíváte, se měří méně často, pokud autopřepínání nepotřebuje jejich čerstvé měření.

Když Anthropic odpoví „příliš mnoho požadavků“, Zembil sám počká déle, než se zeptá znovu. Účet, jehož přihlášení vypršelo, ukazuje **Znovu přihlásit** a neměří se, dokud to neuděláte.

## Kde jsou data

- **Přihlášení**: Zembil uchovává své kopie ve vaší přihlašovací Klíčence, jednu vlastní položku pro každý uložený účet, a nikdy ve vlastním souboru.
- **Vše ostatní** (názvy, e-maily, tarify, poslední měření, konec platnosti každého přihlášení, pořadí a stav pravidel) je v `~/Library/Application Support/Zembil/accounts.json`, čitelném jen pro vás. Neobsahuje žádný token ani heslo.
- **Historie** je v `~/Library/Application Support/Zembil/accounts-history.json`, čitelném jen pro vás: názvy účtů, časy, procenta a důvody. Neobsahuje žádný token ani heslo.
- **Soubory nastavení**, které exportujete, nesou vypínač a pravidla, nikdy účty.
- **Síť**: Zembil se ptá Anthropicu na využití a tarif každého uloženého účtu a obnovuje přihlášení uloženého účtu, když ho měří nebo na něj přepíná. Nic jiného.

Více v části [Soukromí](/docs/privacy/).

---
title: Výřez a maskoti
description: Co vám říká ostrůvek ve výřezu, a maskoti, kteří v něm bydlí.
section: look
order: 2
---

## Ostrůvek

Zembil promění výřez vašeho Macu v malý stavový displej, **ostrůvek**. Když je okno skryté, ukazuje, co dělají vaše panely:

- **Běží**: vedle výřezu se točí kroužek. Když program hlásí svůj postup, kroužek se místo toho plní a ostrůvek ukazuje procenta.
- **Čeká**: oranžový otazník. Agent jako Claude Code potřebuje vaše schválení nebo čeká na vaši odpověď.
- **Hotovo**: zelená fajfka, když příkaz nebo agent skončí.
- **Selhalo**: červený křížek, když skončí chybou.

Když příkaz skončí, selže nebo se na něco ptá, pod výřezem se na několik sekund otevře malá karta a řekne, co se stalo. Pak se zase zmenší na značku, dokud výsledek neuvidíte.

![Ostrůvek v různých podobách: malá značka práce, karta žádající o schválení, karta s prošlými testy, seznam tří běžících panelů a tytéž stavy v kapsli v řádku nabídek](/img/docs/cs/island-tools.webp "Ostrůvek, jeho karty a jeho seznam")

Když je okno vysunuté, ostrůvek nic neukazuje: stejné zprávy ukazují panely v okně.

## Kliknutí a najetí

- **Klikněte na ostrůvek** a okno sjede; když na něj kliknete při vysunutém okně, okno vyjede nahoru, stejně jako s globální klávesou. Když ostrůvek ukazuje zprávu, kliknutí otevře okno na příslušném panelu.
- **Klikněte na kartu** nebo na její tlačítko **Otevřít panel** a přejdete rovnou na ten panel a podokno.
- **Podržte ukazatel nad ostrůvkem** a uvidíte seznam všeho, co běží, i s tím, jak dlouho to běží nebo jak daleko to je. Kliknutím na řádek přejdete na jeho panel.

Když jsou zapnuté [účty Claude](/docs/claude-accounts/), řádek dole v seznamu ukazuje aktivní účet a jeho využití. Kliknutím na něj otevřete nabídku účtů.

> [!NOTE]
> Ostrůvek nikdy neodpoví na otázku agenta za vás. Karta čekajícího agenta vás jen přenese na jeho panel, kde odpovíte sami.

## Bez výřezu

Na displeji bez výřezu dá Zembil místo toho doprostřed řádku nabídek malou skleněnou **kapsli**. Ukazuje maskota, co běží (například „Claude Code“ nebo příkaz), téma agenta nebo složku, když je místo, a jak dlouho to běží nebo kolik procent je hotovo. Karty a seznam z ní vyrůstají stejně jako z výřezu.

![Kapsle v řádku nabídek: netopýr, pnpm test běžící 42 minut ve složce web a točící se kroužek](/img/docs/capsules.webp "Kapsle na displeji bez výřezu")

Kapsle se drží blízko středu, aby nezakrývala nabídky aplikace vepředu. Na užším displeji zůstává v kompaktní podobě: maskot a značka. Když není co hlásit, zavře se; na Macu bez jakéhokoli výřezu zůstane malá kapsle jako domov maskota. Pokud ji nechcete, vypněte v Nastavení → **Výřez** volbu **Zobrazit v řádku nabídek bez výřezu**.

Když aplikace na celé obrazovce skryje řádek nabídek, běžící práce se tam neukazuje; otázky a výsledky ale dál přicházejí jako samostatná karta.

Při více displejích bydlí maskot na tom s výřezem. Kapsle na ostatních dostanou jeho tišší kopii, dokud mají co hlásit.

## Maskoti

Vedle výřezu bydlí malé stvoření, i když se nic neděje. Vyberte si ho v Nastavení → **Výřez** → **Maskot**:

- **Netopýr**: maskot z ikony aplikace a výchozí volba. Visí z okraje výřezu, zabalený do křídel.
- **Tekir**: šedá mourovatá kočka, která leží ve výřezu s tlapkami a ocasem přes okraj.
- **Alev**: malý živý plamínek, který hoří tím výš, čím víc je práce.
- **Zembil**: pletený košík, po kterém se aplikace jmenuje, spuštěný na provaze, s očima vykukujícíma přes okraj.
- **Žádný**: bez maskota. Ostrůvek dál ukazuje své značky a karty.

![Netopýr (pod výřezem a vedle něj), Tekir, Alev a Zembil v každé náladě: nečinný, ospalý, spící, zaneprázdněný, čekající, hotový a neúspěšný](/img/docs/mascot-cast.webp "Netopýr, Tekir, Alev a Zembil")

Každý ukazuje zprávy ostrůvku po svém, ale znamení jsou společná, takže náladu přečtete, ať je tam kdokoli:

| Nálada | Znamení | Netopýr | Tekir | Alev | Zembil |
|---|---|---|---|---|---|
| Nečinný | klidný, malý | zabalený, oči přivřené | tlapky přes okraj | nízký plamen | vytažený nahoru |
| Zaneprázdněný | má s čím pracovat | kruhy ozvěny | klubko vlny | tři vysoké jazyky | chleba a pórek v košíku |
| Čeká | **jedna** končetina nahoře, dívá se na vás | jedno křídlo otevřené | jedna tlapka nahoře | jeden jazyk nahoře | spuštěný s kartou |
| Hotovo | **obě** nahoře, směje se | obě křídla | obě tlapky | oba jazyky | směje se, hvězda |
| Selhalo | rozhozený | visí za jednu nohu | rozplácnutý, uši dolů | sfouknutý, kouř | převržený |
| Spí | oči zavřené | zabalený do pláště | hlava dole | žhavý uhlík | víčka zavřená |

Po několika minutách, kdy se nic neděje, maskot zdřímne a pak usne. Jeho oči sledují ukazatel, když se přiblíží, a ukazatel, který chvíli zůstane poblíž, ho probudí. Po kliknutí poskočí a pak otevře okno jako kliknutí na ostrůvek.

Maskot zůstává v klidu, když vaše displeje spí, obrazovka je zamčená nebo aplikace na celé obrazovce skryje řádek nabídek.

### Pod výřezem nebo vedle něj

Netopýr může viset **Pod** výřezem nebo sedět **Vedle** něj, v prostoru vlevo od kamery. Ostatní sedí vždy vedle. Visící netopýr se vytáhne nahoru, když se přiblíží ukazatel nebo se otevře okno, a spustí se zpět, až je cesta volná. Když jsou pod ním tlačítka okna pro zavření, minimalizaci a zvětšení, visí kousek stranou, nebo zůstane nahoře, pokud není místo.

## Hraní s maskotem

Klikněte na maskota pravým tlačítkem (nebo s klávesou Control) a otevře se jeho malá nabídka. U visícího netopýra klikněte pravým tlačítkem na výřez, ze kterého visí.

- **Jít na procházku**: vydá se na krátkou procházku po řádku nabídek a vrátí se.
- **Hrát si**: hned začne hru s vaším ukazatelem.

![Nabídka maskota s položkami Jít na procházku a Hrát si](/img/docs/cs/mascot-menu.webp "Klikněte na maskota pravým tlačítkem.")

Položka se objeví, jen když v tu chvíli může fungovat. Netopýr například nechodí na procházky ani si nehraje, když je okno vysunuté, protože visí tam, kam okno sjíždí. Se zapnutým Omezit pohyb se nabídka neotevře. Pokud nic nevyberete, po několika sekundách se sama zavře.

Maskot dělá tyto věci i sám od sebe:

- **Procházky**: s pohybem **Hravý** každé 4 až 10 minut, s **Normální** jednou za čas (každých 20 až 40 minut), s **Klidný** sám od sebe nikdy. Nikdy v režimu nízké spotřeby nebo s Omezit pohyb a ani tehdy, když prezentujete.
- **Hry**: když držíte ukazatel kolem maskota, nejdřív se dívá, pak ho to začne obtěžovat, schová se a nakonec si s ukazatelem hraje. Když už má dost, minutu či dvě nechá ukazatel na pokoji.

Nic z toho se nedotkne vašeho skutečného ukazatele: Zembil ho nikdy nepohne, neskryje ani nezpomalí. Procházka hned skončí, když má ostrůvek zprávu, otevře se nabídka nebo sjede okno, a procházka, na kterou se vydal sám, skončí i tehdy, když váš ukazatel míří k řádku nabídek.

## Nastavení výřezu

Nastavení → **Výřez**:

![Část Výřez v nastavení](/img/docs/cs/settings-notch.webp "Nastavení → Výřez")

- **Náhled** nahoře ukazuje výřez tak, jak vypadá s vašimi volbami. Vyberte pod ním **Nečinný**, **Běží**, **Čeká**, **Hotovo** nebo **Selhalo** a uvidíte každý stav.
- **Maskot**: Netopýr, Tekir, Alev, Zembil nebo Žádný.
- **Místo**: **Pod** nebo **Vedle** (jen netopýr).
- **Pohyb**: **Klidný**, **Normální** (výchozí) nebo **Hravý**. Jak často se maskot hýbe a chodí na procházky. Při volbě **Žádný** se nezobrazuje.
- **Zobrazit stav, když je okno skryté** (zapnuto): značky, karty a seznam ostrůvku. Když ho vypnete, ostrůvek si ponechá jen maskota.
- **Zobrazit detaily po najetí** (zapnuto): podržením ukazatele nad ostrůvkem otevřete jeho karty a seznam.
- **Zobrazit v řádku nabídek bez výřezu** (zapnuto): kapsle na displejích bez výřezu.
- **Min. doba** (10 s, od 0 do 60): práce kratší než tato doba se na ostrůvku nikdy neukáže. Otázky vždy ano. Při 0 se vše ukáže hned.
- **Zůstane otevřeno** (5 s, od 0 do 15): jak dlouho zůstane karta sama otevřená. Při **Vyp.** se karty samy nikdy neotevřou; uvidíte je najetím nebo kliknutím.

Tlačítko **Zvuky** vpravo dole v náhledu otevře zvuky, které ostrůvek umí přehrát: [Zvuky](/docs/sounds/).

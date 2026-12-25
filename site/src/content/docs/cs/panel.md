---
title: Okno
description: Kde okno sjede, jak je velké a jak ho přesunout a změnit jeho velikost.
section: terminal
order: 1
---

Okno je to, v čem Zembil žije: skleněná tabule, která vyjede z horního okraje obrazovky a nese vaše panely. Pluje nad ostatními okny, na každé ploše (Space), i nad aplikacemi na celé obrazovce.

## Zobrazení a skrytí

- Stiskněte <kbd>F1</kbd> v jakékoli aplikaci. Dalším stisknutím okno skryjete. Jak použít jinou klávesu, najdete v části [Globální klávesa](/docs/global-key/).
- Nebo klikněte na položku Zembilu v řádku nabídek a pak na **Zobrazit Zembil** (při vysunutém okně **Skrýt Zembil**). Kliknutím pravým tlačítkem na položku otevřete klasickou nabídku s položkami **Zobrazit okno** a **Skrýt okno**.

Okno zůstane vysunuté, dokud ho neskryjete. Kliknutí do jiné aplikace ho neskryje a kliknutí vedle okna dostane okno pod ním.

Pokud chcete, aby okno nepřekáželo, když pokračujete jinde, otevřete Nastavení → **Okno** a vyberte, co má udělat **Při přechodu do jiné aplikace**:

- **Nechat otevřené** (vybráno na začátku): okno zůstane, kde je.
- **Nechat viditelný okraj**: okno odjede ke straně obrazovky a zůstane tam z něj úzký proužek. Klikněte na proužek nebo stiskněte <kbd>F1</kbd> a okno se vrátí tak, jak jste ho opustili, a můžete hned psát. Z vašeho terminálu se na proužku nedá nic přečíst. Nad aplikací na celé obrazovce žádný proužek nezůstane.
- **Skrýt**: okno úplně zmizí a <kbd>F1</kbd> ho vrátí tak, jak jste ho opustili.

Kvůli Spotlightu, dotazům na heslo ani vlastním oknům Zembilu okno neuhne a soubor z jiné aplikace do něj můžete přetáhnout i nadále. Když okno skryjete sami, žádný proužek nezůstane.

Zobrazením okna se Zembil nestane aktivní aplikací. Okno si vezme klávesnici, ale aplikace, ve které jste pracovali, zůstane vepředu a ponechá si svůj řádek nabídek.

Když zavřete poslední panel, okno zmizí s ním. Až příště sjede, čeká v něm nový panel.

## Na kterém displeji

Okno sjede na displeji, na kterém je ukazatel. Chcete-li ho přesunout na jiný displej, skryjte ho, přesuňte tam ukazatel a znovu stiskněte <kbd>F1</kbd>.

Velikosti se ukládají jako podíl obrazovky, takže stejné nastavení sedí na obrazovce notebooku i na velkém monitoru.

## Nahoře, Střed nebo Celá

Okno má tři polohy. Každá si pamatuje vlastní velikost.

| Poloha | Kde je | Výchozí velikost |
|---|---|---|
| **Nahoře** | Visí pod řádkem nabídek | Celá šířka, asi dvě třetiny výšky |
| **Střed** | Uprostřed obrazovky | 72 % šířky, 70 % výšky |
| **Celá** | Vyplní obrazovku pod řádkem nabídek | Celá obrazovka |

Polohu přepnete tlačítkem polohy v horní liště okna (jeho popisek je **Poloha a velikost**). Otevřou se tři malé obrazovky: klikněte na jednu nebo mezi nimi přecházejte klávesami <kbd>←</kbd> a <kbd>→</kbd>. <kbd>Return</kbd> nebo <kbd>Esc</kbd> je zavře. Okno se plynule přesune na nové místo.

Polohu můžete vybrat i v Nastavení → **Okno**.

## Ruční přesun a změna velikosti

Okno může stát kdekoli na obrazovce a mít libovolnou velikost. Přesuňte ho nebo potáhněte za okraj a zůstane tak, jak ho necháte, i když ho skryjete nebo Zembil ukončíte. Chcete-li se vrátit, vyberte **Nahoře**, **Střed** nebo **Celá**: okno se vždy přesune na místo dané polohy a dostane její velikost, ať jste ho ručně upravili jakkoli.

- **Přesun**: táhněte za prázdnou část horní lišty vedle panelů nebo těsně pod nimi. Uprostřed obrazovky se okno zachytí, takže se snadno vystředí. Okno široké jako obrazovka se posouvá jen nahoru a dolů a v poloze **Celá** se nemá kam posunout: nejdřív okno zmenšete.
- **Změna velikosti**: táhněte za kterýkoli okraj nebo roh. Malá skleněná kapka ukáže, kde lze chytit. Posouvá se strana, kterou táhnete, protější zůstává na místě. Podržením klávesy <kbd>⌥</kbd> posouváte obě najednou.
- Výška se mění po celých řádcích textu, takže žádný řádek není useknutý napůl. Během změny velikosti údaj ukazuje, kolik sloupců a řádků se vejde.
- Nejmenší okno má v každém směru 28 % obrazovky a nikdy méně než 40 sloupců × 6 řádků. Největší je celá obrazovka pod řádkem nabídek, bez Docku, pokud je stále viditelný.
- Dvojitým kliknutím na horní nebo dolní okraj přepnete na **Celá**. Dalším dvojitým kliknutím vrátíte okno do předchozí podoby.

## Nastavení → Okno

Stiskněte <kbd>⌘</kbd><kbd>,</kbd> a vyberte **Okno**. Všechno se mění hned a vidíte to naživo.

![Část Okno v nastavení: zmenšenina obrazovky s oknem, volba Nahoře, Střed a Celá, posuvníky Šířka, Výška a Rohy, tři pozadí a posuvník Krytí](/img/docs/cs/settings-panel.webp "Nastavení → Okno")

- **Poloha a velikost** je zmenšenina vaší obrazovky s oknem. Vedle popisku vidíte, kolik sloupců a řádků se vejde. Tažením zmenšeného okna přesunete to skutečné, tažením jeho okrajů a rohů změníte velikost.
- **Poloha** přesune okno do polohy **Nahoře**, **Střed** nebo **Celá**. Když okno stojí tam, kam jste ho ručně umístili, není vybraná žádná z nich.
- **Šířka** a **Výška** ukazují velikost v bodech na této obrazovce. Mění také velikost vybrané polohy. Lehce se přichytávají k poloviční velikosti, k plné velikosti a k výchozí velikosti dané polohy.
- **Rohy** nastavují, jak kulaté jsou rohy okna, od 14 do 34 pt (výchozí je 26).
- **Při přechodu do jiné aplikace** (na začátku **Nechat otevřené**): viz [Zobrazení a skrytí](#zobrazení-a-skrytí) výše.

> [!TIP]
> Dvojitým kliknutím na posuvník ho vrátíte na výchozí hodnotu. Kliknutím na číslo vedle něj můžete hodnotu napsat.

## Pozadí a krytí

**Pozadí** určuje, co oknem prosvítá:

- **Sklo**: čiré sklo. Plocha prosvítá.
- **Rozmazané** (výchozí): plocha prosvítá rozmazaně.
- **Neprůhledné**: vlastní barva motivu. Nic neprosvítá.

**Krytí** nastavuje, nakolik pozadí motivu zakrývá sklo nebo rozmazání, od 50 % do 100 % (výchozí je 80 %). Nižší hodnoty propustí víc plochy. S volbou **Neprůhledné** není co nastavovat, takže posuvník zmizí.

**Kontrast textu** říká, jak dobře se text čte s nejnáročnější plochou v pozadí: bílou za tmavým motivem, černou za světlým. Pod 7:1 se objeví výstražná značka. Text zčitelníte zvýšením **Krytí** nebo volbou **Neprůhledné**.

Motiv, písmo a velikost textu najdete v Nastavení → **Vzhled**: viz [Motivy a vzhled](/docs/themes/).

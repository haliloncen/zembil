---
title: Okno
description: Kde okno sjede, jak je velké a jak změnit jeho velikost.
section: terminal
order: 1
---

Okno je to, v čem Zembil žije: skleněná tabule, která vyjede z horního okraje obrazovky a nese vaše panely. Pluje nad ostatními okny, na každé ploše (Space), i nad aplikacemi na celé obrazovce.

## Zobrazení a skrytí

- Stiskněte <kbd>F1</kbd> v jakékoli aplikaci. Dalším stisknutím okno skryjete. Jak použít jinou klávesu, najdete v části [Globální klávesa](/docs/global-key/).
- Nebo klikněte na položku Zembilu v řádku nabídek a pak na **Zobrazit Zembil** (při vysunutém okně **Skrýt Zembil**). Kliknutím pravým tlačítkem na položku otevřete klasickou nabídku s položkami **Zobrazit okno** a **Skrýt okno**.

Okno zůstane vysunuté, dokud ho neskryjete. Kliknutí do jiné aplikace ho neskryje a kliknutí vedle okna dostane okno pod ním.

Zobrazením okna se Zembil nestane aktivní aplikací. Okno si vezme klávesnici, ale aplikace, ve které jste pracovali, zůstane vepředu a ponechá si svůj řádek nabídek.

Když zavřete poslední panel, okno zmizí s ním. Až příště sjede, čeká v něm nový panel.

## Na kterém displeji

Okno sjede na displeji, na kterém je ukazatel. Chcete-li ho přesunout na jiný displej, skryjte ho, přesuňte tam ukazatel a znovu stiskněte <kbd>F1</kbd>.

Velikosti se ukládají jako podíl obrazovky, takže stejné nastavení sedí na obrazovce notebooku i na velkém monitoru.

## Nahoře, Střed nebo Celá

Okno má tři polohy. Každá si pamatuje vlastní velikost a umístění.

| Poloha | Kde je | Výchozí velikost |
|---|---|---|
| **Nahoře** | Visí pod řádkem nabídek | Celá šířka, asi dvě třetiny výšky |
| **Střed** | Uprostřed obrazovky | 72 % šířky, 70 % výšky |
| **Celá** | Vyplní obrazovku pod řádkem nabídek | Celá obrazovka |

Polohu přepnete tlačítkem polohy v horní liště okna (jeho popisek je **Poloha a velikost**). Otevřou se tři malé obrazovky: klikněte na jednu nebo mezi nimi přecházejte klávesami <kbd>←</kbd> a <kbd>→</kbd>. <kbd>Return</kbd> nebo <kbd>Esc</kbd> je zavře. Okno se plynule přesune na nové místo.

Polohu můžete vybrat i v Nastavení → **Okno**.

## Ruční změna velikosti

Najeďte na levý nebo pravý okraj, na dolní okraj nebo na dolní roh. Malá skleněná kapka ukáže, kde lze chytit. Táhněte.

- Posouvá se strana, kterou táhnete, druhá zůstává na místě, takže okno může stát u levého nebo pravého okraje obrazovky. Uprostřed obrazovky se zachytí, takže se snadno vystředí. Podržením klávesy <kbd>⌥</kbd> posouváte obě strany najednou. V poloze **Střed** se horní a dolní okraj pohybují vždy společně.
- Výška se mění po celých řádcích textu, takže žádný řádek není useknutý napůl.
- Během tažení údaj ukazuje, kolik sloupců a řádků se vejde.
- Nejmenší okno má v každém směru 28 % obrazovky a nikdy méně než 40 sloupců × 6 řádků. Největší je celá obrazovka pod řádkem nabídek, bez Docku, pokud je stále viditelný.
- Když potáhnete za dolní okraj polohy **Celá**, stane se z ní **Nahoře** se stejnou šířkou.
- Dvojitým kliknutím na dolní okraj přepnete na **Celá**. Dalším dvojitým kliknutím se vrátíte na **Nahoře**.

## Nastavení → Okno

Stiskněte <kbd>⌘</kbd><kbd>,</kbd> a vyberte **Okno**. Všechno se mění hned a vidíte to naživo.

![Část Okno v nastavení: zmenšenina obrazovky s oknem, volba Nahoře, Střed a Celá, posuvníky Šířka, Výška a Rohy, tři pozadí a posuvník Krytí](/img/docs/cs/settings-panel.webp "Nastavení → Okno")

- **Poloha a velikost** je zmenšenina vaší obrazovky s oknem. Vedle popisku vidíte, kolik sloupců a řádků se vejde. Velikost změníte tažením okrajů zmenšeného okna; tažením okna nahoru nebo dolů ho přesunete mezi polohami **Nahoře**, **Střed** a **Celá**.
- **Poloha** přepíná mezi **Nahoře**, **Střed** a **Celá**.
- **Šířka** a **Výška** ukazují velikost v bodech na této obrazovce. Lehce se přichytávají k poloviční velikosti, k plné velikosti a k výchozí velikosti dané polohy.
- **Rohy** nastavují, jak kulaté jsou rohy okna, od 14 do 34 pt (výchozí je 26).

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

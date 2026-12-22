---
title: Motivy a vzhled
description: Vyberte si jeden ze 40 motivů, písmo a to, jak se budou vaše panely jmenovat.
section: look
order: 1
---

## Výběr motivu

Otevřete nastavení (<kbd>⌘</kbd><kbd>,</kbd>, ozubené kolečko vpravo od řady panelů, nebo **Nastavení** v rozbalovacím okně Zembilu v řádku nabídek) a přejděte do části **Vzhled**. Každý motiv je malý živý terminál; klikněte na jeden a všechny panely ho hned převezmou. Výchozí je Wombat.

![Nastavení → Vzhled: galerie motivů, pod ní písmo, jeho velikost, řádkování a Název panelu](/img/docs/cs/settings-appearance.webp "Nastavení → Vzhled")

Galerie nejdřív ukazuje dvanáct motivů: osm tmavých v části **Tmavé** a čtyři světlé v části **Světlé**. **Další motivy** ukáže všech 40, **Méně motivů** se vrátí ke dvanácti. Pokud jste vybrali motiv z dolní části, ponechá si místo mezi dvanácti, takže svou volbu vždy vidíte.

| | Motivy |
|---|---|
| Tmavé, prvních osm | Wombat, Grafit, Nord, Gruvbox Dark, Tokyo Night, Catppuccin Mocha, Rosé Pine, Dracula |
| Tmavé, v části Další motivy | One Dark, Monokai Pro, GitHub Dark, Solarized Dark, Night Owl, Kanagawa, Everforest, Ayu Dark, Catppuccin Macchiato, Catppuccin Frappé, Rosé Pine Moon, Tokyo Night Storm, Monokai, Ayu Mirage, Material Ocean, SynthWave ’84, Cobalt2, Snazzy, Nightfox, Vesper |
| Světlé, první čtyři | Gün, Kâğıt, Gruvbox Light, Buz |
| Světlé, v části Další motivy | Catppuccin Latte, GitHub Light, One Light, Solarized Light, Rosé Pine Dawn, Tokyo Night Day, Ayu Light, Everforest Light |

Grafit, Gün, Kâğıt a Buz jsou vlastní motivy Zembilu; jejich jména znamenají turecky grafit, den, papír a led. Ostatní mají jména, která jim dali jejich autoři.

## Světlé a tmavé

Motiv určuje víc než barvy terminálu. Se světlým motivem zesvětlá celé okno: řada panelů, nabídky panelů, přehled agentů i karta náhledu. Barva zvýraznění ovládacích prvků je vlastní modrá motivu, takže se s motivem mění také. Výjimkou je rozbalovací okno Zembilu v řádku nabídek: řídí se světlým nebo tmavým vzhledem macOS, stejně jako řádek nabídek. Stejně tak okno nastavení: je světlé nebo tmavé podle nastavení macOS a z motivu přebírá jen barvu zvýraznění ovládacích prvků.

Programy často píšou poznámky na okraj bledou barvou, kterou některé motivy učiní téměř neviditelnou. Zembil takové barvy zesílí právě natolik, abyste je přečetli, a zbytek motivu nechá, jak ho autor nakreslil.

## Písmo

V části **Text** projíždějí písma pod skleněnou lupou, každé napsané vlastními písmeny. Táhněte je, posouvejte, použijte šipky nebo klikněte na kartu; písmo, které se zastaví pod lupou, je to, které používáte. Seznam obsahuje neproporcionální písma nainstalovaná na vašem Macu. Zembil ho načte při prvním otevření nastavení, takže písmo, které nainstalujete později, se objeví, až Zembil ukončíte a znovu otevřete.

| Posuvník | Rozsah | Výchozí |
|---|---|---|
| **Velikost** | 11 až 20 pt | 14 pt |
| **Řádkování** | 1,1 až 1,8násobek velikosti písma | 1,4 |

Táhněte posuvník, nebo klikněte na jeho číslo a napište hodnotu. Dvojitým kliknutím na posuvník se vrátíte k výchozí hodnotě.

## Název panelu

V části **Název panelu** vybíráte, jak se panel jmenuje, když jste ho sami nepojmenovali. Příklad vpravo od popisku ukazuje volbu na panelu, ve kterém běží `claude`.

| Volba | Panel ukazuje |
|---|---|
| **Automaticky** (výchozí) | Téma relace agenta, nebo jiný program, který v něm běží, podle vlastního názvu nebo příkazu; složku, když nic neběží |
| **Složka** | Název složky |
| **Cesta** | Cestu ke složce, zleva zkrácenou, když je málo místa |
| **Program** | Příkaz a složku, například `pnpm dev · web`; jen složku, když nic neběží |

Když by dva panely dostaly stejný název, Zembil přidá část cesty ke složce, aby se daly rozlišit. Název, který panelu dáte sami, má vždy přednost: [Přejmenování panelu](/docs/tabs/#přejmenování-panelu).

## Pozadí a krytí

Kolik plochy okno propouští, se nenastavuje v části **Vzhled**, ale v Nastavení → **Okno**: **Pozadí** (**Sklo**, **Rozmazané** nebo **Neprůhledné**) a **Krytí**, pod nimi **Kontrast textu**. Viz [Pozadí a krytí](/docs/panel/#pozadí-a-krytí).

Světlý motiv nad tmavou plochou, nebo naopak, může ztížit čtení textu, když okno hodně propouští. **Kontrast textu** vás pak varuje.

> [!TIP]
> Pokud v Nastavení systému → Zpřístupnění → Monitor zapnete Omezit průhlednost, okno je neprůhledné bez ohledu na to, co tam vyberete.

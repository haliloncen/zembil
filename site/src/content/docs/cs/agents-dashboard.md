---
title: Přehled agentů
description: "Podívejte se, co vaši agenti udělali: relace, tokeny, modely a projekty, dnes i za delší dobu."
section: agents
order: 2
---

## Otevření přehledu

Stiskněte <kbd>⇧</kbd><kbd>⌘</kbd><kbd>A</kbd> nebo klikněte na tlačítko s grafem vpravo od řady panelů. V rozbalovacím okně Zembilu v řádku nabídek je to dlaždice **Agenti**, v klasické nabídce ikony v řádku nabídek **Zobrazit agenty**; obě zároveň vysunou okno.

Přehled se otevře jako podokno vpravo od panelu, ve kterém jste, podobně jako rozdělení. Přetažením oddělovače mu dáte víc nebo méně místa. Zavřete ho stejnou klávesou nebo tlačítkem, značkou zavření podokna, nebo klávesami <kbd>⌘</kbd><kbd>W</kbd>, když má fokus.

Poprvé Zembil načte všechny soubory relací, které najde, a ukazuje postup („Načítání souborů: 120 z 2 848“). Potom načítá jen to, co se změnilo, a to jen tehdy, když přehled vidíte; jinak nic.

## Karty

Nahoře v přehledu jsou jeho vlastní karty: **Přehled** a potom jedna pro každého agenta, který má relaci za posledních 30 dní nebo právě běží. Zembil zná Claude Code, Codex, OpenCode, Gemini CLI a Cursor. Malá tečka na kartě agenta znamená, že jedna z jeho relací právě běží.

Klikněte na kartu, nebo když má přehled fokus, použijte <kbd>←</kbd> a <kbd>→</kbd> (<kbd>Home</kbd> a <kbd>End</kbd> pro první a poslední). Přehled se otevře na kartě, kterou jste vybrali naposledy.

## Přehled

Karta Přehled sčítá všechny agenty dohromady.

![Karta Přehled v přehledu agentů: součty za dnešek, 30 dní a od začátku, pod nimi agenti vedle sebe](/img/docs/cs/agents-summary.webp "Přehled")

Nahoře tabulka ukazuje vedle sebe **Dnes**, **30 dní** a **Od začátku**: **Tokeny**, **Vstup**, **Výstup**, **Čtení z mezipaměti**, **Zápis do mezipaměti**, **Zásahy mezipaměti**, **Relace**, **Aktivní čas** a **Odhad**, pokud je k dispozici.

V části **Podle agenta** graf skládá tokeny každého dne podle agentů, v barvách agentů, a každý agent má svůj řádek: své tokeny a jejich podíl na celku, své relace, tokeny na relaci, zásahy mezipaměti a svůj odhad. Přepínač vedle nadpisu vybírá, které období řádky porovnávají: **Dnes**, **30 dní** (kde začíná) nebo **Od začátku**. Kliknutím na řádek nebo na **Podrobnosti ›** otevřete kartu toho agenta.

Pod tím jsou relace, které právě běží, u všech agentů, a odhad.

## Jeden agent

Karta agenta ukazuje stejná čísla jen pro tohoto agenta.

![Karta Claude Code v přehledu agentů: dnešní tokeny, zásahy mezipaměti, právě běžící relace a posledních 30 dní](/img/docs/cs/agents-claude.webp "Karta Claude Code")

- Tři dlaždice: **Tokeny dnes** (pod nimi nový vstup a výstup), **Zásahy mezipaměti** (s tím, co se dnes zapsalo do mezipaměti) a **Právě běží** (s počtem dnešních relací).
- Stejná tabulka **Dnes**, **30 dní** a **Od začátku**.
- **Posledních 30 dní**: sloupec pro každý den, dnešní s popiskem **Dnes**, pokud se slovo vejde. Pod ním **Nové** ukazuje ve vlastním měřítku jen nový vstup a výstup, tedy tokeny, které nepřišly z mezipaměti. Tvoří jen malou část celku a v prvním grafu by skoro nebyly vidět.
- **Běžící relace**: každá se svou složkou, tím, před jakou dobou začala, svým modelem a dnešními tokeny.
- **Modely** a **Projekty**: tokeny podle modelu a podle složky projektu.
- **Nejdelší relace**: tři relace za posledních 30 dní s nejdelším aktivním časem. U každé vidíte aktivní čas a jak dlouho trvala od začátku do konce.
- Odhad.

Vaše uložené účty Claude v přehledu nejsou: jejich karty jsou v Nastavení → **Účty Claude**. Viz [Účty Claude](/docs/claude-accounts/).

Karta Cursoru je kratší. Cursor ve svých souborech neukládá počty tokenů, takže to jeho karta uvádí a ukazuje jeho relace, jejich aktivní čas a ty, které právě běží, bez tokenů a bez odhadu.

## Dnes, 30 dní a Od začátku

- **Dnes** je dnešek podle hodin vašeho Macu, od půlnoci.
- **30 dní** je dnešek a 29 dní před ním, tedy dny z grafu.
- **Od začátku** jsou všechny relace v souborech, které Zembil načetl, včetně souborů Claude Code, které už neexistují (viz níže).

Relace se do období počítá, když v něm má odpověď. **Aktivní čas** sčítá u každé relace hodiny, ve kterých její model odpovídal, ale nikdy víc než dobu od první odpovědi relace po poslední. Dva agenti, kteří pracují ve stejné hodině, se počítají jako dvě hodiny.

## Jak se tokeny počítají

Každá odpověď modelu nese čtyři čísla a Zembil je sčítá:

| | Co to je |
|---|---|
| **Vstup** | Co se modelu poslalo nově, ne z mezipaměti |
| **Výstup** | Co model napsal |
| **Zápis do mezipaměti** | Vstup, který model uložil do své mezipaměti pokynů |
| **Čtení z mezipaměti** | Vstup, který model načetl zpět z mezipaměti a který stojí mnohem méně |

**Tokeny** jsou součtem všech čtyř. **Zásahy mezipaměti** jsou podíl veškerého vstupu, který přišel z mezipaměti.

Každá odpověď se počítá jednou. Claude Code zapisuje odpověď do svého souboru jednou za každou její část (text, volání nástroje, další volání nástroje), na každém řádku se stejnými čísly; Zembil počítá odpověď, ne řádky. Řádky, které Claude Code zkopíruje do odvozené relace (fork), se znovu nepočítají, a stejně tak součet, který subagent hlásí zpět svému rodiči, protože se počítá vlastní soubor subagenta. Subagenti a agenti workflow mají vlastní soubory a ty se počítají.

U Codexu, který počítá část z mezipaměti uvnitř vstupu, Zembil tuto část odečte, takže čtyři čísla znamenají totéž u každého agenta.

## Proč se čísla liší od vlastních statistik Claude Code

Karta Stats v příkazu `/usage` Claude Code a přehled v Zembilu počítají různě, a proto se jejich součty shodují jen zřídka. Zembil čte soubory relací na vašem Macu a každou odpověď počítá jednou. Statistiky Claude Code:

- **Počítají každou odpověď několikrát.** Sčítají každý řádek, na který byla odpověď zapsána, jeden za každou část. Tam, kde se to měřilo, vyšlo asi 2,3násobek skutečného počtu odpovědí.
- **Vynechávají agenty workflow.** Zembil je počítá.
- **Ponechávají dny, jejichž soubory už neexistují.** Claude Code maže soubory relací po 30 dnech, pokud nezměníte jeho nastavení `cleanupPeriodDays`, a jejich součty si ponechává ve svých Stats. Zembil si ponechává čísla každého souboru Claude Code, který načetl, takže jeho **Od začátku** se nezmenší, když soubory zmizí. Nedokáže ale spočítat soubory, které byly smazány dřív, než je vůbec načetl, takže dny z doby před instalací Zembilu mohou chybět.

## Odhad

Odhad je to, kolik by tokeny stály podle ceníkových cen API daných modelů, z ceníku s datem uvedeným v poznámce pod ním („Ceníkové ceny API k 3. 11. 2026“). Zápisy do mezipaměti se oceňují 1,25násobkem ceny vstupu, když se uchovávají 5 minut, a dvojnásobkem, když se uchovávají hodinu.

Nejde o váš účet. Předplatné jako Claude Pro nebo Max se účtuje jinak a ceny se mění. Ceník obsahuje jen modely Claude: tokeny jiných modelů se počítají a poznámka uvádí, kolik z nich nemá známou cenu.

## Co Zembil čte

Zembil čte vlastní soubory agentů na jejich obvyklých místech a nic jiného:

| Agent | Soubory |
|---|---|
| Claude Code | `~/.claude/projects` |
| Codex | `~/.codex/sessions` |
| OpenCode | `~/.local/share/opencode` |
| Gemini CLI | `~/.gemini/tmp` |
| Cursor | `~/.cursor/chats` |

Zembil z nich bere jen čísla, časy, názvy modelů, identifikátory relací a názvy složek. Text vašich zpráv nikdy neukládá ani neukazuje a projekt se zobrazuje jen podle názvu své složky. Relace uložené jinde, například profil Claude Code v jiné složce (`CLAUDE_CONFIG_DIR`), se nepočítají.

Svůj index těchto čísel Zembil uchovává v `~/Library/Application Support/Zembil/agents-index.plist`, aby nemusel při každém spuštění načítat všechno znovu. Více v části [Soukromí](/docs/privacy/).

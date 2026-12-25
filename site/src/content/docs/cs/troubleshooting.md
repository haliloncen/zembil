---
title: Řešení potíží a časté dotazy
description: Odpovědi pro chvíle, kdy něco nefunguje, jak čekáte.
section: help
order: 2
---

## F1 nic nedělá

- **Horní řada klávesnice ovládá jas a zvuk.** Na mnoha Macích to tak je. Stiskněte <kbd>fn</kbd><kbd>F1</kbd>, nebo v Nastavení systému → Klávesnice → Klávesové zkratky… → Funkční klávesy zapněte **Používat klávesy F1, F2 atd. jako standardní funkční klávesy**. Když váš Mac potřebuje <kbd>fn</kbd>, Nastavení → **Zkratky** to napíše pod klávesu: „Na tomto Macu ji tiskněte s fn“.
- **Zembil používá F2.** Pokud F1 už měla jiná aplikace, když jste Zembil poprvé otevřeli, Zembil si místo ní vzal F2 a oznámil to: „Zembil používá F2“. Stiskněte <kbd>F2</kbd>, nebo si vyberte jinou klávesu v Nastavení → **Zkratky**.
- **F1 používá i jiná aplikace.** Zembil pak ve výřezu, ve svém rozbalovacím okně v řádku nabídek a v Nastavení → **Zkratky** ukáže „F1 používá jiná aplikace“. F1 může otevřít obě aplikace najednou. Klikněte na **Použít F2** (nabízí se, pokud není obsazená i F2), nebo na **Změnit zkratku…** a stiskněte vlastní klávesu.
- **Systém klávesu odmítl.** Zembil ukáže „Klávesu F1 nelze zaregistrovat“ s číslem chyby. Vyberte jinou klávesu v Nastavení → **Zkratky**.
- **Zembil neběží.** Podívejte se po jeho položce v řádku nabídek. Pokud tam není, otevřete Zembil ze složky Aplikace.

Některé aplikace zachytávají klávesy způsobem, který žádná jiná aplikace nevidí. Pokud F1 stále nic nedělá, vyberte jinou klávesu. Více v části [Globální klávesa](/docs/global-key/).

## Okno sjede na nesprávném displeji

Okno sjede na displeji, na kterém je ukazatel. Skryjte ho, přesuňte ukazatel na požadovaný displej a znovu stiskněte <kbd>F1</kbd>.

## Okno nezmizí, když kliknu jinam

To je záměr: okno zůstane vysunuté, dokud ho neskryjete, abyste mohli sledovat příkaz, zatímco pracujete v jiné aplikaci. Stiskněte znovu <kbd>F1</kbd>, nebo klikněte na **Skrýt Zembil** v rozbalovacím okně v řádku nabídek. Pokud chcete, aby okno uhnulo samo, viz [Zobrazení a skrytí](/docs/panel/#zobrazení-a-skrytí).

Okno zmizí i tehdy, když zavřete jeho poslední panel. Až příště sjede, čeká v něm nový panel.

## Text se na mé ploše špatně čte

Otevřete Nastavení → **Okno**. Zvyšte **Krytí**, nebo nastavte **Pozadí** na **Neprůhledné**. **Kontrast textu** pod nimi ukazuje, jak dobře se text čte; pod 7:1 se objeví výstražná značka. Viz [Okno](/docs/panel/).

## Výřez nic neukazuje

- **Okno je vysunuté.** Ostrůvek ukazuje, co dělají vaše panely, když je okno skryté. Když je okno vysunuté, ukazují to místo něj panely.
- **Stav je vypnutý.** Zapněte **Zobrazit stav, když je okno skryté** v Nastavení → **Výřez**.
- **Příkaz byl krátký.** Příkazy kratší než **Min. doba** (výchozí je 10 sekund) se do výřezu nikdy nedostanou. Snižte ji v Nastavení → **Výřez**, až na 0.
- **Karty jsou vypnuté.** Když je **Zůstane otevřeno** nastaveno na **Vyp.**, žádná karta se sama neotevře: výsledek se na chvíli ukáže pár slovy vedle výřezu. Více uvidíte, když ukážete na ostrůvek.
- **Váš displej nemá výřez.** Zembil místo toho ukazuje malou kapsli v řádku nabídek, pokud je zapnuté **Zobrazit v řádku nabídek bez výřezu**.

Více v části [Výřez a maskoti](/docs/notch/).

## Agent není rozpoznán

Zembil zná agenty uvedené v části [Claude Code a další agenti](/docs/ai-agents/). Pozná je podle příkazu, který jste napsali, podle programu, který v panelu běží, a podle názvu okna, který agent nastaví. Některé věci agenta skryjí:

- **Spouští ho váš skript.** Zembil vidí skript, ne agenta. Pořád ho ale může poznat podle názvu okna, který agent nastaví, a Claude Code podle jeho vlastních hlášení.
- **Běží uvnitř tmux nebo screen, nebo na jiném počítači přes ssh.** Zembil v panelu vidí tmux, screen nebo ssh, takže agent nemusí být rozpoznán.
- **Není v seznamu.** Zembil stejně ukáže, kdy jeho příkaz začne, jak dlouho běží a jak skončí.

Pokud panel agenta ukazuje, ale nikdy se nepřepne na **čeká**: někteří agenti se ptají jen zazvoněním terminálového zvonku nebo uvnitř své vlastní obrazovky a takové otázky Zembil přečíst nedokáže.

## Čísla v přehledu vypadají špatně

Součet tokenů v [přehledu agentů](/docs/agents-dashboard/) Zembilu se obvykle liší od Stats v příkazu `/usage` Claude Code. Obojí je správně, jen o něčem jiném:

- **Claude Code počítá odpověď víckrát.** Jeho soubory mají pro každou část odpovědi (kus textu, volání nástroje) jeden řádek a každý řádek opakuje čísla odpovědi. Jeho Stats sčítají každý řádek: podle našich měření asi 2,3násobek skutečných odpovědí. Zembil počítá každou odpověď jednou.
- **Claude Code vynechává agenty workflow.** Zembil počítá i agenty, které spouštějí workflow.
- **Claude Code maže staré přepisy, pokud jste to nezměnili, po 30 dnech, ale jeho Stats si ponechávají jejich součty.** Zembil počítá, co najde v souborech na vašem Macu. Ponechá si čísla souborů, které Claude Code později smaže, ale dny smazané dřív, než je Zembil poprvé načetl, v jeho **Od začátku** nejsou.

Ještě dvě věci:

- Cena je odhad podle ceníkových cen API. Předplatné se nebere v úvahu.
- Cursor neukládá na disk žádné počty tokenů, takže Zembil u něj ukazuje jen relace a aktivní čas.

## Zembil se po přihlášení neotevře

- Zkontrolujte, že je v Nastavení → **Obecné** zapnuté **Otevřít při přihlášení**.
- Pokud se tam píše **Čeká na vaše schválení v Nastavení systému.**, klikněte na **Otevřít položky po přihlášení…** a Zembil tam povolte.
- Po přihlášení se Zembil spustí potichu: žádné okno nesjede, jen se v řádku nabídek objeví jeho položka. Okno vysunete klávesou <kbd>F1</kbd>.
- macOS otevře tu kopii Zembilu, ve které jste vypínač zapnuli. Pokud teď používáte jinou kopii, vypněte a znovu zapněte vypínač v ní.

Více v části [Nastavení](/docs/settings/).

## Aktualizace se nenainstaluje

Zembil jednou denně hledá novou verzi, stáhne ji na pozadí a nainstaluje ji, až Zembil ukončíte. Aktualizace tedy čeká, dokud aplikaci neukončíte:

- Výřez ukáže „Zembil 1.0.1 je připraven“ (s číslem nové verze). Kliknutím na **Restartovat** ji nainstalujete hned. Pokud běží příkazy, Zembil se nejdřív zeptá, protože je restart zastaví.
- Když je okno vysunuté, ostrůvek je skrytý; oznámení přijde, až okno schováte. Aktualizaci ukazuje i rozbalovací okno Zembilu v řádku nabídek, s tlačítkem **Restartovat**.
- Pokud je vypnuté **Automaticky stahovat a instalovat** (v části **O aplikaci**), výřez ukáže „K dispozici je Zembil 1.0.1“ s tlačítky **Zobrazit aktualizaci** a **Později**.

Ručně zkontrolujete kliknutím na **Zkontrolovat aktualizace…** v rozbalovacím okně Zembilu v řádku nabídek nebo v části **O aplikaci**.

Pokud jste Zembil nainstalovali přes Homebrew, aktualizuje se stejně sám. `brew upgrade` ho nechává být. Více v části [Aktualizace](/docs/updates/).

## Je Zembil zdarma?

Ano. Zembil je open source pod licencí Apache 2.0. Na jméno Zembil, ikonu a maskoty se licence nevztahuje.

## Proč není v Mac App Storu?

Terminál musí spouštět váš skutečný shell, a to sandbox App Storu nedovolí. Zembil proto přichází z GitHubu, podepsaný certifikátem Developer ID a notarizovaný společností Apple, takže se otevře jako každá jiná aplikace pro Mac.

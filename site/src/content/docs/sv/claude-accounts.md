---
title: Claude-konton
description: Ha flera Claude-konton, växla mellan dem och se hur mycket som är kvar av varje gräns.
section: agents
order: 3
---

<!--
Writer notes (not shown on the page).
Sources in the app repository: docs/v2/accounts.md; preview/Sources/AccountKit; preview/Sources/AccountViewKit; preview/Sources/accounts-demo/main.swift.
Pictures: settings-accounts, accounts-list, accounts-history, accounts-menubar (how to make them: site/PICTURES.md).
Note on accounts-settings (feat/acct-settings, 2026-12-19): the account cards moved from the agents dashboard's Claude Code tab to the
settings window's Claude accounts section, right under Account switching; the agents dashboard shows no accounts any more. The old
`accounts-demo cards` picture (accounts-settings) matched no place in the app and is gone; settings-accounts (`settings-demo
--window-pictures`, <code>-dark-7-accounts) shows the section at the window's first size with the cards on top.
Checked against the code: SettingsModel (claudeAccounts off, accountsMenuBar on), AccountSettings (autoSwitch off, readEvery
180 s, choices 180/300/600/900), AutoSwitchRules (90 / 95 in 50-99, gain 10 in 0-30, pause 5 min in 0-30 min, readings 20 min
in 5-60 min, priority, return on), Account.inRotation (on), AccountViewKitStrings (every label), AccountMenu (rows, Auto-switch,
Show accounts…, Rules and order…), AppController+Accounts (Show accounts… and a click on the notch's accounts notice open Settings → Claude accounts),
AccountsSectionView .settingsWindow (Change order… from two accounts, opens the accounts panel), PanelListCard (right-click Rename,
empty name = default), AccountCardView (the settings window's cards: double-click rename, right-click Rename and Remove Account),
accounts.md (switch transaction, immediate even during a turn, sign-in in a scratch folder, claude-swap, accounts.json),
How long a login lasts: AccountViewKit/LoginLine.swift, AccountsLink.islandNotice, AccountMenu.rows; AccountKit Account.loginTime (soon = 3 days), AutoSwitchPolicy, AccountService (sayLoginEnds, finishSignIn);
the 30 days and "using Claude Code does not extend it": code.claude.com/docs/en/authentication and accounts.md, "The end of a login".
-->

Zembil kan spara inloggningarna för flera Claude-konton och växla Claude Code mellan dem, manuellt eller av sig självt innan en användningsgräns nås. Det visar hur mycket av varje kontos 5-timmars- och veckogräns som är använt, i menyraden, i notchen och i inställningsfönstret.

## Slå på funktionen

Den är av som standard, och så länge den är av läser Zembil ingen inloggning, ingen Claude-fil och ingenting från nätverket för den.

Öppna Inställningar (<kbd>⌘</kbd><kbd>,</kbd>) → **Claude-konton** och slå på **Kontobyte**. Längre ner, efter kontokorten, ger reglaget **Visa i menyraden** (på som standard) kontona ett eget objekt i menyraden.

När funktionen är på visas kontona på tre ställen:

- **Objektet i menyraden**: klicka på det för att få kontopanelen.
- **Inställningsfönstret**: i Inställningar → **Claude-konton**, direkt under **Kontobyte**, ett kort för varje konto, med **Spara aktuell inloggning** och **Logga in på ett annat konto** under dem. **Visa i menyraden** och kortet **Autobyte** kommer efter korten; rulla nedåt för att se dem. **Visa konton…** i notchens meny öppnar det här avsnittet.
- **Notchen**: vila pekaren på ön så står det aktiva kontot längst ned i dess lista. Klicka på den raden för att få en meny med alla konton, **Autobyte**, **Visa konton…** och **Regler och ordning…**.

![Avsnittet Claude-konton i inställningsfönstret: Kontobyte, ett kort för vart och ett av tre konton med plan, användning för 5 timmar och vecka och I autobyte, sedan Spara aktuell inloggning, Logga in på ett annat konto, Ändra ordning… och Visa i menyraden](/img/docs/en/settings-accounts.webp "Inställningar → Claude-konton")

## Lägg till konton

- **Spara aktuell inloggning** sparar kontot som Claude Code är inloggat på just nu.
- **Logga in på ett annat konto** öppnar en ny flik som kör Claude Codes inloggning i en separat, tillfällig mapp, så att din nuvarande inloggning inte rörs. Zembil hindrar webbläsaren från att öppnas av sig själv: öppna länken som fliken skriver ut i den webbläsare där kontot du vill använda är inloggat. När inloggningen är klar sparar Zembil det nya kontot och tar bort den tillfälliga kopian.

Om Claude Code är inloggat på ett konto som du inte har sparat säger panelen det och erbjuder **Spara**.

Bara Claude-inloggningar kan bytas. Om Claude Code använder en API-nyckel säger Zembil det och låter den vara.

## Byt konto

Klicka på **Byt** på ett kontos kort (i panelen öppnar du kortet först), eller välj kontot i notchens meny. Från och med då använder Claude Code det kontot.

![Kontopanelen: det aktiva kontot högst upp med sin användning, sedan fyra konton i prioritetsordning, det första öppet med sina detaljer](/img/docs/sv/accounts-list.webp "Kontopanelen")

Ett byte, för hand eller automatiskt, sker direkt, även medan Claude svarar. Claude Code tar upp det nya kontot inom cirka 30 sekunder och fortsätter; du behöver inte starta om.

Så här går ett byte till, steg för steg:

1. Zembil kontrollerar först att det valda kontot fortfarande kan logga in, genom att förnya dess inloggning hos Anthropic. Om Anthropic nekar den ändras ingenting, och kontot visar **Logga in igen**.
2. Det tar samma lås som Claude Code använder för sin inloggning, så att de två aldrig skriver samtidigt.
3. Det sparar den aktuella inloggningen i kontots kopia i din nyckelring. En inloggning som inte hör till något sparat konto sparas också, den går aldrig förlorad.
4. Det lägger det valda kontots inloggning där Claude Code förvarar den och ändrar bara kontoposten i `~/.claude.json`. Varje annan byte i filen förblir som den var.
5. Det läser tillbaka båda. Om något misslyckas lägger det tillbaka den gamla inloggningen.

Zembil förnyar aldrig det aktiva kontots inloggning; det gör Claude Code själv, och två program som förnyar samma inloggning skulle ta ut varandra.

Efter ett byte säger notchen **Bytte till …** i några sekunder. Klicka på det för att öppna Inställningar → **Claude-konton**.

> [!NOTE]
> Om claude-swap körs byter Zembil inte alls och säger **claude-swap hanterar konton**. Avsluta claude-swap så att Zembil kan byta.

## Byt av sig självt

Slå på **Autobyte** i panelen, på kortet **Autobyte** i Inställningar → **Claude-konton** eller i notchens meny (det är av som standard). När det aktiva kontot når sin gräns byter Zembil till nästa konto som:

- har **Använd i autobyte** på (**I autobyte** på korten i inställningsfönstret; alla konton börjar med det påslaget),
- är inloggat, med en inloggning som inte har gått ut,
- har en färsk avläsning och
- har tydligt mer utrymme kvar än det aktiva kontot.

Reglerna finns i inställningsfönstret: Inställningar → **Claude-konton**, på kortet **Autobyte**. **Regler ›** i kontopanelen öppnar dem där. **Regler och ordning…** i notchens meny och **Ändra ordning…** under korten i inställningsfönstret (med två konton eller fler) öppnar kontopanelen, där du också ställer in ordningen.

| Regel | Standard | Det här gör den |
|---|---|---|
| **5-timmarsgräns** | 90 % | Lämnar ett konto när dess 5-timmarsanvändning når detta (50 till 99 %). |
| **Veckogräns** | 95 % | Lämnar ett konto när dess veckoanvändning når detta (50 till 99 %). |
| **Nästa konto** | **Efter prioritet** | **Efter prioritet** tar det högsta kontot i listan som har utrymme. **Mest utrymme** tar kontot med mest utrymme kvar. |
| **Gå tillbaka till prioritet** | På | När ett högre konto återställs och har utrymme igen går det tillbaka dit. |

Under **Mer**:

| Regel | Standard | Det här gör den |
|---|---|---|
| **Minsta vinst** | 10 poäng | Nästa konto behöver minst så här många poäng mer utrymme (0 till 30). |
| **Paus mellan byten** | 5 min | Minst så här lång tid mellan två automatiska byten, utom när ett konto är vid sin gräns (ingen till 30 minuter). |
| **Avläsningar gäller** | 20 min | En äldre avläsning räknas som okänd tills kontot läses av igen (5 till 60 minuter). |

Panelen berättar också vad som skulle hända härnäst, till exempel ”Skulle byta till Privat vid 95% av veckan”. Kortet **Autobyte** i inställningarna säger samma sak.

Några saker som är bra att veta:

- **Prioriteten är listans ordning.** Dra ett kontokort uppåt eller nedåt i panelen för att ändra den.
- **En gräns gäller bara de begränsningar ett konto har.** Vissa konton har ingen 5-timmarsgräns eller ingen veckogräns; de visar **Ingen 5-timmarsgräns** eller **Ingen veckogräns** i stället för en stapel.
- **Att gå tillbaka följer bara ett automatiskt byte, och bara med Efter prioritet.** När du har bytt för hand, eller själv loggat in på ett annat konto i Claude Code, låter Zembil dig stanna där.
- **När alla konton har nått sin gräns** stannar Zembil där det är och säger det i notchen, med hur lång tid det är kvar tills det första kontot har utrymme igen.

### När ett konto inte går att använda

Före varje byte kontrollerar Zembil kontots inloggning hos Anthropic, så att autobytet aldrig flyttar Claude Code till en inloggning som har slutat fungera.

- **Kontots inloggning har gått ut:** Zembil går direkt vidare till nästa konto som passar och talar om det för dig: ”Bytte till Personal · Work måste logga in igen”.
- **Kontrollen misslyckas av någon annan orsak**, till exempel att anslutningen saknas eller att servern är överbelastad: Zembil försöker en gång till med samma konto efter två sekunder och går sedan vidare till nästa. Det återkommer till kontot senare, först efter 30 sekunder och som mest efter 10 minuter.
- **Det aktiva kontots inloggning går ut eller slutar fungera:** Zembil lämnar det kontot också, utan att vänta tills det når en gräns. Om alla andra konton är över sin gräns tar det kontot med mest utrymme kvar som ännu inte har nått 100 %. Om du själv loggar ut med `/logout` ändrar Zembil ingenting.
- **Inget annat konto går att använda:** Zembil stannar där det är och säger **Inget annat konto kunde användas**.

## Hur länge en inloggning gäller

En Claude-inloggning går ut ungefär 30 dagar efter att du loggade in. Att använda Claude Code förlänger den inte; det gör bara en ny inloggning ([Anthropic förklarar det här](https://code.claude.com/docs/en/authentication#check-when-a-stored-login-ends)).

Därför visar varje kontos kort, både i inställningsfönstret och i kontopanelen, hur länge inloggningen fortfarande gäller, till exempel **Inloggning: 24 dygn kvar**. Vila pekaren på raden för att se datumet. Claude kan avsluta inloggningen några dagar tidigare än så. Om det inte framgår när en inloggning går ut säger kortet **Inloggning: okänt slutdatum**; datumet visas efter nästa inloggning.

- **De sista 3 dagarna** blir raden en varning med knappen **Förnya inloggning…**. (I panelens lista öppnar du kortet för att se knappen.) Den öppnar en ny flik med inloggningen för just det kontot, precis som **Logga in på ett annat konto**. Notchen säger också till, en gång: **Inloggning: 3 dygn kvar**, med kontots namn. Den säger inget om ett konto som inte är aktivt och har **Använd i autobyte** avstängt.
- **Du kan också logga in tidigare.** Högerklicka på kontots kort i inställningsfönstret och välj **Förnya inloggning…**. Om det är det aktiva kontot ger Zembil genast den nya inloggningen till Claude Code.
- **När en inloggning har gått ut** säger kortet **Inloggningen har gått ut** och visar **Logga in igen**. Du kan inte byta till det kontot förrän du har loggat in.

När det aktiva kontots inloggning går ut byter **Autobyte** till ett konto vars inloggning fortfarande gäller. Om inget konto kan ta över säger notchen **Inloggningen gick ut; inget annat konto ledigt**. Om **Autobyte** är av säger den **Inloggningen gick ut; måste logga in igen**.

## Historik

Kontopanelen för en historik över vad som har hänt med dina konton: efter en natt med agenter i arbete ser du vad autobytet gjorde. Klicka på klockan i slutet av raden **Regler ›** i kontopanelen; **Tillbaka** eller <kbd>Esc</kbd> tar dig tillbaka till kontona. Om inget konto är sparat sitter klockan högst upp i panelen.

**Historik** visar, nyast först, under **I dag**, **I går** och tidigare datum:

- varje byte, **Manuellt** eller **Automatiskt**, med orsaken (till exempel ”5-timmarsgräns vid 95 %”) och kontonas 5-timmars- och veckoanvändning i det ögonblicket,
- byten som misslyckades, och varför,
- inloggningar som ändrats utanför Zembil, som `/login` i en terminal (**Ändrat utanför Zembil**),
- konton som lagts till eller tagits bort, nekade inloggningar och tillfällena då alla konton låg vid sin gräns.

![Sidan Historik i kontopanelen: manuella och automatiska byten under I dag, I går och en tidigare dag, vart och ett med tid, de två kontona, orsaken och användningen i det ögonblicket; längst ner Sparas i 30 dagar, högst 1000 poster och Rensa…](/img/docs/sv/accounts-history.webp "Historik")

Posterna sparas i 30 dagar, högst 1000; de äldsta försvinner först. De första 100 visas, och **Visa äldre** lägger till 100 till. **Rensa…** längst ner på sidan frågar på själva sidan och rensar sedan hela historiken.

## Objektet i menyraden

Kontoobjektet visar en person i en ring; den tända delen av ringen är det aktiva kontots användning. Under **Menyraden visar** i panelen väljer du vad som visas bredvid:

| Val | Det här visar objektet |
|---|---|
| **Auto** (standard) | Det som kontot har: båda siffrorna staplade, eller den enda gräns det har |
| **5 h** | 5-timmarssiffran |
| **Vecka** | Veckosiffran |
| **5 h + vecka** | Båda siffrorna, staplade |
| **Staplar** | En liten stapel för varje gräns |
| **Symbol** | Bara symbolen |

**Visa kontonamn** sätter det aktiva kontots namn före siffrorna; ett konto som du aldrig har bytt namn på visar sina initialer där. Objektet blir bärnstensfärgat när det aktiva kontot når sin gräns och rött vid 100 % eller när dess inloggning har gått ut. I panelen blir användningen bärnstensfärgad inom 15 poäng från gränsen och korallröd vid gränsen.

![Kontoobjektet i menyraden i vart och ett av sina utseenden](/img/docs/sv/accounts-menubar.webp "Objektet i menyraden")

Om du vill dölja objektet stänger du av **Visa i menyraden** i Inställningar → **Claude-konton**. Allt går fortfarande att nå från notchen och inställningsfönstret. **Menyraden visar** och **Visa kontonamn** finns också i det avsnittet.

## Namn

Från början får ett konto namn efter sin e-postadress, delen före @. Om du vill ge ett konto ett namn som du känner igen högerklickar du på dess kort i panelen eller i inställningsfönstret och väljer **Byt namn** (eller klickar på pennan bredvid e-postadressen i ett öppet kort i panelen), eller dubbelklickar på dess namn på ett kort i inställningsfönstret. Skriv namnet och tryck på <kbd>↩</kbd>. Ett tomt namn går tillbaka till standardnamnet.

Om du vill ta bort ett konto högerklickar du på dess kort i Inställningar → **Claude-konton** och väljer **Ta bort konto** och sedan **Ta bort**. Dess kopia i din nyckelring tas också bort.

## Hur ofta Zembil läser av gränserna

**Avläsningsintervall** i panelen anger hur ofta det aktiva kontots användning läses av: 3 (standard), 5, 10 eller 15 minuter. Anthropic svarar bara på ungefär 30 användningsförfrågningar per konto och timme, så Zembil läser aldrig av oftare än var 3:e minut. **Uppdatera** läser av igen, men inte tidigare än samma intervall. Konton som du inte använder läses av mer sällan, om inte autobyte behöver en färsk avläsning av dem.

Om Anthropic svarar ”för många förfrågningar” väntar Zembil längre av sig självt innan det frågar igen. Ett konto vars inloggning har gått ut visar **Logga in igen** och läses inte av förrän du gör det.

## Var uppgifterna finns

- **Inloggningar**: Zembil sparar sina kopior i din inloggningsnyckelring, ett eget objekt per sparat konto, och aldrig i en egen fil.
- **Allt annat** (namn, e-postadresser, planer, de senaste avläsningarna, när varje inloggning går ut, ordningen och reglernas läge) finns i `~/Library/Application Support/Zembil/accounts.json`, som bara du kan läsa. Den innehåller inga token eller lösenord.
- **Historiken** finns i `~/Library/Application Support/Zembil/accounts-history.json`, som bara du kan läsa: kontonamn, tider, procent och orsaker. Den innehåller inga token eller lösenord.
- **Inställningsfiler** som du exporterar innehåller reglaget för av/på och reglerna, aldrig kontona.
- **Nätverk**: Zembil frågar Anthropic efter varje sparat kontos användning och plan, och förnyar ett sparat kontos inloggning när det läser av eller byter till det. Inget annat.

Mer i [Integritet](/sv/docs/privacy/).

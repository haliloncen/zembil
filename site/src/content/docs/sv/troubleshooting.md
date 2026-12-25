---
title: Felsökning och vanliga frågor
description: Svar när något inte fungerar som du väntar dig.
section: help
order: 2
---

<!--
Writer notes (not shown on the page).
Sources in the app repository: docs/v2/hotkey.md; docs/v2/updates.md; docs/v2/agents.md; docs/v2/accounts.md; docs/v2/settings.md (login item); site: src/i18n/messages/en.json (faq).
-->

## F1 gör ingenting

- **Den översta raden på tangentbordet styr ljusstyrka och ljud.** På många Mac-datorer gör den det. Tryck på <kbd>fn</kbd><kbd>F1</kbd>, eller slå på **Använd F1, F2 osv. som vanliga funktionstangenter** i Systeminställningar → Tangentbord → Kortkommandon… → Funktionstangenter. När din Mac kräver <kbd>fn</kbd> står det under tangenten i Inställningar → **Kortkommandon**: ”Tryck med fn på den här Macen”.
- **Zembil använder F2.** Om en annan app redan hade F1 när du först öppnade Zembil tog Zembil F2 i stället och sa det: ”Zembil använder F2”. Tryck på <kbd>F2</kbd>, eller välj en annan tangent i Inställningar → **Kortkommandon**.
- **En annan app använder också F1.** Zembil säger då ”F1 används av en annan app” i notchen, i menyradspanelen och i Inställningar → **Kortkommandon**. F1 kan öppna båda apparna samtidigt. Klicka på **Använd F2** (erbjuds om inte F2 också är upptagen) eller på **Ändra kortkommando…** för att trycka på en egen tangent.
- **Systemet vägrade tangenten.** Zembil säger ”F1 kunde inte registreras” med ett felnummer. Välj en annan tangent i Inställningar → **Kortkommandon**.
- **Zembil körs inte.** Leta efter dess objekt i menyraden. Om det inte finns där öppnar du Zembil från mappen Program.

Vissa appar fångar tangenter på sätt som ingen annan app kan se. Om F1 fortfarande inte gör något väljer du en annan tangent. Mer i [Den globala tangenten](/sv/docs/global-key/).

## Panelen fälls ned på fel skärm

Panelen fälls ned på den skärm där pekaren är. Göm den, flytta pekaren till skärmen du vill ha och tryck på <kbd>F1</kbd> igen.

## Panelen försvinner inte när jag klickar någon annanstans

Det är meningen: panelen förblir nedfälld tills du gömmer den, så att du kan hålla koll på ett kommando medan du arbetar i en annan app. Tryck på <kbd>F1</kbd> igen eller klicka på **Göm Zembil** i menyradspanelen. Om du hellre vill att panelen flyttar sig undan av sig själv, se [Visa och göm](/sv/docs/panel/#visa-och-göm).

Panelen försvinner också när du stänger dess sista flik. En ny flik väntar nästa gång den fälls ned.

## Texten är svår att läsa mot mitt skrivbord

Öppna Inställningar → **Panel**. Höj **Opacitet** eller ställ in **Bakgrund** på **Ogenomskinlig**. **Textkontrast** under dem visar hur läsbar texten är; under 7:1 får den en varningssymbol. Se [Panelen](/sv/docs/panel/).

## Notchen visar ingenting

- **Panelen är nedfälld.** Ön visar vad dina flikar gör medan panelen är gömd. Medan panelen är nedfälld visar flikarna det i stället.
- **Statusen är avstängd.** Slå på **Visa status när panelen är gömd** i Inställningar → **Notch**.
- **Kommandot var kort.** Kommandon som är kortare än **Minsta tid** (10 sekunder från början) når aldrig notchen. Sänk den i Inställningar → **Notch**, ända ned till 0.
- **Korten är avstängda.** När **Förblir öppen** är **Av** öppnas inget kort av sig självt: resultatet visas med några ord bredvid notchen en stund. Peka på ön för att se mer.
- **Din skärm har ingen notch.** Zembil visar i stället en liten kapsel i menyraden, så länge **Visa i menyraden utan notch** är på.

Mer i [Notchen och maskotarna](/sv/docs/notch/).

## En agent känns inte igen

Zembil känner till agenterna som listas i [Claude Code och andra agenter](/sv/docs/ai-agents/). Det känner igen dem utifrån kommandot du skrev, programmet som körs i fliken och fönstertiteln som agenten sätter. Vissa saker döljer en agent:

- **Ett eget skript startar den.** Zembil ser skriptet, inte agenten. Det kan fortfarande känna igen den på fönstertiteln som agenten sätter, och Claude Code på dess egna rapporter.
- **Den körs i tmux eller screen, eller på en annan dator via ssh.** Zembil ser tmux, screen eller ssh i fliken, så agenten kanske inte känns igen.
- **Den finns inte med i listan.** Zembil visar ändå när dess kommando startar, hur länge det körs och hur det slutar.

Om fliken visar agenten men aldrig växlar till **väntar**: vissa agenter frågar bara genom att ringa i terminalklockan eller inne på sin egen skärm, och Zembil kan inte läsa de frågorna.

## Siffrorna i översikten ser fel ut

Tokensumman i Zembils [agentöversikt](/sv/docs/agents-dashboard/) skiljer sig oftast från Stats i Claude Codes `/usage`. Båda har rätt om olika saker:

- **Claude Code räknar ett svar mer än en gång.** Dess filer innehåller en rad för varje del av ett svar (lite text, ett verktygsanrop), och varje rad upprepar svarets tal. Dess Stats summerar varje rad: i våra mätningar ungefär 2,3 gånger de verkliga svaren. Zembil räknar varje svar en gång.
- **Claude Code utelämnar arbetsflödesagenter.** Zembil räknar även de agenter som arbetsflöden startar.
- **Claude Code raderar gamla transkript, efter 30 dagar om du inte har ändrat det, men dess Stats behåller deras summor.** Zembil räknar det som finns i filerna på din Mac. Det behåller siffrorna från filer som Claude Code raderar senare, men dagar som raderades innan Zembil först läste dem finns inte med i dess **Totalt**.

Två saker till att känna till:

- Kostnaden är en uppskattning enligt API:ets listpriser. Abonnemang räknas inte med.
- Cursor sparar inga tokenantal på disken, så Zembil visar bara dess sessioner och aktiva tid.

## Zembil öppnas inte vid inloggning

- Kontrollera att **Öppna vid inloggning** är på i Inställningar → **Allmänt**.
- Om det står **Väntar på ditt godkännande i Systeminställningar.** klickar du på **Öppna Inloggningsobjekt…** och tillåter Zembil där.
- Vid inloggning startar Zembil i tysthet: ingen panel fälls ned, bara dess objekt visas i menyraden. Tryck på <kbd>F1</kbd> för att fälla ned panelen.
- macOS öppnar den kopia av Zembil där du slog på reglaget. Om du nu använder en annan kopia slår du av och på reglaget igen i den.

Mer i [Inställningar](/sv/docs/settings/).

## Uppdateringen installeras inte

Zembil letar efter en ny version en gång om dagen, hämtar den i bakgrunden och installerar den när du avslutar Zembil. Uppdateringen väntar alltså tills du avslutar:

- Notchen säger ”Zembil 1.0.1 är klar” (med den nya versionens nummer). Klicka på **Starta om nu** för att installera den direkt. Om kommandon körs frågar Zembil först, eftersom en omstart stoppar dem.
- Medan panelen är nedfälld är ön gömd; meddelandet kommer när du gömmer panelen. Zembils menyradspanel visar också uppdateringen, med **Starta om nu**.
- Om **Hämta och installera automatiskt** är av (under **Om**) säger notchen ”Zembil 1.0.1 finns” med **Visa uppdatering** och **Senare**.

Om du vill söka själv klickar du på **Sök efter uppdateringar…** i Zembils menyradspanel eller under **Om**.

Om du installerade Zembil med Homebrew uppdaterar det sig fortfarande självt. `brew upgrade` låter det vara. Mer i [Uppdateringar](/sv/docs/updates/).

## Är Zembil gratis?

Ja. Zembil har öppen källkod under licensen Apache 2.0. Namnet Zembil, symbolen och maskotarna omfattas inte av licensen.

## Varför finns det inte i Mac App Store?

En terminal måste starta ditt riktiga skal, och App Stores sandlåda tillåter inte det. Zembil kommer i stället från GitHub, signerat med ett Developer ID och notariserat av Apple, så det öppnas som vilken annan Mac-app som helst.

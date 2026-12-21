---
title: Notchen och maskotarna
description: Vad ön i notchen berättar för dig, och maskotarna som bor där.
section: look
order: 2
---

<!--
Writer notes (not shown on the page).
Sources in the app repository: docs/v2/mascot.md; docs/v2/capsule.md; docs/v2/busy.md; docs/v2/bat.md; docs/v2/flame.md; docs/v2/zembil.md; docs/v2/play.md; docs/v2/stroll.md; preview/Sources/NotchKit; preview/Sources/SettingsKit (Notch section).
Pictures: mascot-cast, island-tools, capsules, mascot-menu, settings-notch (how to make them: site/PICTURES.md).
Checked against the code: NotchSection.swift (rows and order), SettingsModel (defaults: status on, hover on, capsule on,
minimum 10 s in 0-60, stays open 5 s in 0-15 with 0 = Off, place Below, motion Normal), Settings.swift (mascot defaults to
the bat), MascotKind.offered/title, MascotPerch.canHangBelow (bat only), NotchIsland (isPanelOpen draws nothing,
showsStatus off keeps only the mascot, minimumSeconds, cardSeconds, answersEnabled = false so no Yes/No), NotchKitStrings
(Open Tab, Take a Stroll, Play), AppController.setUpIsland (.open(nil) toggles the panel), stroll.md (Playful 4-10 min,
Normal 20-40 min, Calm never on its own; none with Reduce Motion or Low Power Mode), play.md (menu rows only when they
would work, none with Reduce Motion, closes after 8 s), capsule.md (810 pt rule, compact form, full screen).
-->

## Ön

Zembil gör om din Macs notch till en liten statusskärm, **ön**. Medan panelen är gömd visar den vad dina flikar gör:

- **Körs**: en ring snurrar bredvid notchen. När programmet rapporterar sina framsteg fylls ringen i stället, och ön visar procenttalet.
- **Väntar**: ett orange frågetecken. En agent som Claude Code behöver ditt godkännande eller väntar på ditt svar.
- **Klar**: en grön bock när ett kommando eller en agent blir klar.
- **Misslyckades**: ett rött kryss när det slutar med ett fel.

När ett kommando blir klart, misslyckas eller frågar något öppnas ett litet kort under notchen i några sekunder och berättar vad som hände. Sedan krymper det tillbaka till märket tills du har sett resultatet.

![Ön i sina former: ett litet arbetsmärke, ett kort som ber om godkännande, ett kort för godkända tester, listan med tre aktiva flikar och samma lägen i kapseln i menyraden](/img/docs/sv/island-tools.webp "Ön, dess kort och dess lista")

Medan panelen är nedfälld visar ön ingenting: flikarna i panelen visar samma nyheter.

## Klicka och hovra

- **Klicka på ön** så fälls panelen ned; klicka igen medan panelen är nedfälld så fälls den upp, precis som med den globala tangenten. När ön visar nyheter öppnar klicket panelen på den fliken.
- **Klicka på ett kort** eller på knappen **Öppna flik** på det för att gå direkt till den fliken och rutan.
- **Vila pekaren på ön** för att se listan över allt som körs, med hur länge var och en har körts eller hur långt den har kommit. Klicka på en rad för att gå till dess flik.

När [Claude-konton](/sv/docs/claude-accounts/) är på visar en rad längst ned i listan det aktiva kontot och dess användning. Klicka på den för att få kontomenyn.

> [!NOTE]
> Ön svarar aldrig på en agents fråga åt dig. Kortet för en väntande agent tar dig bara till dess flik, där du svarar själv.

## Utan notch

På en skärm utan notch lägger Zembil i stället en liten **kapsel** av glas mitt i menyraden. Den visar maskoten, vad som körs (till exempel ”Claude Code” eller kommandot), agentens ämne eller mappen när det finns plats och hur länge det har körts eller procenttalet. Kort och listan växer ut ur den precis som ur notchen.

![En kapsel i menyraden: fladdermusen, pnpm test som har körts i mappen web i 42 minuter och den snurrande ringen](/img/docs/capsules.webp "Kapseln på en skärm utan notch")

Kapseln håller sig nära mitten så att den inte täcker menyerna i appen framför. På en smalare skärm behåller den sin kompakta form: maskoten och märket. När det inte finns något att rapportera stängs den; på en Mac helt utan notch ligger en liten kapsel kvar som maskotens hem. Om du hellre vill slippa den stänger du av **Visa i menyraden utan notch** i Inställningar → **Notch**.

Medan en app i helskärm döljer menyraden visas inget pågående arbete där; frågor och resultat kommer fortfarande som egna kort.

Med flera skärmar bor maskoten på den som har notch. Kapslarna på de andra får en lugnare kopia av den medan de har något att rapportera.

## Maskotarna

En liten varelse bor bredvid notchen, även när ingenting händer. Välj en i Inställningar → **Notch** → **Maskot**:

- **Fladdermus**: maskoten från appsymbolen, och standardvalet. Den hänger från notchens kant, inlindad i sina vingar.
- **Tekir**: en grå tabbykatt som ligger i notchen med tassar och svans över kanten.
- **Alev**: en liten levande låga som brinner högre ju mer det finns att göra.
- **Zembil**: den flätade korgen som appen är uppkallad efter, nedsänkt i ett rep, med ögon som kikar över kanten.
- **Ingen**: ingen maskot. Ön visar fortfarande sina märken och kort.

![Fladdermus (under och bredvid notchen), Tekir, Alev och Zembil i varje humör: inaktiv, dåsig, sovande, upptagen, väntande, klar och misslyckad](/img/docs/mascot-cast.webp "Fladdermus, Tekir, Alev och Zembil")

Var och en visar öns nyheter på sitt eget sätt, men tecknen är gemensamma, så du kan läsa av humöret oavsett vem som är där:

| Humör | Tecken | Fladdermus | Tekir | Alev | Zembil |
|---|---|---|---|---|---|
| Inaktiv | lugn, liten | inlindad, halvslutna ögon | tassarna över kanten | en låg låga | uppdragen |
| Upptagen | något att arbeta med | ekoringar | ett garnnystan | tre höga tungor | bröd och purjolök i korgen |
| Väntar | **en** lem upp, tittar på dig | en vinge öppen | en tass upp | en tunga upp | nedsänkt med ett kort |
| Klar | **båda** upp, skrattar | båda vingarna | båda tassarna | båda tungorna | skrattar, en stjärna |
| Misslyckades | ur form | hänger i en fot | platt, öronen nere | utblåst, rök | vält |
| Sover | slutna ögon | inlindad i sin mantel | huvudet nere | en glöd | stängda lock |

Efter några minuter utan att något händer slumrar maskoten till, och sedan somnar den. Dess ögon följer pekaren när den kommer nära, och en pekare som stannar i närheten en stund väcker den. Ett klick får den att hoppa, och öppnar sedan panelen som ett klick på ön.

Maskoten står stilla medan dina skärmar vilar, skärmen är låst eller en app i helskärm döljer menyraden.

### Under eller bredvid notchen

Fladdermusen kan hänga **Under** notchen eller sitta **Bredvid** den, i utrymmet till vänster om kameran. De andra sitter alltid bredvid. En hängande fladdermus åker upp när pekaren kommer nära eller panelen öppnas, och kommer ned igen när vägen är fri. När ett fönsters knappar för att stänga, minimera och zooma ligger under den hänger den lite åt sidan, eller stannar uppe om det inte finns plats.

## Lek med en maskot

Högerklicka (eller Control-klicka) på maskoten för att få dess lilla meny. För den hängande fladdermusen högerklickar du på notchen som den hänger från.

- **Ta en promenad**: den går en kort promenad längs menyraden och kommer tillbaka.
- **Leka**: den börjar genast leka med din pekare.

![Maskotens meny med Ta en promenad och Leka](/img/docs/sv/mascot-menu.webp "Högerklicka på en maskot.")

Ett alternativ visas bara när det kan fungera just då. Till exempel promenerar eller leker fladdermusen inte medan panelen är nedfälld, eftersom den hänger där panelen fälls ned. Med Minska rörelse på öppnas inte menyn. Den stängs av sig själv efter några sekunder om du inte väljer något.

Maskoten gör också de här sakerna på egen hand:

- **Promenerar**: med rörelsen **Lekfull** var 4:e till 10:e minut, med **Normal** då och då (var 20:e till 40:e minut), med **Lugn** aldrig av sig själv. Aldrig i strömsparläge eller med Minska rörelse, och inte medan du presenterar.
- **Leker**: om du håller pekaren runt maskoten tittar den först, blir sedan störd, gömmer sig och leker till slut med pekaren. När den har fått nog lämnar den pekaren i fred en minut eller två.

Inget av detta rör din riktiga pekare: Zembil flyttar, gömmer eller saktar aldrig ned den. En promenad slutar direkt när ön har nyheter, en meny öppnas eller panelen fälls ned, och en promenad som den tog på egen hand slutar också när din pekare går mot menyraden.

## Inställningar för notchen

Inställningar → **Notch**:

![Avsnittet Notch i inställningarna](/img/docs/sv/settings-notch.webp "Inställningar → Notch")

- **Förhandsvisningen** högst upp visar notchen som den ser ut med dina val. Välj **Inaktiv**, **Körs**, **Väntar**, **Klar** eller **Misslyckades** under den för att se varje läge.
- **Maskot**: Fladdermus, Tekir, Alev, Zembil eller Ingen.
- **Plats**: **Under** eller **Bredvid** (bara fladdermusen).
- **Rörelse**: **Lugn**, **Normal** (standard) eller **Lekfull**. Hur ofta maskoten rör sig och promenerar. Visas inte med **Ingen**.
- **Visa status när panelen är gömd** (på): öns märken, kort och lista. Stäng av det så behåller ön bara maskoten.
- **Visa detaljer vid hovring** (på): när du vilar pekaren på ön öppnas dess kort och listan.
- **Visa i menyraden utan notch** (på): kapseln på skärmar utan notch.
- **Minsta tid** (10 s, från 0 till 60): arbete som är kortare än så visas aldrig på ön. Frågor visas alltid. Vid 0 visas allt direkt.
- **Förblir öppen** (5 s, från 0 till 15): hur länge ett kort förblir öppet av sig självt. Vid **Av** öppnas korten aldrig av sig själva; hovra eller klicka för att se dem.

Knappen **Ljud** nere till höger i förhandsvisningen öppnar ljuden som ön kan spela: [Ljud](/sv/docs/sounds/).

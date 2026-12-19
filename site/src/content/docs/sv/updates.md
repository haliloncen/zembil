---
title: Uppdateringar
description: Hur Zembil söker efter uppdateringar, installerar dem och hur du söker själv.
section: app
order: 3
---

<!--
Writer notes (not shown on the page).
Sources in the app repository: docs/v2/updates.md; docs/v2/about.md; preview/Sources/UpdateKit; preview/Sources/AboutKit.
Pictures: menu-update, about-updates (how to make them: site/PICTURES.md).
Checked in the code (v2-pack9): Sparkle 2 with SUEnableAutomaticChecks, a one-day interval and SUAutomaticallyUpdate on (bundle.sh writes them),
so no first-run question; feed https://zembil.halil.works/appcast.xml, archives on GitHub Releases, EdDSA-signed; a scheduled find or a
finished download is a notice on the island (UpdateCoordinator.noticeSeconds = 60), never a window; "Check for Updates…" uses Sparkle's
own window; the menu bar panel row, the classic menu item "Restart to Install Zembil 1.0.1", About's "Restart Now"; restart and quit ask
first when commands run (AppController+Updates.confirmStoppingCommands); "Download and install automatically" is Sparkle's own setting,
so the settings file and its transfer do not carry it; agent and test runs get no updater at all.
-->

## Automatiska uppdateringar

Zembil letar efter en ny version en gång om dagen. När det finns en hämtar det den i bakgrunden och installerar den nästa gång du avslutar Zembil. Du behöver inte göra något, och Zembil frågar inte om det får söka.

Varje uppdatering är signerad. Zembil kontrollerar signaturen innan det packar upp något och vägrar en uppdatering som inte stämmer. Listan över versioner kommer från `zembil.halil.works`, själva uppdateringen från projektets versioner på GitHub.

## När en uppdatering är klar

När en uppdatering har hämtats säger notchen det i en minut: **Zembil 1.0.1 är klar** och ”Installeras när du avslutar.”, med två knappar: När ljuden är på spelar aviseringen ett eget ljud, Submarine (se [Ljud](/docs/sounds/)).

- **Starta om nu** avslutar Zembil, installerar uppdateringen och öppnar Zembil igen.
- **Versionsinformation** öppnar versionens sida på GitHub, så att du kan se vad som har ändrats.

Klicka på själva meddelandet för att öppna Om Zembil. Om panelen är nedfälld just då väntar meddelandet tills du har fällt upp den. Det öppnas i avsnittet **Om** i inställningsfönstret.

Du behöver inte starta om nu. Tills du avslutar väntar uppdateringen på tre ställen:

- I Zembils menyradspanel, som en rad med **Starta om nu**.
- I den klassiska menyn, som öppnas när du högerklickar eller Control-klickar på symbolen i menyraden, som **Starta om och installera Zembil 1.0.1**.
- I Om Zembil, med **Starta om nu** och ”Zembil 1.0.1 installeras när du avslutar”.

![Zembils menyradspanel med raden Zembil 1.0.1 är klar och dess knapp Starta om nu](/img/docs/sv/menu-update.webp "En uppdatering väntar i menyradspanelen.")

Om kommandon fortfarande körs i dina flikar när du väljer **Starta om nu** frågar Zembil först: ”2 kommandon körs fortfarande. En omstart för att installera uppdateringen stoppar dem.” Välj **Starta om ändå**, eller **Avbryt** för att låta dem bli klara.

Första gången den nya versionen startar säger notchen **Zembil uppdaterad**, med det nya versionsnumret.

## Sök själv

Välj **Sök efter uppdateringar…**. Det finns på tre ställen:

- längst ned i Zembils menyradspanel;
- i den klassiska menyn för symbolen i menyraden;
- i Om Zembil, under versionsnumret.

En manuell sökning använder det vanliga uppdateringsfönstret som många Mac-appar delar: det säger att Zembil är uppdaterat, eller visar den nya versionen med versionsinformationen och erbjuder att installera den. Medan en uppdatering redan väntar på att du ska avsluta visar menyradspanelen inte det alternativet: raden med **Starta om nu** tar dess plats.

Om Zembil visar också när Zembil senast sökte (”Sökte för 3 min sedan”) eller att det söker just nu. Öppna Om från foten av menyradspanelen, från **Om Zembil** i den klassiska menyn eller från **Om** i sidofältet i inställningsfönstret.

![Om Zembil: versionen, Sök efter uppdateringar… med tiden för den senaste sökningen och reglaget Hämta och installera automatiskt](/img/docs/sv/about-updates.webp "Om Zembil")

## Installera uppdateringar själv

Stäng av **Hämta och installera automatiskt** i Om Zembil om du hellre vill välja när du installerar. Zembil söker fortfarande en gång om dagen, men hämtar ingenting av sig självt. När det hittar en version säger notchen **Zembil 1.0.1 finns** och ”Installera när du vill.”:

- **Visa uppdatering** öppnar uppdateringsfönstret med versionsinformationen och installationsknappen.
- **Senare** stänger meddelandet. Zembils menyradspanel behåller en rad **Zembil 1.0.1 finns** med **Visa uppdatering**, och den klassiska menyn ett alternativ med samma namn, för när du är redo.

Det här reglaget hör till uppdateringssystemet, inte till Zembils inställningar, så filen som **Exportera** längst ned i inställningarnas sidofält sparar innehåller det inte.

## Homebrew

Om du installerade Zembil med Homebrew uppdaterar det sig fortfarande självt som beskrivs här. Därför låter `brew upgrade` det vara; `brew upgrade --greedy` uppdaterar det även via Homebrew. Båda sätten installerar samma signerade app.

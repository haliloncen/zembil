---
title: Ljud
description: Korta ljud när en agent behöver dig eller ett långt kommando blir klart, och hur du ändrar eller stänger av dem.
section: look
order: 3
---

<!--
Writer notes (not shown on the page).
Sources in the app repository: docs/v2/sounds.md; preview/Sources/SoundKit (SoundEvent, SoundRouter, SoundCatalog);
preview/Sources/SettingsKit/Sections/SoundsPage.swift; SettingsKitStrings (Sounds); ZembilMenuKit (speaker).
Pictures: settings-sounds (how to make them: site/PICTURES.md).
-->

Zembil kan spela ett kort ljud när något händer i en flik som du inte tittar på: en agent frågar dig något, ett långt bygge blir klart, en testkörning misslyckas. Varje ljud hör till en nyhet som [notchen](/sv/docs/notch/) också visar, så du kan titta bort från skärmen och ändå veta när det är dags att komma tillbaka.

## När Zembil spelar ett ljud

| Händelse | När | Ljud |
|---|---|---|
| **Väntar på dig** | En agent ber om godkännande eller svar | Glass |
| **Agent klar** | En agent avslutar sin tur | Hero |
| **Långt kommando klart** | Ett kommando som pågick minst notchens **Minsta tid** (10 sekunder som standard) slutar väl | Bottle |
| **Fel** | Ett sådant långt kommando, eller en agent, slutar med fel | Basso |
| **Terminalklocka** | Ett program ringer eller skickar en notis | Tink |
| **Konto bytt** | [Claude-konton](/sv/docs/claude-accounts/) bytte av sig själva | Purr, av som standard |

Alla är macOS egna korta ljud. **Konto bytt** visas bara medan Claude-konton är på, och det spelas bara för ett byte som Zembil gjorde av sig självt (vid en gräns, eller tillbaka till ett konto högre upp i din ordning), aldrig för ett byte som du gjorde. När en uppdatering är klar spelar dess avisering i notchen ett eget ljud, Submarine, så länge **Spela ljud** är på. Den har ingen rad i listan, och när du stänger av ljuden tystnar den också.

## Ett ögonblick, ett ljud

Zembil håller ljuden lugna:

- **Bara där du inte tittar.** Om fliken ligger framför dig förblir det tyst. Att titta betyder: panelen är nedfälld och har tangentbordet, fliken är den som visas och du är på dess senaste rad, inte bakåtrullad.
- **Ett ljud för en skur.** Nyheter som kommer inom en halv sekund spelar ett ljud, det viktigaste: **Väntar på dig**, sedan **Fel**, **Agent klar**, **Långt kommando klart**, **Konto bytt** och **Terminalklocka**. Sex byggen som blir klara samtidigt ger ett ljud.
- **Inga upprepningar.** Samma nyhet från samma flik inom 5 sekunder spelas en gång. Ljuden ligger minst 1,2 sekunder isär, och samma händelse spelas högst en gång var 4:e sekund. När en andra agent frågar strax efter den första hör du den ändå, 4 sekunder efter den första.
- **En klocka som hör till en nyhet hörs inte två gånger.** Många program ringer när de blir klara eller frågar något. En klocka inom 2 sekunder från en annan nyhet från samma flik räknas som en del av den. Därför hörs en ensam klocka ungefär 2 sekunder sent.
- **En tyst start.** Ingenting spelas de första 8 sekunderna efter att Zembil har startat, eller de första 3 sekunderna i en ny flik eller ruta, så ett skals första prompt räknas inte som en nyhet.

## Ändra ljuden

Öppna inställningarna och välj **Ljud** i sidofältet (<kbd>⌘</kbd><kbd>5</kbd>). Kapseln **Ljud** nere till höger i notchbilden under **Notch** (den säger **På** eller **Av**) leder också dit. Avsnittet innehåller:

- **Spela ljud**: huvudreglaget.
- **Volym**: hur högt, som en andel av din Macs egen volym. Standard är 60 %. Zembil ändrar aldrig din Macs volym. När du släpper reglaget hör du den nya nivån en gång.
- **Händelser**: en rad per händelse, med en uppspelningsknapp för att höra den, det valda ljudet och ett reglage.
- **Även när jag tittar**: spelar ljud även för fliken framför dig. Av som standard.
- **Standardljud** uppe till höger: återställer alla händelsers ljud och reglage, volymen och **Även när jag tittar** till hur de var från början. Huvudreglaget förblir som det är.

Klicka på ett ljud för att välja ett annat i listan: **Inget ljud**, macOS-ljuden och **Dina ljud**. När du väljer ett ljud spelas det en gång och händelsen slås på; om du väljer **Inget ljud** förblir reglaget som det är.

![Avsnittet Ljud i inställningsfönstret: Spela ljud, Volym och varje händelse med sitt ljud och sitt reglage](/img/docs/sv/settings-sounds.webp "Inställningar → Ljud")

## Dina egna ljud

Lägg ljudfiler i mappen `Sounds` i ditt bibliotek (`~/Library/Sounds`), eller i `/Library/Sounds` för alla på Macen. De visas i listorna under **Dina ljud**. Zembil läser AIFF-, WAV-, CAF-, MP3-, M4A-, SND- och AU-filer; det listar dem efter namn och spelar dem med macOS, utan att kopiera dem.

Zembil läser in listan första gången du öppnar inställningarna. Ett ljud som du lägger till medan Zembil körs visas efter att du har avslutat och öppnat Zembil igen.

Om ett ljud som du har valt försvinner senare spelar händelsen sitt standardljud i stället, och listan visar det saknade namnet med ”Finns inte på denna Mac”.

## Stäng av ljudet

Klicka på högtalaren uppe till höger i [menyradspanelen](/sv/docs/menu-bar/) för att stänga av alla ljud på en gång; klicka igen för att slå på dem. Den klassiska menyn (högerklicka på Zembils symbol) har samma val: **Stäng av ljud**, eller **Slå på ljud** när ljudet är avstängt. Båda slår av och på **Spela ljud**, och när du stänger av ljudet stoppas också ett ljud som spelas. Panelen förblir öppen, så du ser högtalaren ändras.

> [!NOTE]
> Fokus och Stör ej i macOS tystar inte Zembils ljud. macOS låter inte en app som Zembil se om ett fokusläge är på utan att be om en extra behörighet. Använd högtalaren i menyradspanelen i stället.

Zembil spelar sina ljud via den utgång som är vald i Systeminställningar → Ljud → **Utmatning**. Valet **Spela upp ljudeffekter via** där gäller inte dem.

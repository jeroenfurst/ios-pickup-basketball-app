# Court Split

Court Split is een Nederlandstalige, offline iPhone-app voor recreatief basketbal. Voeg spelers toe onder **Spelers** of probeer de fictieve voorbeeldspelers. Vink onder **Indelen** aan wie aanwezig is, kies het aantal teams en tik op **Maak teams**. Het iOS-deelmenu deelt team- en spelersnamen. De spelerslijst en eventuele niveaus staan lokaal in SwiftData. De aanwezigheid en indeling gelden voor de huidige sessie.

## Starten en testen

Open `CourtSplit.xcodeproj` op een Mac met Xcode en een iPhone-simulator. Kies de gedeelde scheme **CourtSplit**, selecteer een iPhone en druk op **⌘R**. De app vereist iOS 17 of nieuwer. De simulator werkt zonder provisioning profile. Gebruik **⌘U** voor de unit- en UI-tests.

```sh
xcodebuild -project CourtSplit.xcodeproj -scheme CourtSplit -showdestinations
xcodebuild test -project CourtSplit.xcodeproj -scheme CourtSplit \
  -destination 'platform=iOS Simulator,id=<simulator-UDID>' \
  -parallel-testing-enabled NO CODE_SIGNING_ALLOWED=NO
```

GitHub Actions volgt de opzet van Slangenwissel. De workflow selecteert Xcode 26.6, bouwt voor de simulator en start een schone iPhone 17-simulator. Daarna draait hij de unit- en UI-tests en bewaart hij het testresultaat. De UI-test gebruikt een eigen lege database, voegt spelers toe, herstart de app, deelt een indeling via **Kopieer** en controleert dat een gewijzigde selectie de oude indeling laat vervallen. De unit-test controleert de exacte tekst die wordt gedeeld.

## Hoe de indeling werkt

`TeamSplitter` bevat zuivere Swift. Elk team krijgt eerst een vaste capaciteit. Eventuele restspelers verhogen de capaciteit van de eerste teams met één. Daarna worden de spelers van hoog naar laag op niveau doorlopen. Een oningevuld niveau telt als 3. Iedere speler gaat naar het team met de laagste huidige som gedeeld door zijn eindcapaciteit, zolang er plek is.

Vervolgens zoekt het algoritme steeds de beste ruil tussen twee spelers uit verschillende teams. Het minimaliseert eerst het verschil tussen het hoogste en laagste teamgemiddelde, en daarna de som van de gekwadrateerde verschillen tussen alle teamparen. Elke ruil verbetert de score en houdt alle teamgroottes gelijk. De uitkomst is lokaal optimaal voor zulke ruilen. Bij opnieuw verdelen verandert de volgorde van spelers met hetzelfde niveau vooraf, waardoor een even goede indeling kan terugkomen.

`SplitInput` legt de identiteit, naam en optionele rating van elke aanwezige vast, samen met het aantal teams. Een wijziging maakt de uitkomst ongeldig. Spelers met dezelfde weergavenaam houden ieder hun eigen ID.

## Roadmap voor Court Split Pro

Kandidaten voor fase 2 zijn een wedstrijdschema met timer, wisselrotaties met eerlijke speeltijd, handmatig schuiven en spelers vastzetten, en trainingshistorie. Een apart Pro-onderdeel kan later de teams als waarden uit `TeamSplitter` ontvangen via het resultatenscherm. Handmatige aanpassingen kunnen op een eigen kopie werken en historie kan een eigen opslagmodel krijgen. De basisflow blijft gratis.

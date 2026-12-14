# Court Split

Court Split is een offline iPhone-app voor recreatief basketbal met een Nederlandse en Engelse interface. De app volgt de taalvoorkeur van iOS. Voeg spelers, posities en niveaus toe onder **Spelers**. De avatars tonen de eerste letter van de voornaam en, als er een achternaam is ingevuld, de eerste letter van het laatste naamdeel. Zoek onder **Indelen** op naam of selecteer via het menu iedereen in één keer. Kies hoeveel teams je wilt en hoeveel spelers elk team minstens moet hebben. Standaard zijn dat twee teams met minimaal vier spelers. Tik op **Maak teams**. Met **Wissel spelers** kun je twee spelers uit verschillende teams omruilen. De spelerslijst staat lokaal in SwiftData. De aanwezigheid en indeling gelden voor de huidige sessie.

## Starten en testen

Open `CourtSplit.xcodeproj` op een Mac met Xcode en een iPhone-simulator. Kies de gedeelde scheme **CourtSplit**, selecteer een iPhone en druk op **⌘R**. De app vereist iOS 17 of nieuwer. De simulator werkt zonder provisioning profile. Gebruik **⌘U** voor de unit- en UI-tests.

```sh
xcodebuild -project CourtSplit.xcodeproj -scheme CourtSplit -showdestinations
xcodebuild test -project CourtSplit.xcodeproj -scheme CourtSplit \
  -destination 'platform=iOS Simulator,id=<simulator-UDID>' \
  -parallel-testing-enabled NO CODE_SIGNING_ALLOWED=NO
```

GitHub Actions volgt de opzet van Slangenwissel. De workflow selecteert Xcode 27, bouwt voor de simulator en controleert het Release-archief zonder ondertekening. Daarna draait hij de unit- en UI-tests op een beschikbare iPhone-simulator en bewaart hij het testresultaat. De UI-test gebruikt een eigen lege database en doorloopt toevoegen, herstarten, zoeken, iedereen selecteren, het minimum wijzigen en handmatig wisselen. De unit-tests controleren onder meer de verdeling van 43 spelers over acht teams en het openen van een database uit de eerste versie.

## Huisstijl en logo

Het logo is een basketbal die in het midden in twee teamkleuren is gesplitst: oranje en blauw op marineblauw. `CourtSplit/Design/Theme.swift` bevat het kleurenpalet (licht en donker), de teamkleuren, de spelersavatar, de niveaustippen en de knopstijlen. `CourtSplit/Design/CourtLogo.swift` tekent het logo als SwiftUI-vorm, zodat het scherp blijft op elk formaat. Het appicoon komt uit `scripts/make_app_icon.py` (`pip install pillow`, daarna `python scripts/make_app_icon.py`). Houd de geometrie van het script en van `CourtLogo.swift` gelijk. De accentkleur staat ook in `AccentColor.colorset`.

## Hoe de indeling werkt

`TeamSplitter` bevat zuivere Swift. Elk team krijgt eerst een vaste capaciteit. Eventuele restspelers verhogen de capaciteit van de eerste teams met één. Daarna worden de spelers van hoog naar laag op niveau doorlopen. Een oningevuld niveau telt als 3. Iedere speler gaat naar het team met de laagste huidige som gedeeld door zijn eindcapaciteit, zolang er plek is.

Vervolgens zoekt het algoritme steeds de beste ruil tussen twee spelers uit verschillende teams. Het kijkt eerst naar het verschil tussen het hoogste en laagste gemiddelde niveau. Bij gelijke scores beperkt het ontbrekende rolmogelijkheden voor guards (PG/SG), vleugels (SF) en binnenspelers (PF/C). Daarna kijkt het naar de spreiding van iedere positie, gerekend als aandeel van de teamgrootte, en de resterende verschillen in niveau. Een allroundspeler telt als inzetbaar voor alle rolcategorieën. Een oningevulde positie telt neutraal mee. Elke ruil behoudt de oorspronkelijke teamgroottes. De indeling is lokaal optimaal voor zulke ruilen. De spelerinvoer wordt bij opnieuw verdelen geschud, zodat spelers met hetzelfde niveau in een ander team kunnen terechtkomen.

`SplitInput` legt de identiteit, naam, posities en het optionele niveau van elke aanwezige vast, samen met het aantal teams en de minimale teamgrootte. Een wijziging maakt de uitkomst ongeldig. Spelers met dezelfde weergavenaam houden ieder hun eigen ID. Ongewijzigde voorbeeldspelers uit de eerste versie worden verborgen.

## Roadmap voor Court Split Pro

Kandidaten voor fase 2 zijn een wedstrijdschema met timer, wisselrotaties met eerlijke speeltijd, spelers vastzetten en trainingshistorie. Een apart Pro-onderdeel kan later de actuele teams ontvangen via het resultatenscherm. Historie kan een eigen opslagmodel krijgen. De basisflow blijft gratis.

## TestFlight voorbereiden

1. Registreer een expliciete Bundle ID in het Apple Developer Program en maak daarmee de iOS-app **Court Split** aan in App Store Connect. Het project gebruikt standaard `nl.courtsplit.app`. Vul in GitHub onder **Settings → Secrets and variables → Actions → Variables** de gekozen identifier in bij `APP_BUNDLE_ID`.
2. Maak voor die identifier een **App Store Connect-provisioningprofiel** en een **Apple Distribution-certificaat** met privésleutel. Maak een App Store Connect-team-API-sleutel met een rol die builds mag uploaden. Voeg de volgende waarden toe als **Actions-secrets**.

| Secret | Waarde |
| --- | --- |
| `APPLE_TEAM_ID` | Team-ID van het Apple Developer-account |
| `APPLE_CERTIFICATE_P12_BASE64` | Base64 van het exportbestand met het distributiecertificaat en de privésleutel |
| `APPLE_CERTIFICATE_PASSWORD` | Wachtwoord van het .p12-bestand |
| `APPLE_PROVISIONING_PROFILE_BASE64` | Base64 van het .mobileprovision-bestand |
| `APPLE_PROVISIONING_PROFILE_NAME` | Naam uit het provisioningprofiel |
| `APP_STORE_CONNECT_KEY_ID` | Key ID van de teamsleutel |
| `APP_STORE_CONNECT_ISSUER_ID` | Issuer ID van het App Store Connect-team |
| `APP_STORE_CONNECT_PRIVATE_KEY` | Volledige inhoud van het bijbehorende .p8-bestand |

3. Kies na een geslaagde CI-run de commit voor de bèta en push een versietag zoals `v0.1.0`. De workflow **TestFlight** ondertekent het Release-archief, exporteert een IPA en uploadt die naar App Store Connect. Het buildnummer komt uit het GitHub-runnummer.
4. Wacht tot de build is verwerkt en controleer in **TestFlight** of hij is toegewezen aan de interne testgroep. Voor externe testers gelden de stappen voor TestFlight Beta App Review.

Court Split implementeert geen eigen encryptie. Xcode zet daarom `ITSAppUsesNonExemptEncryption` op `false` in de app. CI controleert deze waarde in het Release-archief. Beoordeel de instelling opnieuw als de app encryptie of externe afhankelijkheden toevoegt.

[Builds uploaden](https://developer.apple.com/help/app-store-connect/manage-builds/upload-builds/) · [Interne testers toevoegen](https://developer.apple.com/help/app-store-connect/test-a-beta-version/add-internal-testers/) · [TestFlight bij Apple](https://developer.apple.com/testflight/)

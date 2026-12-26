# Court Split

Court Split is een offline iPhone-app voor recreatief basketbal met een Nederlandse en Engelse interface. De app volgt de taalvoorkeur van iOS. Voeg spelers, posities en niveaus toe onder **Spelers**. De avatars tonen de eerste letter van de voornaam en, als er een achternaam is ingevuld, de eerste letter van het laatste naamdeel. Zoek onder **Indelen** op naam of selecteer via het menu iedereen in één keer. Kies hoeveel teams je wilt en hoeveel spelers elk team minstens moet hebben. Standaard zijn dat twee teams met minimaal vier spelers. Tik op **Maak teams**. Met **Wissel spelers** kun je twee spelers uit verschillende teams omruilen. De spelerslijst staat lokaal in SwiftData. De aanwezigheid en indeling gelden voor de huidige sessie, tot je met Premium een avond start.

## Starten en testen

Open `CourtSplit.xcodeproj` op een Mac met Xcode en een iPhone-simulator. Kies de gedeelde scheme **CourtSplit**, selecteer een iPhone en druk op **⌘R**. De app vereist iOS 17 of nieuwer. De simulator werkt zonder provisioning profile. Gebruik **⌘U** voor de unit- en UI-tests.

```sh
xcodebuild -project CourtSplit.xcodeproj -scheme CourtSplit -showdestinations
xcodebuild test -project CourtSplit.xcodeproj -scheme CourtSplit \
  -destination 'platform=iOS Simulator,id=<simulator-UDID>' \
  -parallel-testing-enabled NO CODE_SIGNING_ALLOWED=NO
```

GitHub Actions volgt de opzet van Slangenwissel. De workflow bouwt op de standaardrunner `macos-26-intel` en draait de unit- en UI-tests in vier parallelle delen op een iPhone-simulator. Hij bewaart het testresultaat en controleert het Release-archief zonder ondertekening. De UI-test gebruikt een eigen lege database en doorloopt toevoegen, herstarten, zoeken, iedereen selecteren, het minimum wijzigen en handmatig wisselen. De unit-tests controleren onder meer de verdeling van 43 spelers over acht teams en het openen van een database uit de eerste versie.

## Huisstijl en logo

Het logo is een basketbal die in het midden in twee teamkleuren is gesplitst: oranje en blauw op marineblauw. `CourtSplit/Design/Theme.swift` bevat het kleurenpalet (licht en donker), de teamkleuren, de spelersavatar, de niveaustippen en de knopstijlen. `CourtSplit/Design/CourtLogo.swift` tekent het logo als SwiftUI-vorm, zodat het scherp blijft op elk formaat. Het appicoon komt uit `scripts/make_app_icon.py` (`pip install pillow`, daarna `python scripts/make_app_icon.py`). Houd de geometrie van het script en van `CourtLogo.swift` gelijk. De accentkleur staat ook in `AccentColor.colorset`.

## Hoe de indeling werkt

`TeamSplitter` bevat zuivere Swift. Elk team krijgt eerst een vaste capaciteit. Eventuele restspelers verhogen de capaciteit van de eerste teams met één. Daarna worden de spelers van hoog naar laag op niveau doorlopen. Niveaus kunnen halve stappen hebben. Een oningevuld niveau telt als 3. Iedere speler gaat naar het team met de laagste huidige som gedeeld door zijn eindcapaciteit, zolang er plek is.

Vervolgens zoekt het algoritme steeds de beste ruil tussen twee spelers uit verschillende teams. Het kijkt eerst naar het verschil tussen het hoogste en laagste gemiddelde niveau. Bij gelijke scores beperkt het ontbrekende rolmogelijkheden voor guards (PG/SG), vleugels (SF) en binnenspelers (PF/C). Daarna kijkt het naar de spreiding van iedere positie, gerekend als aandeel van de teamgrootte, en de resterende verschillen in niveau. Een allroundspeler telt als inzetbaar voor alle rolcategorieën. Een oningevulde positie telt neutraal mee. Elke ruil behoudt de oorspronkelijke teamgroottes. De indeling is lokaal optimaal voor zulke ruilen. De spelerinvoer wordt bij opnieuw verdelen geschud, zodat spelers met hetzelfde niveau in een ander team kunnen terechtkomen.

`SplitInput` legt de identiteit, naam, posities en het optionele niveau van elke aanwezige vast, samen met het aantal teams en de minimale teamgrootte. Een wijziging maakt de uitkomst ongeldig. Spelers met dezelfde weergavenaam houden ieder hun eigen ID. Ongewijzigde voorbeeldspelers uit de eerste versie worden verborgen.

## Groepen en Court Split Premium

De standaardgroep is gratis en bevat bij de update je bestaande spelers. Met Court Split Premium kun je onder **Groepen** extra groepen toevoegen en wisselen. **Spelers** en **Indelen** volgen de geselecteerde groep. Onder **Spelers → Spelers koppelen** kun je bestaande spelers aan deze groep toevoegen of eruit halen. Naam, niveau en posities horen bij één gedeeld profiel. Als je een profiel wijzigt, zie je die wijziging in elke groep waarin de speler zit.

Premium is een eenmalige aankoop. De lokale StoreKit-configuratie gebruikt € 2,99 en is gekoppeld aan de Run-actie van de gedeelde Xcode-scheme. Test via **Groepen → Groep toevoegen**. Gebruik **Debug → StoreKit → Manage Transactions** in Xcode om aankopen te wissen of een terugbetaling te simuleren. De geautomatiseerde UI-test activeert Premium voor de groepsflow in een eigen simulatordatabase. Test de daadwerkelijke aankoop via Xcode of TestFlight.

## Terugblik na het spelen

Met Premium start je onder **Teamindeling** een avond via **We gaan spelen**. De teams blijven bewaard als je de app afsluit. Een kaart op **Indelen** opent de teams en de **Terugblik**. Daar geef je één oordeel over de teams en kun je spelers een half niveau of een positie bijstellen. Per groep is er één open avond. **Groepen → Geschiedenis** toont afgesloten avonden en maakt aanpassingen ongedaan.

`SuggestionEngine` bepaalt suggesties voor niveaus. Een speler krijgt per avond `(n - 1) / n` in het te sterke team, `-1 / n` in een ander team en 0 bij gelijkwaardige teams, waarbij `n` het aantal teams is. De laatste tien avonden met een oordeel tellen mee, behalve als de teamgemiddelden vooraf meer dan een half niveau verschilden. Een suggestie verschijnt vanaf vijf avonden, bij een som van minstens 2 en een gemiddelde van minstens 0,3 (in absolute waarde). Na een niveauwijziging of **Negeer** begint de telling opnieuw. `EveningJournal` verwerkt alle wijzigingen aan avonden en slaat elke bewerking in één keer op.

Controleer voor een release met de hand:

- Installeer de update over v0.3.0 met spelers en groepen en controleer dat alles er nog staat.
- Start een avond, sluit de app af en open de bewaarde teams.
- Simuleer in Xcode een terugbetaling terwijl de terugblik openstaat. Het scherm hoort te sluiten zonder iets te bewaren.
- Kies bij een open avond **Eerst terugblikken** en controleer dat de terugblik opent.
- Loop de terugblik door met VoiceOver en met de grootste tekstgrootte.

## App Store voorbereiden

De teksten en stappen voor de update staan in [docs/app-store-1.1.0.md](docs/app-store-1.1.0.md). De stappen hieronder horen bij de eerste publicatie.

1. Laat de accounthouder in App Store Connect de **Paid Apps Agreement** activeren en de bank- en belastinggegevens invullen. Controleer of de App ID uit de TestFlight-configuratie is geregistreerd en In-App Purchase ondersteunt. [Apple-configuratie voor in-app aankopen](https://developer.apple.com/help/app-store-connect/configure-in-app-purchase-settings/overview-for-configuring-in-app-purchases/)
2. Maak bij **Monetization → In-App Purchases** voor Court Split een **Non-Consumable** met product-ID `courtsplit.premium` en referentienaam **Court Split Premium**. Kies Nederland als basisstorefront met **€ 2,99**. Stel de gewenste beschikbaarheid in. De app toont de prijs die StoreKit teruggeeft. [Prijs instellen](https://developer.apple.com/help/app-store-connect/manage-in-app-purchases/set-a-price-for-an-in-app-purchase)
3. Gebruik **Court Split Premium** als weergavenaam voor Nederlands en Engels. Gebruik “Meerdere groepen, terugblik en suggesties.” als Nederlandse omschrijving en “Groups, session reviews and suggestions.” als Engelse vertaling. Apple staat hier maximaal 45 tekens toe. Voeg een screenshot van het Premium-scherm toe aan de reviewinformatie van de aankoop.
4. Zet een publieke versie van het [privacybeleid](docs/privacy.md) online en vul de URL in bij **App Privacy**. De app bewaart spelers en groepen lokaal, bevat een privacymanifest voor de opgeslagen groepskeuze en verzendt zelf geen spelersgegevens of analytics. Vul appprivacy, de leeftijdsclassificatie, de support-URL en de iPhone-screenshots in voor de versiepagina. [Apple over appprivacy](https://developer.apple.com/app-store/app-privacy-details/)
5. Upload een release via de TestFlight-workflow hieronder. Controleer op een iPhone de Nederlandse prijs, aanschaf, annulering, herstart, offline toegang na aankoop en **Aankoop herstellen**. Installeer de update ook over een oudere build met spelers. Maak twee groepen, koppel een speler aan beide en controleer de aanwezigheid en teamindeling na het wisselen van groep. [Testen in de Apple-sandbox](https://developer.apple.com/documentation/storekit/testing-in-app-purchases-with-sandbox)
6. Koppel de verwerkte build en de eerste Premium-aankoop samen aan de nieuwe appversie in App Store Connect en dien ze samen in. [In-app aankoop indienen](https://developer.apple.com/help/app-store-connect/manage-submissions-to-app-review/submit-an-in-app-purchase/)

Voeg deze Engelse reviewnotitie toe.

> Open Groups and tap Add group to find the one-time Court Split Premium purchase. After purchase, add a group, open Players and either add a player or tap Link players to reuse existing players. The Split tab uses the selected group's roster. To review a session, make teams and tap Let's play, then tap Review on the Split tab. Past sessions are under Groups, History. Restore purchase is available on the Premium screen.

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

3. Kies na een geslaagde CI-run de commit voor de bèta en push een versietag zoals `v1.1.0`, hoger dan de versie in de store. De workflow **TestFlight** ondertekent het Release-archief, exporteert een IPA en uploadt die naar App Store Connect. Het buildnummer komt uit het GitHub-runnummer.
4. Wacht tot de build is verwerkt en controleer in **TestFlight** of hij is toegewezen aan de interne testgroep. Voor externe testers gelden de stappen voor TestFlight Beta App Review.

Court Split implementeert geen eigen encryptie. Xcode zet daarom `ITSAppUsesNonExemptEncryption` op `false` in de app. CI controleert deze waarde in het Release-archief. Beoordeel de instelling opnieuw als de app encryptie of externe afhankelijkheden toevoegt.

[Builds uploaden](https://developer.apple.com/help/app-store-connect/manage-builds/upload-builds/) · [Interne testers toevoegen](https://developer.apple.com/help/app-store-connect/test-a-beta-version/add-internal-testers/) · [TestFlight bij Apple](https://developer.apple.com/testflight/)

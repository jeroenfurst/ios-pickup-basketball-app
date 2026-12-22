# Terugblik na het spelen: ontwerp

Status: goedgekeurd door de eigenaar op 22 december 2026.
Punten met **(voorstel)** zijn ingevuld door Claude en met het ontwerp goedgekeurd.

## Doel

Na het spelen geeft de organisator in ongeveer een halve minuut feedback op de indeling en op spelers die opvielen. De volgende indeling is daardoor meteen beter. De functie hoort bij Court Split Premium.

De organisator legt vast wat niet klopte: een speler is sterker of zwakker dan gedacht, of speelt op een andere positie. De app onthoudt daarnaast welk team te sterk was en stelt na meerdere avonden zelf aanpassingen voor.

## Besluiten van de eigenaar

- Eén oordeel per avond, dus geen scores per potje.
- Aanpak B: zelf spelers aantikken, plus suggesties die de organisator goedkeurt of negeert.
- De functie is bij voorkeur Premium.

## Buiten deze versie

- Scores per potje en een ranglijst.
- "Liever niet samen", "juist wel samen" en variatie in teamgenoten. Dit is een mogelijke tweede stap.
- Feedback door spelers zelf, synchronisatie tussen toestellen en meldingen.
- Een opgeslagen oordeel achteraf wijzigen.

## Wat het niet mag worden

- Een verplicht scherm of pop-up die het maken van teams in de weg zit.
- Een systeem dat niveaus wijzigt zonder dat de organisator dat ziet en goedkeurt.
- Een openbare beoordeling van spelers. Het teamscherm, dat spelers vaak meelezen, toont ook straks geen niveaus of feedback.

## Randvoorwaarden

- iOS 17, SwiftUI en SwiftData, volledig offline en lokaal. Geen nieuwe afhankelijkheden.
- Bestaande databases, zowel uit de eerste versie als uit v0.3.0, openen zonder gegevensverlies. Nieuwe velden op `Player` zijn optioneel.
- Alle teksten in het Nederlands en Engels.
- Ontwikkeling gebeurt op Windows. Bouwen en testen kan alleen in de macOS-CI.

## Aanpakken

| Aanpak | Voordeel | Nadeel |
| --- | --- | --- |
| A. Alleen aantikken | Simpel en voorspelbaar | De app ontdekt zelf niets |
| **B. Aantikken plus suggesties (gekozen)** | Direct effect, en de app herkent patronen | Suggesties komen pas na meerdere avonden |
| C. Volledig automatisch | Minste werk | Niveaus van onbetrokken spelers schuiven mee en zijn slecht uit te leggen |

## Werking

### 1. Een avond starten

Op het scherm **Teamindeling** komt de knop **We gaan spelen**. Zonder Premium toont de knop een slotje en opent hij het Premium-scherm, net als **Groep toevoegen**.

Starten bewaart de avond: datum, groep, teams en per speler de naam, het niveau en de posities van dat moment. De teams overleven daarna het afsluiten van de app. De indeling in het geheugen vervalt bij het starten, zonder melding. De bewaarde avond is vanaf dan de enige versie van die teams, en de aanwezigheid blijft aangevinkt.

Per groep is er hoogstens één open avond **(voorstel)**. Start je opnieuw terwijl er nog een open avond is, dan kies je tussen **Eerst terugblikken**, **Vervang teams** en **Annuleer**. Vervangen gooit de oude open avond weg. Dit dekt ook iemand die later aansluit.

Na **Eerst terugblikken** en **Bewaar** keer je terug naar **Indelen** met dezelfde aanwezigheid. De net gemaakte teams vervallen, omdat niveaus kunnen zijn gewijzigd. Een korte tekst nodigt uit om opnieuw teams te maken met de nieuwe feedback **(voorstel)**. Na **Sla over** blijven de net gemaakte teams staan en kun je ze alsnog starten.

### 2. Tijdens en na het spelen

Bovenaan **Indelen** staat een kaart zolang de actieve groep een open avond heeft:

```
Teams van dinsdag 22 december
[ Bekijk teams ]   [ Terugblik ]
```

- Er verschijnt nooit vanzelf een pop-up **(voorstel)**. Wie tijdens het spelen de teams opzoekt, wordt zo niet gestoord.
- **Bekijk teams** toont de bewaarde teams. Wisselen kan daar nog en wordt meteen opgeslagen. Opnieuw verdelen kan daar niet.
- Aanwezigheid en nieuwe indelingen werken gewoon door en veranderen de open avond niet.

### 3. De terugblik

```
Hoe was het dinsdag?

Waren de teams gelijkwaardig?
( ) Ja   ( ) Team 1 te sterk   ( ) Team 2 te sterk

Viel iemand op? (optioneel)
Team 1
  Sam    3     [ zwakker ] [ sterker ]   positie >
Team 2
  Noor   4     [ zwakker ] [ sterker ]   positie >

Suggestie
  Ali zat 5 van de 6 keer in het te sterke team.
  Niveau 3 -> 3½?        [ Negeer ] [ Pas aan ]

[ Sla over ]                          [ Bewaar ]
```

- Het oordeel is één keuze: **Ja** of één team dat te sterk was. Dat geldt ook bij drie tot acht teams **(voorstel)**. Het oordeel mag leeg blijven, bijvoorbeeld als je alleen een speler wilt bijstellen.
- **Sterker** en **zwakker** schuiven het huidige niveau een halve stap op. Nogmaals tikken haalt de keuze weg. Per avond is een halve stap het maximum. Bij niveau 5 staat **sterker** uit en bij niveau 1 **zwakker**.
- Een onbekend niveau telt als 3 en wordt dus 3½ of 2½.
- **Positie** opent dezelfde keuzes en regels als bij het wijzigen van een speler.
- De lijst toont het huidige profiel, ook als dat sinds de start is gewijzigd. Een inmiddels verwijderde speler kun je niet bijstellen.
- **Bewaar** staat aan zodra er iets is ingevuld en slaat alles in één keer op. Mislukt het opslaan, dan verandert er niets en volgt de bestaande foutmelding.
- **Sla over** sluit de avond zonder oordeel of aanpassing.
- Het scherm wegvegen bewaart niets en laat de avond open.
- Na het bewaren vervalt een indeling die nog in het geheugen staat, zonder de melding "De vorige indeling is vervallen".

### 4. Halve niveaus

Een niveau loopt van 1 tot en met 5 in halve stappen. `Player.rating` blijft het hele getal. Een optioneel extra veld geeft aan dat er een half bij komt. De indeling rekent intern met dubbele waarden (2 tot en met 10, onbekend is 6), zodat `TeamSplitter` met gehele getallen blijft werken. Zonder halve niveaus blijft de rangorde van indelingen gelijk aan nu.

De spelerslijst en de niveaustippen tonen het halve niveau, bijvoorbeeld "3½ · Tussen gemiddeld en gevorderd". Bij het wijzigen van een speler kun je hele niveaus kiezen. Heeft de speler nu een half niveau, dan staat dat er als extra keuze bij en blijft het behouden als je alleen de naam wijzigt **(voorstel)**.

### 5. Suggesties

Alle regels hieronder zijn een **(voorstel)**. Ze staan bij elkaar in zuivere Swift, los van de schermen.

**Welke avonden tellen mee.** Een avond waarop de speler meespeelde komt in aanmerking, ongeacht de groep, als:

- er een oordeel is gegeven (**Ja** telt mee);
- de avond is gestart na het begin van de meetperiode van die speler;
- de gemiddelde teamniveaus bij de bewaarde teams hoogstens een half niveau uiteenliepen. Bij een bewust scheve indeling zegt een te sterk team niets over een verkeerd niveau.

Van de avonden die aan deze voorwaarden voldoen, tellen de laatste tien. Overgeslagen of scheve avonden nemen dus geen plek in.

De terugblik telt het oordeel dat nu op het scherm is gekozen direct mee.

**De score.** Bij `n` teams krijgt een speler per avond:

- in het te sterke team: `+(n - 1) / n`;
- in een ander team, terwijl er één te sterk was: `-1 / n`;
- bij gelijkwaardige teams: `0`.

**Wanneer een suggestie verschijnt.** Er zijn minstens vijf meetellende avonden, de som is in absolute waarde minstens 2 en het gemiddelde per avond is in absolute waarde minstens 0,3. Een positieve som stelt een halve stap omhoog voor, een negatieve een halve stap omlaag.

Voorbeelden met twee teams, allemaal zonder gelijkwaardige avonden:

| In het te sterke team | Som | Gemiddelde | Suggestie |
| --- | --- | --- | --- |
| 5 van 5 | 2,5 | 0,5 | omhoog |
| 4 van 5 | 1,5 | 0,3 | geen |
| 5 van 6 | 2 | 0,33 | omhoog |
| 1 van 6 | -2 | -0,33 | omlaag |
| 7 van 10 | 2 | 0,2 | geen |

Vergelijk zonder afrondingsfouten, bijvoorbeeld met breuken. Bij vier of meer teams komt een suggestie omlaag niet voor, omdat het signaal dan te zwak is. De organisator kan altijd zelf **zwakker** kiezen.

**Tonen.** De terugblik toont hoogstens twee suggesties, met de sterkste gemiddelde score eerst en bij gelijke stand op naam. Alleen spelers van deze avond komen in aanmerking. Een speler die je zelf sterker of zwakker maakt, krijgt geen suggestie. Er is ook geen suggestie voorbij niveau 1 of 5. De tekst noemt het feit waarop de suggestie rust. Bij omlaag is dat "Ali zat 1 van de 6 keer in het te sterke team." Gelijkwaardige avonden tellen mee in het totaal van die zin.

**Nieuwe meetperiode.** Na elke niveauwijziging begint een speler opnieuw, ook bij een wijziging via het spelersprofiel. Dat geldt eveneens na **Negeer**, zodat de app niet blijft vragen. Een suggestie waarop je niet reageert, kan de volgende keer terugkomen. Keuzes gelden pas na **Bewaar**.

### 6. Geschiedenis

Onder **Groepen** staat voor Premium-gebruikers **Geschiedenis**, met alle afgesloten avonden van nieuw naar oud **(voorstel)**. Elke regel toont datum, groep en oordeel. Een avond openen toont de teams en aanpassingen:

```
Sam     Niveau 3 -> 3½          [ Maak ongedaan ]
Noor    PG -> PG · SG           [ Maak ongedaan ]
```

- Niveau en positie zijn aparte aanpassingen. Ook een goedgekeurde suggestie staat hier.
- Ongedaan maken herstelt de oude waarde, inclusief "onbekend". Bij een zelf gekozen aanpassing komt ook de oude meetperiode terug. Bij een goedgekeurde suggestie begint een nieuwe meetperiode, net als na **Negeer**, zodat dezelfde suggestie niet meteen terugkomt. Daarom bewaart elke aanpassing of hij uit een suggestie kwam. Daarna staat de regel er nog, gemarkeerd als ongedaan gemaakt.
- Ongedaan maken kan alleen als de huidige waarde nog de waarde van die aanpassing is. Anders toont de app dat de speler later is gewijzigd.
- Een avond verwijderen kan met een veegbeweging en een bevestiging. Niveaus en posities blijven dan staan, maar de avond telt niet meer mee voor suggesties.

### 7. Verwijderen en Premium verliezen

- **Speler verwijderd:** bewaarde avonden tonen "Verwijderde speler". De naam, het niveau en de posities van die speler worden ook uit de avonden en aanpassingen gewist **(voorstel)**. De avond blijft voor andere spelers meetellen. De controle op scheve teams gebruikt daarom een verschil dat bij de avond zelf is bewaard en bij elke wissel wordt bijgewerkt. Daarvoor bewaart de avond per team ook het totale niveau en het aantal spelers. Een verwijderde speler kun je in een open avond niet meer wisselen.
- **Groep verwijderd:** afgesloten avonden blijven bestaan met de toen bewaarde groepsnaam. Een open avond wordt afgesloten zonder oordeel.
- **Premium vervalt:** kaart, terugblik en geschiedenis verdwijnen uit beeld, maar de gegevens blijven bewaard en komen terug na herstel. Aangepaste niveaus blijven meetellen bij het indelen.

## Overige aanpassingen

- Premium-scherm, README en de omschrijving van de in-app aankoop noemen de terugblik. Prijs en product-ID blijven gelijk, dus bestaande kopers krijgen de functie erbij.
- `docs/privacy.md` en het privacyscherm in de app noemen de bewaarde avonden, oordelen en aanpassingen en hoe je ze wist.

## Testen

- **Unit-tests:** halve niveaus in de indeling, alle voorbeelden uit de tabel, drie en vier teams, het venster van tien avonden, scheve teams, een nieuwe meetperiode en ongedaan maken na een latere wijziging.
- **Opslag:** databases uit de eerste versie en v0.3.0 openen met behoud van spelers, groepen en koppelingen. Verwijderen van een speler wist de naam uit avonden.
- **UI-test met Premium:** teams maken, starten, app herstarten, terugblikken met één speler sterker, het nieuwe niveau controleren en ongedaan maken.
- **UI-test zonder Premium:** **We gaan spelen** opent het Premium-scherm.
- `ci.yml` kiest de Premium-test nu op één vaste naam. De nieuwe Premium-test moet in de premium-suite worden opgenomen.

## Vrij voor de bouwer

- De precieze SwiftData-modellen en of teams en aanpassingen als relaties of als gecodeerde gegevens worden bewaard.
- Bestandsindeling, componenten, iconen, spatiëring en exacte Engelse teksten, passend bij de huidige stijl.
- Vormgeving van het oordeel bij veel teams en bij grote letters.

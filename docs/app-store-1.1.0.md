# App Store-versie 1.1.0

Teksten en stappen voor de update met de terugblik. Versie 1.0 (build 0.3.0) staat sinds december 2026 live in Nederland.

## Nederlands

**Nieuw in deze versie**

```text
Nieuw in Court Split Premium: de terugblik.

• Tik op We gaan spelen om de teams te bewaren, ook als je de app sluit.
• Geef na afloop aan of de teams gelijkwaardig waren.
• Stel spelers een half niveau of een positie bij.
• Krijg een suggestie als iemand vaak in het te sterke of juist het zwakkere team zat.
• Bekijk eerdere avonden per groep en maak aanpassingen ongedaan.

Voor iedereen: niveaus kunnen nu halve stappen hebben.
```

**Promotietekst**

```text
Nieuw: blik na het spelen terug op de teams. Stel niveaus bij en maak de volgende indeling eerlijker.
```

**Beschrijving**

```text
Maak in een paar tikken teams voor je volgende potje basketbal. Voeg spelers toe, geef aan wie er is en kies het aantal teams en het minimumaantal spelers per team. Court Split houdt bij de indeling rekening met vaardigheid en posities. Wil je iets aanpassen? Wissel twee spelers tussen teams.

Je spelerslijst blijft op je toestel. Court Split werkt offline, zonder account, in het Nederlands en Engels.

COURT SPLIT PREMIUM
Met een eenmalige aankoop krijg je:
• Meerdere groepen, bijvoorbeeld voor elke speelavond. Een speler kan in meer groepen zitten.
• De terugblik: geef na het spelen aan of de teams gelijkwaardig waren en stel spelers bij.
• Suggesties voor niveaus op basis van eerdere avonden. Jij beslist of je ze overneemt.
• De geschiedenis per groep, waarin je aanpassingen ongedaan maakt.
```

**Trefwoorden**

```text
basketbal,teams,teamindeling,training,spelers,recreatief,sport,niveau,groepen,eerlijk,potje
```

## Engels (VK)

**What's New**

```text
New in Court Split Premium: session reviews.

• Tap Let's play to keep the teams, even after you close the app.
• Afterwards, say whether the teams were even.
• Adjust a player by half a level or change their positions.
• Get a suggestion when someone is often on the stronger or the weaker team.
• Look back at earlier sessions for each group and undo adjustments.

For everyone: skill levels can now have half steps.
```

**Promotional Text**

```text
New: review the teams after you play. Adjust skill levels and make the next split fairer.
```

**Description**

```text
Make teams for your next pick-up basketball game in a few taps. Add your players, mark who's there and choose how many teams you want and the minimum number of players per team. Court Split takes skill levels and positions into account. Need to make an adjustment? Swap two players between teams.

Your player list stays on your device. Court Split works offline, with no account, in English and Dutch.

COURT SPLIT PREMIUM
A one-time purchase gives you:
• Multiple groups, for example one for each night you play. A player can be in more than one group.
• Session reviews: after playing, say whether the teams were even and adjust players.
• Skill level suggestions based on earlier sessions. You decide whether to accept them.
• A history for each group, where you can undo adjustments.
```

**Keywords**

```text
basketball,pickup,team picker,team balancer,roster,lineup,recreational,sports,fair teams,skill
```

## Premium-aankoop

De weergavenaam blijft **Court Split Premium**. Alleen de omschrijving verandert (maximaal 45 tekens).

- Nederlands: `Meerdere groepen, terugblik en suggesties.`
- Engels: `Groups, session reviews and suggestions.`

## Reviewnotities

Behoud de bestaande notities bij 1.0, verander daarin "tap Split teams" in "tap Make teams" en voeg dit toe:

```text
New in 1.1.0 (part of Court Split Premium)
Open the Split tab, mark at least eight players as present and tap Make teams. Tap Let's play to save the teams. A card on the Split tab then shows the saved teams. Tap Review on that card, answer whether the teams were even, optionally adjust a player and tap Save. Past sessions are under Groups > History, where an adjustment can be undone. Without Premium, Let's play opens the purchase screen.
Skill level suggestions are calculated on the device from earlier reviews with fixed rules. No AI service is used and no data leaves the device.
```

## Screenshots

De workflow **App Store-screenshots** maakt per taal zeven beelden van 1206 × 2622 met fictieve spelers. Upload ze in deze volgorde bij iPhone met Dynamic Island (medium display), apart voor Nederlands en Engels:

1. `02-teams`
2. `03-review`
3. `04-suggestion`
4. `07-history`
5. `01-split`
6. `05-players`
7. `06-groups`

## Stappen

1. Voeg de pull request samen met `main` als alle controles groen zijn.
2. Push de tag `v1.1.0` op `main`. De workflow **TestFlight** uploadt de build.
3. Installeer de build op je iPhone over de versie uit de App Store. Loop de handmatige controles uit de [README](../README.md#terugblik-na-het-spelen) na.
4. Zet het bijgewerkte [privacybeleid](privacy.md) online. App Privacy blijft "Data Not Collected".
5. Maak in App Store Connect versie 1.1.0 aan, vul de teksten en screenshots in en koppel de build.
6. Kies **Manually release this version** en dien de versie in.

# Terugblik na het spelen: bouwplan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Premium-gebruikers bewaren een speelavond, geven achteraf feedback en krijgen onderbouwde voorstellen voor niveaus, zodat de volgende indeling beter is.

**Architecture:** De rekenregels (halve niveaus, score, suggesties) zijn zuivere Swift in `Domain`. Een nieuw SwiftData-model `PlayedEvening` bewaart teams en aanpassingen als gecodeerde JSON. Alle wijzigingen lopen via `EveningJournal`, dat alles in één keer opslaat of terugdraait. De schermen roepen alleen dat journaal aan.

**Tech Stack:** Swift 5-taalmodus, SwiftUI, SwiftData, XCTest, iOS 17, Xcode 27 in GitHub Actions.

**Spec:** `docs/superpowers/specs/2026-12-22-terugblik-design.md`

## Global Constraints

- iOS 17, volledig offline en lokaal, geen nieuwe afhankelijkheden.
- Nieuwe velden op `Player` zijn optioneel. Databases uit de eerste versie en v0.3.0 blijven bruikbaar.
- Elke nieuwe tekst staat in `CourtSplit/Resources/Localizable.xcstrings` met een Engelse vertaling (`extractionState: manual`, zoals de bestaande regels). Een ternary met teksten krijgt expliciet het type `LocalizedStringKey`.
- Het teamscherm toont geen niveaus of feedback.
- Alleen Premium toont starten, kaart, terugblik en geschiedenis. Aangepaste niveaus tellen altijd mee.
- Product-ID `courtsplit.premium` en prijs blijven gelijk. Geen versieverhoging of TestFlight-release in dit plan.
- Elk nieuw Swift-bestand komt met de hand in `CourtSplit.xcodeproj/project.pbxproj`: `PBXFileReference`, `PBXBuildFile`, de juiste groep en de Sources-fase van het juiste target. Gebruik ongebruikte ID's vanaf `000000000000000000000070`.

## Testen vanaf Windows

Swift draait hier niet lokaal. Per taak geldt daarom:

- **Lokaal:** `git diff --check` zonder uitvoer, en `python -m json.tool CourtSplit/Resources/Localizable.xcstrings > /dev/null` met exitcode 0.
- **CI:** de iOS CI op een concept-PR. Taak 3 en taak 7 hebben een verplicht CI-moment. Ga niet verder bij een rode run. Meld tot dat moment alleen dat de code nog niet gebouwd is.

De stap "zie de test falen" vervalt, omdat elke run een macOS-runner kost. Schrijf de test wel eerst.

## Review Focus

1. Speler is tussen start en terugblik gewijzigd: **sterker** rekent vanaf het huidige niveau (test in taak 3).
2. Terugblik na middernacht of dagen later: kaart en titel tonen de startdatum (test in taak 4).
3. Twee spelers met dezelfde naam: feedback raakt alleen het gekozen ID (test in taak 3).
4. Onleesbare opgeslagen teams: de avond toont geen teams en telt niet mee, zonder crash (test in taak 3).
5. Premium vervalt terwijl een scherm openstaat: het scherm sluit en bewaart niets (handmatige controle in taak 7, want de testomgeving kan Premium niet tijdens een sessie wisselen).

## Bestanden

| Bestand | Verantwoordelijkheid |
| --- | --- |
| `Domain/SkillLevel.swift` (nieuw) | Niveau van 1 tot en met 5 in halve stappen |
| `Domain/SuggestionEngine.swift` (nieuw) | Oordeel, score en suggesties |
| `Models/PlayedEvening.swift` (nieuw) | Opgeslagen avond met teams en aanpassingen |
| `Models/EveningJournal.swift` (nieuw) | Starten, wisselen, beoordelen, ongedaan maken, verwijderen |
| `Features/EveningCard.swift` (nieuw) | Kaart op Indelen |
| `Features/EveningReviewView.swift` (nieuw) | Terugblik |
| `Features/EveningHistoryView.swift` (nieuw) | Geschiedenis en detail |
| `Features/PositionPicker.swift` (nieuw) | Positiekeuze, gedeeld met `PlayerEditor` |

Paden vallen onder `CourtSplit/`. Tests komen in `CourtSplitTests/` en `CourtSplitUITests/`.

---

### Task 1: Halve niveaus

**Files:**
- Create: `CourtSplit/Domain/SkillLevel.swift`, `CourtSplitTests/SkillLevelTests.swift`
- Modify: `Domain/TeamSplitter.swift`, `Models/Player.swift`, `Features/PlayerEditor.swift`, `Features/PlayersView.swift`, `Design/Theme.swift` (`RatingDots`), `Localizable.xcstrings`, `project.pbxproj`

**Interfaces (Produces):**
```swift
struct SkillLevel: Hashable, Comparable {
    static let unknownHalfPoints = 6
    let halfPoints: Int                       // 2...10
    init?(halfPoints: Int)                    // nil buiten 2...10
    init?(rating: Int?, hasHalf: Bool)        // nil bij rating nil of buiten bereik
    var rating: Int { get }                   // 7 -> 3
    var hasHalf: Bool { get }
    static func stepped(_ level: SkillLevel?, by step: Int) -> SkillLevel?  // nil als de stap buiten bereik valt; onbekend start op 6
}
// PlayerSnapshot
init(id: UUID, name: String, rating: Int?, positions: Set<BasketballPosition> = [], hasHalfLevel: Bool = false)
var level: SkillLevel? { get }
var halfPoints: Int { get }                   // onbekend = 6
var skill: Double { get }                     // halfPoints / 2
// Player
var hasHalfLevel: Bool? = nil
var evidenceStartsAt: Date? = nil
var level: SkillLevel? { get }
func setLevel(_ level: SkillLevel?, at date: Date)  // zet evidenceStartsAt alleen bij een echte wijziging
// PlayerEditor
let save: (String, SkillLevel?, Set<BasketballPosition>) -> Bool
static func levelLabel(_ level: SkillLevel) -> LocalizedStringKey
// RatingDots
let level: SkillLevel
```

- [ ] **Step 1: Schrijf de tests** in `SkillLevelTests.swift`:
```swift
func testStepsStayInsideTheScale() {
    XCTAssertEqual(SkillLevel.stepped(nil, by: 1)?.halfPoints, 7)
    XCTAssertEqual(SkillLevel.stepped(nil, by: -1)?.halfPoints, 5)
    XCTAssertNil(SkillLevel.stepped(SkillLevel(halfPoints: 10), by: 1))
    XCTAssertNil(SkillLevel.stepped(SkillLevel(halfPoints: 2), by: -1))
    XCTAssertNil(SkillLevel(rating: 5, hasHalf: true))
}
func testHalfLevelsAreBalanced() throws {
    // Totaal 13: alleen 3½ + 3 tegen 3½ + 3 is gelijk.
    let players = [(3, true), (3, true), (3, false), (3, false)].map {
        PlayerSnapshot(id: UUID(), name: "Speler", rating: $0.0, hasHalfLevel: $0.1)
    }
    let teams = try TeamSplitter.split(players, into: 2, minimumTeamSize: 2)
    XCTAssertEqual(teams.map { $0.map(\.halfPoints).reduce(0, +) }, [13, 13])
}
func testOnlyARealLevelChangeRestartsEvidence() {
    let player = Player(name: "Sam", rating: 3)
    player.setLevel(SkillLevel(halfPoints: 6), at: Date(timeIntervalSince1970: 1))
    XCTAssertNil(player.evidenceStartsAt)
    player.setLevel(SkillLevel(halfPoints: 7), at: Date(timeIntervalSince1970: 2))
    XCTAssertEqual(player.rating, 3)
    XCTAssertEqual(player.snapshot.halfPoints, 7)
    XCTAssertEqual(player.evidenceStartsAt, Date(timeIntervalSince1970: 2))
}
```
- [ ] **Step 2: Implementeer** `SkillLevel`, de snapshot- en spelervelden. Vervang in `TeamSplitter` elke `skill` in sortering, `PlayerProfile` en `TeamBalance` door `halfPoints`. De bestaande tests in `TeamSplitterTests` blijven ongewijzigd.
- [ ] **Step 3: Pas de schermen aan.** De niveaukiezer biedt "Onbekend", 1 tot en met 5 en alleen het huidige halve niveau als extra keuze. Labels van halve niveaus: `1½ · Tussen beginner en recreatief`, `2½ · Tussen recreatief en gemiddeld`, `3½ · Tussen gemiddeld en gevorderd`, `4½ · Tussen gevorderd en sterk`. `RatingDots` vult de volgende stip half en leest bijvoorbeeld "Niveau 3½ van 5" voor. `PlayersView` slaat het niveau op via `setLevel(_:at: .now)`.
- [ ] **Step 4: Draai de lokale controles** en commit: `Support half skill levels`.

### Task 2: Suggesties

**Files:**
- Create: `CourtSplit/Domain/SuggestionEngine.swift`, `CourtSplitTests/SuggestionEngineTests.swift`
- Modify: `project.pbxproj`

**Interfaces:**
- Consumes: `SkillLevel`
- Produces:
```swift
enum TeamVerdict: Equatable { case balanced, tooStrong(Int) }   // teamindex vanaf 0
struct EveningEvidence { let startedAt: Date; let teams: [[UUID]]; let verdict: TeamVerdict?; let isLopsided: Bool }
struct LevelSuggestion: Equatable, Identifiable {
    let playerID: UUID; let step: Int                            // +1 of -1 halve stap
    let strongCount: Int; let eveningCount: Int
    var id: UUID { get }
}
struct SuggestionCandidate { let id: UUID; let name: String; let level: SkillLevel?; let evidenceStartsAt: Date? }
enum SuggestionEngine {
    static func suggestion(for player: SuggestionCandidate, evenings: [EveningEvidence]) -> LevelSuggestion?
    static func top(for players: [SuggestionCandidate], evenings: [EveningEvidence]) -> [LevelSuggestion]  // hoogstens 2
    static func isLopsided(totals: [Int], sizes: [Int]) -> Bool  // gemiddelden meer dan 1 halfPoint uiteen
}
```

- [ ] **Step 1: Schrijf de tests.** Hulpfunctie `evenings(strong:of:teams:balanced:)` zet de speler altijd in team 0 en geeft oplopende startdatums. Assertions:

| Test | Invoer | Verwacht |
| --- | --- | --- |
| `testTwoTeamExamples` | 5/5, 4/5, 5/6, 1/6, 7/10 | `+1`, `nil`, `+1`, `-1`, `nil` |
| `testBalancedEveningsCount` | 4 sterk + 1 gelijk; 3 sterk + 3 gelijk | `+1` met `4` van `5`; `nil` |
| `testThreeTeamsCanSuggestDown` | 0/6 bij 3 teams | `-1` |
| `testFourTeamsNeverSuggestDown` | 0/10 bij 4 teams | `nil` |
| `testWindowUsesTenQualifyingEvenings` | 5 oude sterke, dan 10 gelijke; 5 sterke, dan 10 zonder oordeel | `nil`; `+1` |
| `testIgnoresLopsidedAndEarlierEvenings` | 5/5 scheef; 5/5 met startdatum gelijk aan `evidenceStartsAt` | beide `nil` |
| `testRespectsScaleLimits` | 5/5 bij niveau 5; 0/6 bij niveau 1 | beide `nil` |
| `testTopShowsTwoStrongestThenByName` | Bo en Ali 5/5, Cas 5/6 | Ali, Bo |
| `testLopsidedThreshold` | totalen 24 en 28 bij 4 tegen 4; 24 en 29 | `false`; `true` |

- [ ] **Step 2: Implementeer met gehele getallen.** Schaal 840 (deelbaar door 2 tot en met 8): sterk `840 * (n - 1) / n`, ander team `-840 / n`, gelijk `0`. Voorwaarden: `count >= 5`, `abs(sum) >= 1680`, `abs(sum) >= 252 * count`. Filter eerst op oordeel, niet scheef, `startedAt > evidenceStartsAt` en deelname; neem daarna de laatste tien op startdatum. Vergelijk gemiddelden in `top` en `isLopsided` met kruisvermenigvuldiging.
- [ ] **Step 3: Draai de lokale controles** en commit: `Add level suggestion rules`.

### Task 3: Avonden bewaren

**Files:**
- Create: `CourtSplit/Models/PlayedEvening.swift`, `CourtSplit/Models/EveningJournal.swift`, `CourtSplitTests/EveningJournalTests.swift`
- Modify: `App/CourtSplitApp.swift` (container), `Features/PlayersView.swift` en `Features/GroupsView.swift` (verwijderen), `CourtSplitTests/PlayerStoreTests.swift`, `project.pbxproj`

**Interfaces:**
- Consumes: `SkillLevel`, `Player.setLevel`, `TeamVerdict`, `EveningEvidence`, `SuggestionEngine.isLopsided`
- Produces:
```swift
struct EveningPlayer: Codable, Equatable, Identifiable { let id: UUID; var name: String?; var halfPoints: Int?; var positionCodes: [String] }  // name nil = verwijderd
struct EveningTeam: Codable, Equatable { var players: [EveningPlayer]; var totalHalfPoints: Int }
struct EveningAdjustment: Codable, Equatable, Identifiable {
    enum Change: Codable, Equatable { case level(old: Int?, new: Int?), positions(old: [String], new: [String]) }
    let id: UUID; let playerID: UUID; let change: Change
    let previousEvidenceStart: Date?; let fromSuggestion: Bool; var undoneAt: Date?
}
@Model final class PlayedEvening {
    @Attribute(.unique) var id: UUID
    var startedAt: Date; var closedAt: Date?; var groupID: UUID?; var groupName: String?
    var teams: [EveningTeam] { get set }                // JSON in private Data; onleesbaar = []
    var adjustments: [EveningAdjustment] { get set }
    var verdict: TeamVerdict? { get set }               // opgeslagen als Int?: 0 gelijk, n = team n
    var isLopsided: Bool { get }
    var snapshots: [[PlayerSnapshot]] { get }           // verwijderd = "Verwijderde speler", vertaald
    var deletedPlayerIDs: Set<UUID> { get }
}
struct PlayerReview {
    enum Level { case manual(step: Int), acceptSuggestion(step: Int), ignoreSuggestion }
    let playerID: UUID; var level: Level?; var positions: Set<BasketballPosition>?
}
@MainActor struct EveningJournal {
    let context: ModelContext
    func openEvening(groupID: UUID?) throws -> PlayedEvening?
    @discardableResult func start(_ teams: [[PlayerSnapshot]], group: RosterGroup?, at: Date) throws -> PlayedEvening  // vervangt de open avond van die groep
    func swap(_ first: UUID, with second: UUID, in evening: PlayedEvening) throws
    func review(_ evening: PlayedEvening, verdict: TeamVerdict?, players: [PlayerReview], at: Date) throws
    func skip(_ evening: PlayedEvening, at: Date) throws
    func canUndo(_ adjustment: EveningAdjustment) throws -> Bool
    func undo(_ adjustmentID: UUID, in evening: PlayedEvening, at: Date) throws
    func delete(_ evening: PlayedEvening) throws
    func deletePlayer(_ player: Player) throws
    func deleteGroup(_ group: RosterGroup, at: Date) throws
    func evidence(reviewing: PlayedEvening?, verdict: TeamVerdict?) throws -> [EveningEvidence]
}
```

- [ ] **Step 1: Schrijf de tests** met een container in het geheugen:

| Test | Kernassertions |
| --- | --- |
| `testStartReplacesOnlyTheOpenEveningOfThatGroup` | twee starts in groep A en één in B geven één open avond per groep |
| `testSwapUpdatesTotalsAndRefusesDeletedPlayers` | teamtotalen kloppen na de wissel; met een verwijderde speler of binnen één team blijven de teams gelijk |
| `testReviewStepsFromTheCurrentLevel` | start op 3, profiel naar 4, `manual(step: 1)` geeft 4½ en aanpassing `level(old: 8, new: 9)` |
| `testReviewTouchesOnlyTheChosenDuplicateName` | van twee spelers "Sam" wijzigt alleen het gekozen ID |
| `testManualUndoRestoresUnknownAndEvidence` | niveau `nil`, oude `evidenceStartsAt` terug, `undoneAt` gevuld |
| `testUndoingASuggestionStartsNewEvidence` | oud niveau terug, `evidenceStartsAt` gelijk aan het moment van ongedaan maken |
| `testIgnoreRestartsEvidenceWithoutAdjustment` | `evidenceStartsAt` gelijk aan reviewmoment, geen aanpassing |
| `testCannotUndoAfterALaterChange` | `canUndo` is `false` en `undo` verandert niets |
| `testDeletingAPlayerErasesTheirDetails` | naam, niveau en posities leeg, aanpassingen van die speler weg, teamgrootte en totaal gelijk, avond blijft bewijs voor anderen |
| `testDeletingAGroupClosesItsOpenEvening` | `closedAt` gevuld, `verdict` nil, `groupName` bewaard, spelers bestaan nog |
| `testSkipAndDeleteLeavePlayersUnchanged` | geen niveauwijziging; overgeslagen avond heeft geen oordeel |
| `testUnreadableTeamsAreEmptyAndIgnored` | ongeldige JSON geeft `teams == []` en geen bewijs |

Voeg aan `PlayerStoreTests` toe: `testVersion030StoreKeepsGroupsAndAcceptsEvenings`. Maak daarvoor een private `ReleasedRoster` met de `Player` en `RosterGroup` van v0.3.0, inclusief relatie. Controleer spelers, niveau, posities en koppeling na openen, bewaar een avond, open opnieuw en controleer de teams.

- [ ] **Step 2: Implementeer** het model en journaal. Elke schrijvende functie bewaart één keer aan het eind en doet bij een fout `context.rollback()` en gooit de fout door. `evidence` geeft gesloten avonden met leesbare teams, plus `reviewing` met het meegegeven oordeel.
- [ ] **Step 3: Sluit aan.** Voeg `PlayedEvening.self` toe aan de container in de app en in `openStore`. Laat het verwijderen van spelers en groepen via `deletePlayer` en `deleteGroup` lopen, met de bestaande foutmelding.
- [ ] **Step 4: Draai de lokale controles** en commit: `Store played evenings and their feedback`.
- [ ] **Step 5: CI-moment.** Laat een verse subagent de diff van taak 1 tot en met 3 nalopen als compiler. Push daarna de branch en open een concept-PR. Verwacht: beide suites groen.

### Task 4: Avond starten en terugvinden

**Files:**
- Create: `CourtSplit/Features/EveningCard.swift`
- Modify: `Features/TeamResultView.swift`, `Features/AttendanceView.swift`, `CourtSplitUITests/CourtSplitFlowTests.swift`, `.github/workflows/ci.yml`, `Localizable.xcstrings`, `project.pbxproj`

**Interfaces:**
- Consumes: `EveningJournal`, `PlayedEvening`
- Produces:
```swift
TeamResultView(teams: [[PlayerSnapshot]], lockedIDs: Set<UUID> = [], redistribute: (() -> Void)? = nil,
               start: TeamResultStart? = nil, swap: (UUID, UUID) -> Void)
struct TeamResultStart { let hasOpenEvening: Bool; let begin: () -> Void; let reviewFirst: () -> Void }
struct EveningCard: View { let evening: PlayedEvening; let showTeams: () -> Void; let review: () -> Void }
// AttendanceView: één .sheet(item:) met private enum Route: Identifiable { case result, evening, review }
```

- [ ] **Step 1: Schrijf de UI-tests.** `testStartingAnEveningOpensPremiumForFreeUsers`: vier spelers, minimum 2, maak teams, tik `start-evening`, verwacht "Aankoop herstellen". `testPremiumEveningReviewAndUndo`: zelfde start met Premium, herstart de app, verwacht `show-evening` en `review-evening`, open de teams en vind alle vier de spelers. Taak 5 en 6 breiden deze laatste test uit.
- [ ] **Step 2: Breid `ci.yml` uit** zodat `premium_tests` een bash-array met beide Premium-tests is. De premium-suite geeft voor elk `-only-testing:`, de standard-suite voor elk `-skip-testing:`.
- [ ] **Step 3: Bouw het teamscherm.** **We gaan spelen** (`start-evening`) is de hoofdknop, met een slotje en Premium-scherm voor gratis gebruikers. Bij een open avond volgt een dialoog met **Eerst terugblikken**, **Vervang teams** (destructief) en **Annuleer**. **Opnieuw verdelen** ontbreekt als `redistribute` nil is. Spelers in `lockedIDs` zijn niet wisselbaar.
- [ ] **Step 4: Bouw de kaart en koppel `AttendanceView`.** De kaart is de eerste sectie en toont `startedAt` als weekdag, dag en maand in de app-taal, ook als het inmiddels een andere dag is. Starten wist `result` eerst en laat `selectedIDs` staan, zonder de melding "De vorige indeling is vervallen." Een mislukte opslag toont "Opslaan is niet gelukt" en houdt de indeling vast. Verliest de gebruiker Premium, dan sluiten de routes `evening` en `review`.
- [ ] **Step 5: Schrijf unit-test `testCardDateUsesTheStartDay`** voor `EveningCard.dateText(for: Date, locale: Locale, timeZone: TimeZone) -> String`: 22 december 2026 21:00 in `nl_NL`, Europe/Amsterdam bevat "dinsdag 22 december". Zet hem in `EveningJournalTests.swift`.
- [ ] **Step 6: Draai de lokale controles** en commit: `Start and reopen a played evening`.

### Task 5: Terugblik

**Files:**
- Create: `CourtSplit/Features/EveningReviewView.swift`, `CourtSplit/Features/PositionPicker.swift`
- Modify: `Features/PlayerEditor.swift`, `Features/AttendanceView.swift`, `CourtSplitFlowTests.swift`, `Localizable.xcstrings`, `project.pbxproj`

**Interfaces:**
- Consumes: `EveningJournal.review`, `skip`, `evidence`, `SuggestionEngine.top`
- Produces:
```swift
struct PositionPicker: View { @Binding var positions: Set<BasketballPosition> }  // toggles en Allround-regel uit PlayerEditor
struct EveningReviewView: View { let evening: PlayedEvening; let players: [Player]; let finished: (Outcome) -> Void }
enum Outcome { case saved, skipped }
```

- [ ] **Step 1: Breid `testPremiumEveningReviewAndUndo` uit.** Tik `review-evening`, controleer dat `save-review` uit staat, tik `verdict-balanced` en `stronger-Ari Test`, tik `save-review`. De kaart is weg en Spelers toont bij Ari "3½ · Tussen gemiddeld en gevorderd".
- [ ] **Step 2: Verplaats de positiekeuze** naar `PositionPicker`. De identifiers `position-PG` enzovoort blijven gelijk.
- [ ] **Step 3: Bouw het scherm** in de volgorde van de schets in het ontwerp: oordeel, spelers per team, suggesties, **Sla over** en **Bewaar**. Identifiers: `verdict-balanced`, `verdict-team-N`, `stronger-<naam>`, `weaker-<naam>`, `accept-<naam>`, `ignore-<naam>`, `skip-review`, `save-review`. Regels:
  - Titel "Hoe was het dinsdag?" met de weekdag van `startedAt`.
  - Suggesties worden opnieuw berekend bij elk ander oordeel. Een keuze bij een verdwenen suggestie vervalt.
  - Een eigen keuze voor **sterker** of **zwakker** verbergt de suggestie van die speler.
  - Knoppen staan uit als `SkillLevel.stepped` nil geeft. Verwijderde spelers hebben geen knoppen.
  - Gelijke posities als het huidige profiel tellen niet als wijziging.
  - Wegvegen bewaart niets. Bij een opslagfout blijft het scherm met alle keuzes open.
- [ ] **Step 4: Verwerk de uitkomst in `AttendanceView`.** Na `saved` vervalt `result` zonder vervalmelding. Was er een indeling, dan staat er "Maak opnieuw teams met je nieuwe feedback." tot de volgende indeling. Na `skipped` blijft `result` staan.
- [ ] **Step 5: Draai de lokale controles** en commit: `Review an evening and adjust players`.

### Task 6: Geschiedenis

**Files:**
- Create: `CourtSplit/Features/EveningHistoryView.swift`
- Modify: `Features/GroupsView.swift`, `CourtSplitFlowTests.swift`, `Localizable.xcstrings`, `project.pbxproj`

**Interfaces:**
- Consumes: `EveningJournal.undo`, `canUndo`, `delete`
- Produces: `struct EveningHistoryView: View` zonder parameters

- [ ] **Step 1: Breid `testPremiumEveningReviewAndUndo` uit.** Open `evening-history` onder Groepen, open de eerste avond, tik `undo-level-Ari Test`, verwacht "Ongedaan gemaakt" en onder Spelers geen niveau meer bij Ari.
- [ ] **Step 2: Bouw de lijst**, alleen voor Premium: gesloten avonden op `startedAt` aflopend, met datum, groep (`groupName` of "Standaardgroep") en oordeel ("Gelijkwaardig", "Team N te sterk" of "Geen oordeel"). Vegen vraagt bevestiging met "Niveaus en posities blijven staan. Deze avond telt niet meer mee voor suggesties." Zonder avonden staat er een lege toestand.
- [ ] **Step 3: Bouw het detail** met teams en aanpassingen, oud en nieuw naast elkaar. Toon **Maak ongedaan**, "Ongedaan gemaakt" of "Deze speler is later gewijzigd." Bij verlies van Premium keert het scherm terug naar Groepen.
- [ ] **Step 4: Draai de lokale controles** en commit: `Show evening history and undo feedback`.

### Task 7: Teksten, privacy en eindcontrole

**Files:**
- Modify: `Features/PremiumView.swift`, `Features/GroupsView.swift` (privacyscherm), `CourtSplit/Resources/CourtSplit.storekit` (omschrijving), `docs/privacy.md`, `README.md`, `Localizable.xcstrings`

- [ ] **Step 1: Werk de teksten bij** in beide talen. Premium noemt groepen, terugblik en suggesties. Privacy noemt bewaarde avonden, oordelen en aanpassingen, dat alles op het toestel blijft, en dat je avonden via Geschiedenis verwijdert. Houd de in-app omschrijving binnen de limiet van App Store Connect; zoek die op in de documentatie van Apple.
- [ ] **Step 2: Beschrijf in de README** de werking, de suggestieregels, de nieuwe reviewnotitie en deze handmatige controles: update over v0.3.0 met spelers en groepen, app afsluiten tijdens een open avond, terugbetaling simuleren met de terugblik open, VoiceOver en de grootste tekstgrootte.
- [ ] **Step 3: Controleer de vertalingen.** Loop alle nieuwe tekstsleutels uit `git diff main -- '*.swift'` na en bevestig dat elke sleutel in de catalogus een Engelse waarde heeft.
- [ ] **Step 4: Commit** `Document the evening review` en push. Verwacht: beide CI-suites groen, inclusief het Release-archief.
- [ ] **Step 5: Laat de hele branch reviewen**, verwerk de bevindingen en rapporteer welke handmatige controles nog openstaan.

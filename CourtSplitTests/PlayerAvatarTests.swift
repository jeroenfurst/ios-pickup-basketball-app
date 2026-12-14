import XCTest
@testable import CourtSplit

final class PlayerAvatarTests: XCTestCase {
    func testInitialsUseFirstAndLastNameParts() {
        XCTAssertEqual(PlayerAvatar.initials(for: "Noa"), "N")
        XCTAssertEqual(PlayerAvatar.initials(for: "Noa Jansen"), "NJ")
        XCTAssertEqual(PlayerAvatar.initials(for: "Éva van Dijk"), "ÉD")
        XCTAssertEqual(PlayerAvatar.initials(for: "  jean-pierre\t de Smet  "), "JS")
        XCTAssertEqual(PlayerAvatar.initials(for: " \n "), "?")
    }
}

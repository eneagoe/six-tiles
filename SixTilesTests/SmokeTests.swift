import Foundation
import Testing
@testable import SixTiles

@Test func hostAppIsSixTiles() {
    #expect(Bundle.main.bundleIdentifier == "com.eneagoe.SixTiles")
}

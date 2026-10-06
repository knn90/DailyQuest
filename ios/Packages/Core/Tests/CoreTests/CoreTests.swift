import Testing
@testable import Core

@Suite("Core")
struct CoreTests {
    @Test("the Core module builds and links")
    func corePackageBuilds() {
        #expect(Bool(true))
    }
}

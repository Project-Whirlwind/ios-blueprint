import XCTest

/// The template's end-to-end proof: sign in against the mock API, browse the
/// list, open a detail, create an item. If this passes, the walking skeleton
/// works.
final class SmokeTests: XCTestCase {
    @MainActor
    func testSignInBrowseAndCreate() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-mock-api", "-reset-auth", "-disable-animations", "-ui-test"]
        app.launch()

        // Sign in
        let email = app.textFields["login-email"]
        XCTAssertTrue(email.waitForExistence(timeout: 10), "Login screen should appear")
        email.tap()
        email.typeText("demo@example.com")
        // Plain text field under -ui-test; SecureField would summon the
        // "Save Password?" sheet (see LoginView).
        let password = app.textFields["login-password"]
        password.tap()
        password.typeText("password")
        app.buttons["login-submit"].tap()

        // List renders fixture content
        XCTAssertTrue(
            app.navigationBars["Items"].waitForExistence(timeout: 10),
            "List screen should appear after sign-in")
        let firstItem = app.staticTexts["Coffee roaster comparison notes"]
        XCTAssertTrue(ready(firstItem, in: app), "Fixture items should render")
        firstItem.tap()

        // Detail
        let detailBar = app.navigationBars["Detail"]
        XCTAssertTrue(detailBar.waitForExistence(timeout: 5), "Detail should push")
        XCTAssertTrue(app.buttons["edit-item"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["Fellow vs Ikawa home units"].exists)
        let back = detailBar.buttons["BackButton"]
        XCTAssertTrue(ready(back, in: app), "Back button should be tappable")
        back.tap()
        XCTAssertTrue(
            app.navigationBars["Items"].waitForExistence(timeout: 5), "List should return")

        // Create
        let newItem = app.buttons["new-item"]
        XCTAssertTrue(ready(newItem, in: app), "List toolbar should return")
        newItem.tap()
        let title = app.textFields["edit-title"]
        XCTAssertTrue(ready(title, in: app), "Edit form should appear")
        title.tap()
        title.typeText("Smoke test item")
        app.buttons["edit-save"].tap()
        XCTAssertTrue(
            app.staticTexts["Smoke test item"].waitForExistence(timeout: 10),
            "Created item should appear in the list")
    }

    /// Waits until the element is hittable, dismissing the system
    /// "Save Password?" sheet whenever it appears — iOS shows it at
    /// unpredictable times after a SecureField submission, and it swallows
    /// every tap until dismissed.
    @MainActor
    private func ready(
        _ element: XCUIElement, in app: XCUIApplication, timeout: TimeInterval = 10
    ) -> Bool {
        let notNow = app.buttons["Not Now"]
        let deadline = Date().addingTimeInterval(timeout)
        while Date() < deadline {
            if notNow.exists, notNow.isHittable {
                notNow.tap()
            }
            if element.exists, element.isHittable {
                return true
            }
            RunLoop.current.run(until: Date().addingTimeInterval(0.25))
        }
        return element.exists && element.isHittable
    }
}

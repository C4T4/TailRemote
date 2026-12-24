import XCTest

final class SavedCredentialsTests: XCTestCase {
    func testSignInLayoutAndSessionControls() {
        let app = XCUIApplication()
        app.launchArguments = ["--test-credentials", "--reset-credential-test"]
        app.launch()
        let password = app.secureTextFields["remote-password"]
        XCTAssertTrue(password.waitForExistence(timeout: 5))
        let isPad = UIDevice.current.userInterfaceIdiom == .pad
        defer { if isPad { XCUIDevice.shared.orientation = .portrait } }

        if isPad {
            XCUIDevice.shared.orientation = .landscapeLeft
            let rotated = NSPredicate { _, _ in app.frame.width > app.frame.height }
            let ready = XCTNSPredicateExpectation(predicate: rotated, object: app)
            XCTAssertEqual(XCTWaiter.wait(for: [ready], timeout: 6), .completed)
            if app.frame.width >= 900 {
                XCTAssertGreaterThan(password.frame.midX, app.frame.midX)
                XCTAssertTrue(app.buttons["connect-to-mac"].isHittable)
                let preview = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
                preview.name = "iPad sign-in"
                preview.lifetime = .keepAlways
                add(preview)
            }
        }

        password.tap()
        password.typeText("synthetic-ui-password\n")
        let end = app.buttons["End"]
        XCTAssertTrue(end.waitForExistence(timeout: 5))
        let keyboard = app.buttons["Keyboard"]
        XCTAssertTrue(keyboard.isHittable)
        XCTAssertTrue(end.isHittable)
        if isPad {
            XCTAssertLessThanOrEqual(end.frame.maxX - keyboard.frame.minX, 540)
        }
        end.tap()
        XCTAssertTrue(password.waitForExistence(timeout: 5))
    }

    func testMacPickerRestoresMatchingAccountAndPassword() {
        let app = XCUIApplication()
        app.launchArguments = ["--test-credentials", "--reset-credential-test"]
        app.launch()
        let password = app.secureTextFields["remote-password"]
        XCTAssertTrue(password.waitForExistence(timeout: 5))
        password.tap()
        password.typeText("synthetic-ui-password\n")
        let end = app.buttons["End"]
        XCTAssertTrue(end.waitForExistence(timeout: 5))
        end.tap()
        let picker = app.buttons["mac-picker"]
        XCTAssertTrue(picker.waitForExistence(timeout: 5))
        picker.tap()
        app.buttons.matching(NSPredicate(format: "label == %@", "Other Mac")).firstMatch.tap()
        XCTAssertEqual(app.textFields["remote-username"].value as? String, "other-user")
        XCTAssertFalse(app.buttons["connect-to-mac"].isEnabled, "A different Mac must not receive the saved password")
        picker.tap()
        app.buttons.matching(NSPredicate(format: "label == %@", "Test Mac")).firstMatch.tap()
        XCTAssertEqual(app.textFields["remote-username"].value as? String, "test-user")
        XCTAssertTrue(app.buttons["connect-to-mac"].isEnabled)
        picker.tap()
        app.buttons.matching(NSPredicate(format: "label == %@", "Other Mac")).firstMatch.tap()
        app.terminate()
        app.launchArguments = ["--test-credentials"]
        app.launch()
        XCTAssertTrue(picker.waitForExistence(timeout: 5))
        XCTAssertEqual(app.textFields["remote-username"].value as? String, "other-user")
        XCTAssertFalse(app.buttons["connect-to-mac"].isEnabled)
        app.terminate()
    }

    func testSignInOnceThenReconnectAfterRelaunchAndForget() {
        let app = XCUIApplication()
        app.launchArguments = ["--test-credentials", "--reset-credential-test"]
        app.launch()
        let connect = app.buttons["connect-to-mac"]
        XCTAssertTrue(connect.waitForExistence(timeout: 5))
        XCTAssertFalse(connect.isEnabled)

        let password = app.secureTextFields["remote-password"]
        password.tap()
        password.typeText("synthetic-ui-password\n")
        let end = app.buttons["End"]
        XCTAssertTrue(end.waitForExistence(timeout: 5))
        end.tap()
        XCTAssertTrue(connect.waitForExistence(timeout: 5))
        XCTAssertTrue(connect.isEnabled, "Returning from a connection should restore the saved password")

        app.terminate()
        app.launchArguments = ["--test-credentials"]
        app.launch()
        XCTAssertTrue(connect.waitForExistence(timeout: 5))
        XCTAssertTrue(connect.isEnabled, "The password must survive an app restart")
        if !connect.isHittable { app.swipeUp() }
        connect.tap()
        XCTAssertTrue(end.waitForExistence(timeout: 5), "Reconnect without entering any password")
        end.tap()
        XCTAssertTrue(connect.waitForExistence(timeout: 5))

        let remember = app.switches["remember-password"]
        if !remember.isHittable { app.swipeUp() }
        remember.tap()
        XCTAssertEqual(remember.value as? String, "0")
        app.terminate()
        app.launch()
        XCTAssertTrue(connect.waitForExistence(timeout: 5))
        XCTAssertFalse(connect.isEnabled, "Turning Remember off must remove the saved password")
        let rememberAfterRelaunch = app.switches["remember-password"]
        if !rememberAfterRelaunch.isHittable { app.swipeUp() }
        rememberAfterRelaunch.tap()
        XCTAssertFalse(connect.isEnabled, "Re-enabling Remember must not bring back a forgotten password")
        app.terminate()
    }
}

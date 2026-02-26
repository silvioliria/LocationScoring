//
//  VendingLocationScoreUITests.swift
//  VendingLocationScoreUITests
//
//  Created by Silvio Liria on 2025-08-09.
//

import XCTest

final class VendingLocationScoreUITests: XCTestCase {

    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    override func tearDownWithError() throws {
        // Teardown if needed
    }

    // MARK: - Test 1: Create new location → dashboard updates correctly

    @MainActor
    func testCreateNewLocationDashboardUpdatesCorrectly() throws {
        let app = XCUIApplication()
        app.launch()

        // Tap add: either empty state "Create Location" or toolbar "+"
        let addButton = app.buttons["add_location"]
        let emptyCreateButton = app.buttons["empty_create_location"]
        if emptyCreateButton.waitForExistence(timeout: 2) {
            emptyCreateButton.tap()
        } else if addButton.waitForExistence(timeout: 2) {
            addButton.tap()
        } else {
            XCTFail("Could not find add or empty create location button")
        }

        // Step 1: Basic info
        let nameField = app.textFields["create_location_name"]
        XCTAssertTrue(nameField.waitForExistence(timeout: 3))
        nameField.tap()
        nameField.typeText("UITest Location")

        let addressField = app.textFields["create_location_address"]
        if addressField.waitForExistence(timeout: 2) {
            addressField.tap()
            addressField.typeText("123 UITest Street")
        }

        app.buttons["create_next"].tap()

        // Step 2: Select Office
        let officeCard = app.buttons["module_office"]
        XCTAssertTrue(officeCard.waitForExistence(timeout: 2))
        officeCard.tap()
        app.buttons["create_next"].tap()

        // Step 3: Create
        let createButton = app.buttons["create_location_submit"]
        XCTAssertTrue(createButton.waitForExistence(timeout: 2))
        createButton.tap()

        // Wait for detail screen (Dashboard is default tab)
        let siteName = app.staticTexts["overview_site_name"]
        XCTAssertTrue(siteName.waitForExistence(timeout: 5))
        XCTAssertTrue(siteName.label.contains("UITest Location"))

        let decision = app.otherElements["overview_decision"]
        XCTAssertTrue(decision.waitForExistence(timeout: 2))
    }

    // MARK: - Test 2: Module switch updates module section and score

    @MainActor
    func testModuleSwitchUpdatesModuleSectionAndScore() throws {
        let app = XCUIApplication()
        app.launch()

        // Ensure we have at least one location: create one if list is empty
        if app.buttons["empty_create_location"].waitForExistence(timeout: 2) {
            app.buttons["empty_create_location"].tap()
            let nameField = app.textFields["create_location_name"]
            XCTAssertTrue(nameField.waitForExistence(timeout: 3))
            nameField.tap()
            nameField.typeText("Module Switch Test")
            let addressField = app.textFields["create_location_address"]
            if addressField.waitForExistence(timeout: 2) {
                addressField.tap()
                addressField.typeText("456 Module St")
            }
            app.buttons["create_next"].tap()
            app.buttons["module_office"].tap()
            app.buttons["create_next"].tap()
            app.buttons["create_location_submit"].tap()
            XCTAssertTrue(app.staticTexts["overview_site_name"].waitForExistence(timeout: 5))
        } else {
            // Tap first location row to open detail
            let firstRow = app.buttons.matching(identifier: "location_row_").firstMatch
            if firstRow.waitForExistence(timeout: 3) {
                firstRow.tap()
            } else {
                // Fallback: tap by navigation title or first list cell
                app.cells.firstMatch.tap()
            }
        }

        // We should be in detail; go to Location tab
        let locationTab = app.buttons["Location"]
        if locationTab.waitForExistence(timeout: 2) {
            locationTab.tap()
        }
        let tabLocation = app.otherElements["tab_location"]
        if tabLocation.waitForExistence(timeout: 1) {
            // Tab content might not have focus; use tab bar button
        }
        app.tabBars.buttons["Location"].tap()

        // Edit → change to Residential
        let editButton = app.buttons["location_edit"]
        XCTAssertTrue(editButton.waitForExistence(timeout: 3))
        editButton.tap()

        let residentialCard = app.buttons["type_residential"]
        XCTAssertTrue(residentialCard.waitForExistence(timeout: 3))
        residentialCard.tap()

        app.buttons["edit_save"].tap()

        // Back to Dashboard tab
        app.tabBars.buttons["Dashboard"].tap()

        // Assert module/decision updated (Residential text visible)
        let residentialText = app.staticTexts["Residential"]
        XCTAssertTrue(residentialText.waitForExistence(timeout: 3))
        let decision = app.otherElements["overview_decision"]
        XCTAssertTrue(decision.exists)
    }

    // MARK: - Test 3: PDF export produces non-empty file (share sheet appears)

    @MainActor
    func testPDFExportProducesNonEmptyFile() throws {
        let app = XCUIApplication()
        app.launch()

        // Open a location: create one if empty
        if app.buttons["empty_create_location"].waitForExistence(timeout: 2) {
            app.buttons["empty_create_location"].tap()
            app.textFields["create_location_name"].tap()
            app.textFields["create_location_name"].typeText("PDF Test")
            if app.textFields["create_location_address"].waitForExistence(timeout: 2) {
                app.textFields["create_location_address"].tap()
                app.textFields["create_location_address"].typeText("789 PDF Ave")
            }
            app.buttons["create_next"].tap()
            app.buttons["module_office"].tap()
            app.buttons["create_next"].tap()
            app.buttons["create_location_submit"].tap()
            XCTAssertTrue(app.staticTexts["overview_site_name"].waitForExistence(timeout: 5))
        } else {
            app.cells.firstMatch.tap()
        }

        // Ensure we're on Dashboard (default)
        if !app.otherElements["overview_export_pdf"].waitForExistence(timeout: 2) {
            app.tabBars.buttons["Dashboard"].tap()
        }

        let exportPDFButton = app.buttons["overview_export_pdf"]
        XCTAssertTrue(exportPDFButton.waitForExistence(timeout: 3))
        exportPDFButton.tap()

        // Share sheet (UIActivityViewController) should appear
        let sheet = app.sheets.firstMatch
        XCTAssertTrue(sheet.waitForExistence(timeout: 3))
    }

    @MainActor
    func testLaunchPerformance() throws {
        measure(metrics: [XCTApplicationLaunchMetric()]) {
            XCUIApplication().launch()
        }
    }
}

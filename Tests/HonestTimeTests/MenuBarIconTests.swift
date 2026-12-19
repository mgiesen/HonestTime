import AppKit
import Testing
@testable import HonestTime

@MainActor
struct MenuBarIconTests {
    private func writeFile(_ content: String, name: String) throws -> URL {
        let url = temporaryFileURL(name)
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try Data(content.utf8).write(to: url)
        return url
    }

    private let squareSVG = #"<svg xmlns="http://www.w3.org/2000/svg" width="64" height="64" viewBox="0 0 64 64"><rect x="8" y="16" width="48" height="36" fill="black"/></svg>"#
    private let wideSVG = #"<svg xmlns="http://www.w3.org/2000/svg" width="100" height="10" viewBox="0 0 100 10"><rect width="100" height="10" fill="black"/></svg>"#

    @Test func choiceIsPersistedWithBriefcaseAsDefault() {
        let defaults = UserDefaults(suiteName: "HonestTimeTests-\(UUID().uuidString)")!
        #expect(AppSettings(defaults: defaults).menuBarIcon == .briefcase)
        AppSettings(defaults: defaults).setMenuBarIcon(.stopwatch)
        #expect(AppSettings(defaults: defaults).menuBarIcon == .stopwatch)
    }

    @Test func secondsInMenuBarAreOffByDefaultAndPersisted() {
        let defaults = UserDefaults(suiteName: "HonestTimeTests-\(UUID().uuidString)")!
        #expect(!AppSettings(defaults: defaults).showsSecondsInMenuBar)
        AppSettings(defaults: defaults).setShowsSecondsInMenuBar(true)
        #expect(AppSettings(defaults: defaults).showsSecondsInMenuBar)
    }

    @Test func installRejectsFilesThatAreNoReadableSVG() throws {
        let destination = temporaryFileURL("icon.svg")
        let png = try writeFile("not an image", name: "icon.png")
        #expect(throws: CustomMenuBarIcon.InstallError.notSVG) { try CustomMenuBarIcon.install(from: png, to: destination) }
        let broken = try writeFile("not an svg", name: "broken.svg")
        #expect(throws: CustomMenuBarIcon.InstallError.unreadable) { try CustomMenuBarIcon.install(from: broken, to: destination) }
        #expect(!CustomMenuBarIcon.exists(at: destination))
    }

    @Test func installedSVGIsScaledToMenuBarHeightAsTemplate() throws {
        let destination = temporaryFileURL("icon.svg")
        try CustomMenuBarIcon.install(from: writeFile(squareSVG, name: "square.svg"), to: destination)
        let image = try #require(CustomMenuBarIcon.load(from: destination))
        #expect(image.size == NSSize(width: 18, height: 18))
        #expect(image.isTemplate)
    }

    @Test func choosingTheStoredFileItselfKeepsIt() throws {
        let destination = temporaryFileURL("icon.svg")
        try CustomMenuBarIcon.install(from: writeFile(squareSVG, name: "square.svg"), to: destination)
        try CustomMenuBarIcon.install(from: destination, to: destination)
        #expect(CustomMenuBarIcon.load(from: destination) != nil)
    }

    @Test func wideSVGKeepsItsAspectRatioAndReplacesThePreviousOne() throws {
        let destination = temporaryFileURL("icon.svg")
        try CustomMenuBarIcon.install(from: writeFile(squareSVG, name: "square.svg"), to: destination)
        try CustomMenuBarIcon.install(from: writeFile(wideSVG, name: "wide.svg"), to: destination)
        let image = try #require(CustomMenuBarIcon.load(from: destination))
        #expect(image.size.width == CustomMenuBarIcon.maximumWidth)
        #expect(abs(image.size.height - CustomMenuBarIcon.maximumWidth / 10) < 0.001, "100 × 10 SVG keeps 10 : 1")
    }
}

import XCTest

@MainActor
final class Driver: XCTestCase {
    private let app = XCUIApplication(bundleIdentifier: "co.kndev.DailyQuest")
    private let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")
    private let env = ProcessInfo.processInfo.environment

    func test() throws {
        guard let inbox = env["DQ_INBOX"] else { return XCTFail("DQ_INBOX not set: run the Driver through dq") }
        serve(inbox: URL(fileURLWithPath: inbox))
    }

    private func serve(inbox: URL) {
        let request = inbox.appendingPathComponent("cmd")
        let response = inbox.appendingPathComponent("out")
        let staging = inbox.appendingPathComponent("out.tmp")
        while true {
            guard let line = try? String(contentsOf: request, encoding: .utf8) else {
                Thread.sleep(forTimeInterval: 0.05)
                continue
            }
            try? FileManager.default.removeItem(at: request)
            if line.trimmingCharacters(in: .whitespacesAndNewlines) == "quit" { return }
            try? run(line).write(to: staging, atomically: true, encoding: .utf8)
            try? FileManager.default.moveItem(at: staging, to: response)
        }
    }

    private func run(_ line: String) -> String {
        let parts = line.trimmingCharacters(in: .whitespacesAndNewlines).components(separatedBy: "\t")
        let args = Array(parts.dropFirst())
        switch parts.first {
        case "tree": return tree()
        case "value": return args.first.map(value) ?? "error: usage value <label-prefix>"
        case "tap": return args.first.map { tap($0, type: args.count > 1 ? args[1] : "Button") } ?? "error: usage tap <label> [type]"
        case "type": return args.count == 2 ? type(args[1], into: args[0]) : "error: usage type <field-label> <text>"
        case "alert": return alert()
        case "alert-tap": return args.first.map(alertTap) ?? "error: usage alert-tap <button>"
        case "state": return "state: \(app.state.rawValue)"
        default: return "error: unknown command \(line)"
        }
    }

    private func elements() -> [any XCUIElementSnapshot] {
        guard let root = try? app.snapshot() else { return [] }
        var found: [any XCUIElementSnapshot] = []
        var stack: [any XCUIElementSnapshot] = [root]
        while let node = stack.popLast() {
            guard node.elementType != .keyboard else { continue }
            found.append(node)
            stack.append(contentsOf: node.children.reversed())
        }
        return found
    }

    private func tree() -> String {
        guard app.state == .runningForeground else { return "error: app not in foreground (state \(app.state.rawValue))" }
        return elements()
            .filter { !$0.label.isEmpty || ($0.value as? String).map { !$0.isEmpty } == true || $0.placeholderValue.map { !$0.isEmpty } == true }
            .map { node in
                let line = "\(Self.typeName(node.elementType)) | \(node.label) | \((node.value as? String) ?? "")"
                return node.placeholderValue.map { $0.isEmpty ? line : "\(line) | placeholder: \($0)" } ?? line
            }
            .joined(separator: "\n")
    }

    private func value(_ prefix: String) -> String {
        guard let hit = elements().first(where: { $0.label.hasPrefix(prefix) }) else {
            return "error: no element whose label starts with \"\(prefix)\""
        }
        return "\(hit.label) = \((hit.value as? String) ?? "")"
    }

    private func tap(_ label: String, type: String) -> String {
        let element = app.descendants(matching: Self.type(named: type)).matching(NSPredicate(format: "label == %@", label)).firstMatch
        guard element.waitForExistence(timeout: 5) else { return "error: could not find \(type) \"\(label)\"" }
        element.tap()
        return "tapped: \(label)"
    }

    private func type(_ text: String, into label: String) -> String {
        let field = app.descendants(matching: .any).matching(NSPredicate(format: "(elementType == %d OR elementType == %d) AND (label == %@ OR placeholderValue == %@)", XCUIElement.ElementType.textField.rawValue, XCUIElement.ElementType.textView.rawValue, label, label)).firstMatch
        guard field.waitForExistence(timeout: 5) else { return "error: could not find text field \"\(label)\"" }
        field.tap()
        field.typeText(text)
        return "typed: \(text)"
    }

    private func alert() -> String {
        let alert = springboard.alerts.firstMatch
        guard alert.exists else { return "alert: none" }
        let buttons = alert.buttons.allElementsBoundByIndex.map(\.label)
        return "alert: \(alert.label) | \(buttons.joined(separator: ", "))"
    }

    private func alertTap(_ button: String) -> String {
        let target = springboard.alerts.firstMatch.buttons[button]
        guard target.waitForExistence(timeout: 5) else { return "error: no system alert with button \"\(button)\"" }
        target.tap()
        return "tapped alert: \(button)"
    }

    private static let names: [(XCUIElement.ElementType, String)] = [
        (.button, "Button"), (.staticText, "StaticText"), (.cell, "Cell"), (.textField, "TextField"),
        (.switch, "Switch"), (.image, "Image"), (.navigationBar, "NavigationBar"), (.tabBar, "TabBar"),
        (.other, "Other"), (.window, "Window"), (.application, "Application"), (.collectionView, "CollectionView"),
        (.scrollView, "ScrollView"), (.table, "Table"), (.progressIndicator, "ProgressIndicator"), (.link, "Link"),
        (.textView, "TextView"), (.alert, "Alert"), (.sheet, "Sheet"), (.datePicker, "DatePicker"), (.segmentedControl, "SegmentedControl"),
    ]

    private static func typeName(_ type: XCUIElement.ElementType) -> String {
        names.first { $0.0 == type }?.1 ?? "Type\(type.rawValue)"
    }

    private static func type(named name: String) -> XCUIElement.ElementType {
        names.first { $0.1 == name }?.0 ?? .any
    }
}

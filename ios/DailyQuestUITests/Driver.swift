import XCTest

@MainActor
final class Driver: XCTestCase {
    private let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")
    private var app: XCUIApplication!

    private struct DriverError: Error {
        let message: String
    }

    func test() throws {
        let env = ProcessInfo.processInfo.environment
        guard let inbox = env["DQ_INBOX"], let bundle = env["DQ_BUNDLE"] else {
            return XCTFail("DQ_INBOX or DQ_BUNDLE not set: run the Driver through dq")
        }
        app = XCUIApplication(bundleIdentifier: bundle)
        serve(inbox: URL(fileURLWithPath: inbox))
    }

    private func serve(inbox: URL) {
        let files = FileManager.default
        let request = inbox.appendingPathComponent("cmd")
        let response = inbox.appendingPathComponent("out")
        let staging = inbox.appendingPathComponent("out.tmp")
        files.createFile(atPath: inbox.appendingPathComponent("ready").path, contents: nil)
        while true {
            guard let line = try? String(contentsOf: request, encoding: .utf8) else {
                Thread.sleep(forTimeInterval: 0.05)
                continue
            }
            try? files.removeItem(at: request)
            let parts = line.trimmingCharacters(in: .whitespacesAndNewlines).components(separatedBy: "\t")
            guard parts.count > 1 else { continue }
            let (seq, command) = (parts[0], Array(parts.dropFirst()))
            if command == ["quit"] { return }
            let reply = answer(command)
            try? "\(seq)\n\(reply)".write(to: staging, atomically: true, encoding: .utf8)
            try? files.removeItem(at: response)
            try? files.moveItem(at: staging, to: response)
        }
    }

    private func answer(_ command: [String]) -> String {
        let args = Array(command.dropFirst())
        do {
            switch command.first {
            case "tree": return try tree()
            case "value": return try args.first.map(value) ?? "error: usage value <label-prefix>"
            case "tap": return try args.first.map { try tap($0, type: args.count > 1 ? args[1] : "Button") } ?? "error: usage tap <label> [type]"
            case "type": return args.count == 2 ? type(args[1], into: args[0]) : "error: usage type <field-label> <text>"
            case "alert": return alert()
            case "alert-tap": return args.first.map(alertTap) ?? "error: usage alert-tap <button>"
            default: return "error: unknown command \(command.joined(separator: " "))"
            }
        } catch {
            return "error: \((error as? DriverError)?.message ?? error.localizedDescription)"
        }
    }

    private func snapshotElements() throws -> [any XCUIElementSnapshot] {
        guard app.state == .runningForeground else { throw DriverError(message: "app not in foreground (state \(app.state.rawValue))") }
        let root: any XCUIElementSnapshot
        do { root = try app.snapshot() } catch { throw DriverError(message: "snapshot failed: \(error.localizedDescription)") }
        var found: [any XCUIElementSnapshot] = []
        var stack: [any XCUIElementSnapshot] = [root]
        while let node = stack.popLast() {
            guard node.elementType != .keyboard else { continue }
            found.append(node)
            stack.append(contentsOf: node.children.reversed())
        }
        return found
    }

    private func tree() throws -> String {
        try snapshotElements()
            .filter { !$0.label.isEmpty || ($0.value as? String).map { !$0.isEmpty } == true || $0.placeholderValue.map { !$0.isEmpty } == true }
            .map { node in
                let line = "\(Self.typeName(node.elementType)) | \(node.label) | \((node.value as? String) ?? "")"
                return node.placeholderValue.map { $0.isEmpty ? line : "\(line) | placeholder: \($0)" } ?? line
            }
            .joined(separator: "\n")
    }

    private func value(_ prefix: String) throws -> String {
        guard let hit = try snapshotElements().first(where: { $0.label.hasPrefix(prefix) }) else {
            return "error: no element whose label starts with \"\(prefix)\""
        }
        return "\(hit.label) = \((hit.value as? String) ?? "")"
    }

    private func tap(_ label: String, type: String) throws -> String {
        guard let elementType = Self.type(named: type) else {
            throw DriverError(message: "unknown type \(type); use one from dq tree")
        }
        let element = app.descendants(matching: elementType).matching(NSPredicate(format: "label == %@", label)).firstMatch
        guard element.waitForExistence(timeout: 5) else { return "error: could not find \(type) \"\(label)\"" }
        guard Self.waitUntilHittable(element, timeout: 5) else { return "error: \(type) \"\(label)\" exists but is not hittable" }
        try target(of: element, type: elementType).tap()
        return "tapped: \(label)"
    }

    private func target(of element: XCUIElement, type: XCUIElement.ElementType) throws -> XCUIElement {
        guard type == .switch else { return element }
        let control = element.switches.firstMatch
        guard control.exists else { throw DriverError(message: "Switch \"\(element.label)\" has no switch control inside it") }
        return control
    }

    private func type(_ text: String, into label: String) -> String {
        let field = app.descendants(matching: .any).matching(Self.textInput(labelOrPlaceholder: label)).firstMatch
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
        let alert = springboard.alerts.firstMatch
        guard alert.exists else { return "error: no system alert is up" }
        let target = alert.buttons[button]
        guard target.exists else { return "error: the system alert has no button \"\(button)\"" }
        target.tap()
        return "tapped alert: \(button)"
    }

    private static func waitUntilHittable(_ element: XCUIElement, timeout: TimeInterval) -> Bool {
        let hittable = XCTNSPredicateExpectation(predicate: NSPredicate(format: "isHittable == true"), object: element)
        return XCTWaiter().wait(for: [hittable], timeout: timeout) == .completed
    }

    private static func textInput(labelOrPlaceholder label: String) -> NSPredicate {
        let types = [XCUIElement.ElementType.textField, .secureTextField, .searchField, .textView].map { NSPredicate(format: "elementType == %d", $0.rawValue) }
        let named = NSPredicate(format: "label == %@ OR placeholderValue == %@", label, label)
        return NSCompoundPredicate(andPredicateWithSubpredicates: [NSCompoundPredicate(orPredicateWithSubpredicates: types), named])
    }

    private static let typeNames: [(XCUIElement.ElementType, String)] = [
        (.button, "Button"), (.staticText, "StaticText"), (.cell, "Cell"), (.textField, "TextField"),
        (.secureTextField, "SecureTextField"), (.searchField, "SearchField"), (.textView, "TextView"),
        (.switch, "Switch"), (.toggle, "Toggle"), (.slider, "Slider"), (.stepper, "Stepper"),
        (.image, "Image"), (.icon, "Icon"), (.navigationBar, "NavigationBar"), (.tabBar, "TabBar"),
        (.other, "Other"), (.window, "Window"), (.application, "Application"), (.collectionView, "CollectionView"),
        (.scrollView, "ScrollView"), (.table, "Table"), (.progressIndicator, "ProgressIndicator"), (.link, "Link"),
        (.alert, "Alert"), (.sheet, "Sheet"), (.datePicker, "DatePicker"), (.picker, "Picker"), (.pickerWheel, "PickerWheel"),
        (.segmentedControl, "SegmentedControl"), (.menu, "Menu"), (.menuItem, "MenuItem"), (.toolbar, "Toolbar"),
    ]

    private static func typeName(_ type: XCUIElement.ElementType) -> String {
        typeNames.first { $0.0 == type }?.1 ?? "Type\(type.rawValue)"
    }

    private static func type(named name: String) -> XCUIElement.ElementType? {
        if let known = typeNames.first(where: { $0.1 == name })?.0 { return known }
        return name.hasPrefix("Type") ? UInt(name.dropFirst(4)).flatMap { XCUIElement.ElementType(rawValue: $0) } : nil
    }
}

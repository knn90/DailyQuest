import XCTest

@MainActor
final class Driver: XCTestCase {
    private let app = XCUIApplication(bundleIdentifier: "co.kndev.DailyQuest")
    private let env = ProcessInfo.processInfo.environment

    func test() throws {
        if let inbox = env["DQ_INBOX"] {
            serve(inbox: URL(fileURLWithPath: inbox))
        } else {
            let out = env["DQ_OUT"].map { URL(fileURLWithPath: $0) }
            let reply = run(env["DQ_CMD"] ?? "tree")
            if let out { try reply.write(to: out, atomically: true, encoding: .utf8) } else { print(reply) }
        }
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
        case "state": return "state: \(app.state.rawValue)"
        default: return "error: unknown command \(line)"
        }
    }

    private func elements() -> [any XCUIElementSnapshot] {
        guard let root = try? app.snapshot() else { return [] }
        var found: [any XCUIElementSnapshot] = []
        var stack: [any XCUIElementSnapshot] = [root]
        while let node = stack.popLast() {
            found.append(node)
            stack.append(contentsOf: node.children.reversed())
        }
        return found
    }

    private func tree() -> String {
        guard app.state == .runningForeground else { return "error: app not in foreground (state \(app.state.rawValue))" }
        return elements()
            .filter { !$0.label.isEmpty || ($0.value as? String).map { !$0.isEmpty } == true }
            .map { "\(Self.typeName($0.elementType)) | \($0.label) | \(($0.value as? String) ?? "")" }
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

    private static let names: [(XCUIElement.ElementType, String)] = [
        (.button, "Button"), (.staticText, "StaticText"), (.cell, "Cell"), (.textField, "TextField"),
        (.switch, "Switch"), (.image, "Image"), (.navigationBar, "NavigationBar"), (.tabBar, "TabBar"),
        (.other, "Other"), (.window, "Window"), (.application, "Application"), (.collectionView, "CollectionView"),
        (.scrollView, "ScrollView"), (.table, "Table"), (.progressIndicator, "ProgressIndicator"), (.link, "Link"),
    ]

    private static func typeName(_ type: XCUIElement.ElementType) -> String {
        names.first { $0.0 == type }?.1 ?? "Type\(type.rawValue)"
    }

    private static func type(named name: String) -> XCUIElement.ElementType {
        names.first { $0.1 == name }?.0 ?? .any
    }
}

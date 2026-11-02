// PROTOTYPE #337, never merge: three Schedule section layouts in the editor, switched by the floating bar. Local state only; Save ignores it.
#if DEBUG
import Core
import SwiftUI

enum ProtoVariant: String, CaseIterable {
    case a = "A"
    case b = "B"
    case c = "C"

    var name: String {
        switch self {
        case .a: "Toggle stays"
        case .b: "One row"
        case .c: "Presets"
        }
    }
}

enum ProtoUnit: String, CaseIterable, Identifiable {
    case day = "Day"
    case week = "Week"
    case month = "Month"
    case year = "Year"

    var id: String { rawValue }

    func phrase(_ count: Int) -> String {
        count == 1 ? rawValue.lowercased() : "\(rawValue.lowercased())s"
    }

    var component: Calendar.Component {
        switch self {
        case .day: .day
        case .week: .weekOfYear
        case .month: .month
        case .year: .year
        }
    }
}

struct ProtoDraft: Equatable {
    var count = 1
    var unit = ProtoUnit.day
    var weekdays: Set<Weekday> = []
    var startDay = Date()

    var isEveryDay: Bool { count == 1 && unit == .day }
    var picksWeekdays: Bool { count == 1 && unit == .week }
    var showsStartDay: Bool { !isEveryDay && !picksWeekdays }

    var repeatsLabel: String {
        if isEveryDay { return "Every day" }
        return count == 1 ? "Every \(unit.phrase(1))" : "Every \(count) \(unit.phrase(count))"
    }

    var summary: String {
        if isEveryDay { return "Every day" }
        if picksWeekdays {
            let days = Weekday.allCases.filter(weekdays.contains).map { Calendar.current.shortStandaloneWeekdaySymbols[$0.rawValue - 1] }
            return days.isEmpty ? "Pick at least one day." : "Every \(days.joined(separator: ", "))"
        }
        switch unit {
        case .day: return "\(repeatsLabel), from \(startDay.formatted(.dateTime.month().day()))"
        case .week: return "\(repeatsLabel) on \(startDay.formatted(.dateTime.weekday(.wide)))"
        case .month: return "\(repeatsLabel) on day \(Calendar.current.component(.day, from: startDay))"
        case .year: return "\(repeatsLabel) on \(startDay.formatted(.dateTime.month().day()))"
        }
    }

    var nextDays: [Date] {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        if isEveryDay { return [] }
        if picksWeekdays {
            return (0..<28)
                .compactMap { calendar.date(byAdding: .day, value: $0, to: today) }
                .filter { day in weekdays.contains { $0.rawValue == calendar.component(.weekday, from: day) } }
                .prefix(3)
                .map { $0 }
        }
        let start = calendar.startOfDay(for: startDay)
        return (0..<2_000)
            .compactMap { calendar.date(byAdding: unit.component, value: $0 * count, to: start) }
            .filter { $0 >= today }
            .prefix(3)
            .map { $0 }
    }

    var isNotScheduledToday: Bool {
        guard !isEveryDay else { return false }
        return !Calendar.current.isDateInToday(nextDays.first ?? .distantPast)
    }

    var debugState: String {
        let days = Weekday.allCases.filter(weekdays.contains).map(\.rawValue).map(String.init).joined(separator: ",")
        return "count=\(count) unit=\(unit.rawValue) days=[\(days)] start=\(startDay.formatted(.dateTime.month().day().year()))"
    }

    mutating func seedWeekdayIfNeeded() {
        guard picksWeekdays, weekdays.isEmpty,
              let today = Weekday.allCases.first(where: { $0.rawValue == Calendar.current.component(.weekday, from: Date()) })
        else { return }
        weekdays = [today]
    }

    mutating func toggle(_ day: Weekday) {
        if weekdays.contains(day) { weekdays.remove(day) } else { weekdays.insert(day) }
    }
}

struct ScheduleSectionPrototype: View {
    @Binding var draft: ProtoDraft
    let variant: ProtoVariant

    var body: some View {
        switch variant {
        case .a: VariantA(draft: $draft)
        case .b: VariantB(draft: $draft)
        case .c: VariantC(draft: $draft)
        }
    }
}

private struct VariantA: View {
    @Binding var draft: ProtoDraft

    var body: some View {
        Section("Schedule") {
            Toggle("Every day", isOn: Binding(
                get: { draft.isEveryDay },
                set: { isOn in
                    draft.count = 1
                    draft.unit = isOn ? .day : .week
                    draft.seedWeekdayIfNeeded()
                }
            ))
            if !draft.isEveryDay {
                Picker("Unit", selection: Binding(
                    get: { draft.unit },
                    set: { unit in
                        draft.unit = unit
                        if unit == .day { draft.count = max(draft.count, 2) }
                        draft.seedWeekdayIfNeeded()
                    }
                )) {
                    ForEach(ProtoUnit.allCases) { Text($0.rawValue).tag($0) }
                }
                .pickerStyle(.segmented)
                Stepper(draft.repeatsLabel, value: Binding(
                    get: { draft.count },
                    set: { draft.count = $0; draft.seedWeekdayIfNeeded() }
                ), in: (draft.unit == .day ? 2 : 1)...99)
                ProtoDetails(draft: $draft)
            }
            ProtoFootnote(draft: draft)
        }
    }
}

private struct VariantB: View {
    @Environment(\.theme) private var theme
    @Binding var draft: ProtoDraft
    @State private var isExpanded = false

    var body: some View {
        Section("Schedule") {
            Button {
                withAnimation { isExpanded.toggle() }
            } label: {
                LabeledContent("Repeats") {
                    Text(draft.repeatsLabel)
                        .foregroundStyle(isExpanded ? theme.colors.accent : theme.colors.textSecondary)
                }
                .foregroundStyle(theme.colors.textPrimary)
            }
            if isExpanded {
                HStack(spacing: 0) {
                    Text("Every")
                    Picker("Count", selection: Binding(
                        get: { draft.count },
                        set: { draft.count = $0; draft.seedWeekdayIfNeeded() }
                    )) {
                        ForEach(1...99, id: \.self) { Text("\($0)").tag($0) }
                    }
                    .pickerStyle(.wheel)
                    Picker("Unit", selection: Binding(
                        get: { draft.unit },
                        set: { draft.unit = $0; draft.seedWeekdayIfNeeded() }
                    )) {
                        ForEach(ProtoUnit.allCases) { Text($0.phrase(draft.count)).tag($0) }
                    }
                    .pickerStyle(.wheel)
                }
            }
            if !draft.isEveryDay {
                ProtoDetails(draft: $draft)
            }
            ProtoFootnote(draft: draft)
        }
    }
}

private struct VariantC: View {
    @Environment(\.theme) private var theme
    @Binding var draft: ProtoDraft

    var body: some View {
        Section("Schedule") {
            NavigationLink {
                ProtoPresetList(draft: $draft)
            } label: {
                LabeledContent("Repeats", value: draft.repeatsLabel)
            }
            if !draft.isEveryDay {
                ProtoDetails(draft: $draft)
            }
            ProtoFootnote(draft: draft)
        }
    }
}

private struct ProtoPresetList: View {
    @Environment(\.theme) private var theme
    @Binding var draft: ProtoDraft

    private let presets: [(count: Int, unit: ProtoUnit)] = [
        (1, .day), (1, .week), (2, .week), (1, .month), (3, .month), (6, .month), (1, .year),
    ]

    var body: some View {
        Form {
            Section {
                ForEach(Array(presets.enumerated()), id: \.offset) { _, preset in
                    Button {
                        draft.count = preset.count
                        draft.unit = preset.unit
                        draft.seedWeekdayIfNeeded()
                    } label: {
                        HStack {
                            Text(label(preset)).foregroundStyle(theme.colors.textPrimary)
                            Spacer()
                            if draft.count == preset.count, draft.unit == preset.unit {
                                Image(systemName: "checkmark").foregroundStyle(theme.colors.accent)
                            }
                        }
                    }
                }
            }
            Section("Custom") {
                Picker("Unit", selection: Binding(
                    get: { draft.unit },
                    set: { draft.unit = $0; draft.seedWeekdayIfNeeded() }
                )) {
                    ForEach(ProtoUnit.allCases) { Text($0.rawValue).tag($0) }
                }
                .pickerStyle(.segmented)
                Stepper(draft.repeatsLabel, value: Binding(
                    get: { draft.count },
                    set: { draft.count = $0; draft.seedWeekdayIfNeeded() }
                ), in: 1...99)
            }
        }
        .navigationTitle("Repeats")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func label(_ preset: (count: Int, unit: ProtoUnit)) -> String {
        preset.count == 1 ? "Every \(preset.unit.phrase(1))" : "Every \(preset.count) \(preset.unit.phrase(preset.count))"
    }
}

private struct ProtoDetails: View {
    @Binding var draft: ProtoDraft

    var body: some View {
        if draft.picksWeekdays {
            WeekdayPicker(
                isSelected: { draft.weekdays.contains($0) },
                onToggle: { draft.toggle($0) }
            )
        }
        if draft.showsStartDay {
            DatePicker("Starts", selection: $draft.startDay, displayedComponents: .date)
        }
    }
}

private struct ProtoFootnote: View {
    @Environment(\.theme) private var theme
    let draft: ProtoDraft

    var body: some View {
        if !draft.isEveryDay {
            VStack(alignment: .leading, spacing: theme.spacing.xs) {
                Text(draft.summary)
                if !draft.nextDays.isEmpty {
                    Text("Next: " + draft.nextDays.map { $0.formatted(.dateTime.month().day().year()) }.joined(separator: " · "))
                }
                if draft.isNotScheduledToday {
                    Text("Not scheduled today")
                }
            }
            .font(theme.fonts.caption)
            .foregroundStyle(theme.colors.textSecondary)
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier("protoFootnote")
        }
    }
}

struct ProtoVariantBar: View {
    @Binding var variant: ProtoVariant
    let state: String

    var body: some View {
        VStack(spacing: 2) {
            HStack(spacing: 16) {
                Button { step(-1) } label: { Image(systemName: "chevron.left") }
                    .accessibilityLabel("Previous variant")
                Text("\(variant.rawValue) (\(variant.name))").bold()
                Button { step(1) } label: { Image(systemName: "chevron.right") }
                    .accessibilityLabel("Next variant")
            }
            Text(state).font(.caption2).monospaced().lineLimit(1).minimumScaleFactor(0.5)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
        .foregroundStyle(.white)
        .background(Capsule().fill(.black))
        .padding(.bottom, 4)
    }

    private func step(_ delta: Int) {
        let all = ProtoVariant.allCases
        let index = all.firstIndex(of: variant) ?? 0
        variant = all[(index + delta + all.count) % all.count]
    }
}
#endif

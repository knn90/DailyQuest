// PROTOTYPE #337, never merge: Schedule section layouts in the editor, switched by the floating bar. Local state only; Save ignores it. A–C are in commit 693e4ce.
#if DEBUG
import Core
import SwiftUI

enum ProtoVariant: String, CaseIterable {
    case one = "D1"
    case several = "D2"

    var name: String {
        switch self {
        case .one: "One weekday"
        case .several: "Several weekdays"
        }
    }
}

enum ProtoUnit: String, CaseIterable, Identifiable {
    case day = "Day"
    case week = "Week"
    case month = "Month"
    case year = "Year"

    var id: String { rawValue }

    var chip: String {
        switch self {
        case .day: "Daily"
        case .week: "Weekly"
        case .month: "Monthly"
        case .year: "Yearly"
        }
    }

    func phrase(_ count: Int) -> String {
        count == 1 ? rawValue.lowercased() : "\(rawValue.lowercased())s"
    }
}

struct ProtoDraft: Equatable {
    var count = 1
    var unit = ProtoUnit.day
    var weekdays: Set<Weekday> = []
    var startDay = Calendar.current.startOfDay(for: Date())
    var severalWeekdays = false

    var isEveryDay: Bool { count == 1 && unit == .day }
    var picksWeekdays: Bool { count == 1 && unit == .week }
    var picksSeveralEveryNWeeks: Bool { severalWeekdays && count > 1 && unit == .week }
    var showsStartDay: Bool { !isEveryDay && !picksWeekdays }

    private var weekdayList: String {
        Weekday.allCases.filter(weekdays.contains).map { Calendar.current.shortStandaloneWeekdaySymbols[$0.rawValue - 1] }.joined(separator: ", ")
    }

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
        if picksSeveralEveryNWeeks {
            return weekdays.isEmpty ? "Pick at least one day." : "\(repeatsLabel) on \(weekdayList), from \(startDay.formatted(.dateTime.weekday().month().day()))"
        }
        switch unit {
        case .day: return "\(repeatsLabel), from \(startDay.formatted(.dateTime.month().day()))"
        case .week: return "\(repeatsLabel) on \(startDay.formatted(.dateTime.weekday(.wide)))"
        case .month: return "\(repeatsLabel) on day \(Calendar.current.component(.day, from: startDay))"
        case .year: return "\(repeatsLabel) on \(startDay.formatted(.dateTime.month(.wide).day()))"
        }
    }

    func occurs(on date: Date) -> Bool {
        let calendar = Calendar.current
        let day = calendar.startOfDay(for: date)
        if isEveryDay { return true }
        if picksWeekdays { return weekdays.contains { $0.rawValue == calendar.component(.weekday, from: day) } }
        let start = calendar.startOfDay(for: startDay)
        guard day >= start else { return false }
        if picksSeveralEveryNWeeks {
            let days = calendar.dateComponents([.day], from: start, to: day).day ?? 0
            let weekday = calendar.component(.weekday, from: day)
            return (days / 7) % count == 0 && weekdays.contains { $0.rawValue == weekday }
        }
        switch unit {
        case .day, .week:
            let days = calendar.dateComponents([.day], from: start, to: day).day ?? 0
            return days % (unit == .day ? count : count * 7) == 0
        case .month, .year:
            let a = calendar.dateComponents([.year, .month], from: start)
            let b = calendar.dateComponents([.year, .month], from: day)
            let months = (b.year! - a.year!) * 12 + (b.month! - a.month!)
            let step = unit == .month ? count : count * 12
            guard months % step == 0 else { return false }
            return calendar.date(byAdding: .month, value: months, to: start).map { calendar.isDate($0, inSameDayAs: day) } ?? false
        }
    }

    func upcoming(_ limit: Int) -> [Date] {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        return (0..<(366 * 3))
            .lazy
            .compactMap { calendar.date(byAdding: .day, value: $0, to: today) }
            .filter(occurs)
            .prefix(limit)
            .map { $0 }
    }

    var isNotScheduledToday: Bool { !occurs(on: Date()) }

    var debugState: String {
        let days = Weekday.allCases.filter(weekdays.contains).map { String($0.rawValue) }.joined(separator: ",")
        return "count=\(count) unit=\(unit.rawValue) days=[\(days)] start=\(startDay.formatted(.dateTime.month().day().year()))"
    }

    mutating func seedWeekdayIfNeeded() {
        guard picksWeekdays || picksSeveralEveryNWeeks, weekdays.isEmpty else { return }
        weekdays = [Self.weekday(of: Date())]
    }

    mutating func toggle(_ day: Weekday) {
        if weekdays.contains(day) { weekdays.remove(day) } else { weekdays.insert(day) }
    }

    static func weekday(of date: Date) -> Weekday {
        Weekday(rawValue: Calendar.current.component(.weekday, from: date)) ?? .monday
    }
}

struct ScheduleSectionPrototype: View {
    @Binding var draft: ProtoDraft
    @Binding var isEditingRepeat: Bool
    let variant: ProtoVariant

    var body: some View {
        VariantD(draft: $draft)
            .onAppear { draft.severalWeekdays = variant == .several }
            .onChange(of: variant) { _, new in
                draft.severalWeekdays = new == .several
                draft.seedWeekdayIfNeeded()
            }
    }
}

// MARK: - D: Unit chips

private struct VariantD: View {
    @Environment(\.theme) private var theme
    @Binding var draft: ProtoDraft

    var body: some View {
        Section("Schedule") {
            HStack(spacing: theme.spacing.sm) {
                ForEach(ProtoUnit.allCases) { unit in
                    ProtoChip(title: unit.chip, isSelected: draft.unit == unit) {
                        draft.unit = unit
                        draft.count = 1
                        draft.seedWeekdayIfNeeded()
                    }
                }
            }
            .padding(.vertical, theme.spacing.xs)
            Stepper(draft.repeatsLabel, value: Binding(
                get: { draft.count },
                set: { draft.count = $0; draft.seedWeekdayIfNeeded() }
            ), in: 1...99)
            switch draft.unit {
            case .day:
                if draft.count > 1 {
                    DatePicker("Starts", selection: $draft.startDay, displayedComponents: .date)
                }
            case .week:
                if draft.picksWeekdays {
                    WeekdayPicker(isSelected: { draft.weekdays.contains($0) }, onToggle: { draft.toggle($0) })
                } else if draft.picksSeveralEveryNWeeks {
                    WeekdayPicker(isSelected: { draft.weekdays.contains($0) }, onToggle: { draft.toggle($0) })
                    DatePicker("Starts", selection: $draft.startDay, displayedComponents: .date)
                } else {
                    WeekdayPicker(
                        isSelected: { ProtoDraft.weekday(of: draft.startDay) == $0 },
                        onToggle: { draft.startDay = nextDate(on: $0) }
                    )
                }
            case .month:
                DayOfMonthGrid(selected: Calendar.current.component(.day, from: draft.startDay)) {
                    draft.startDay = nextDate(dayOfMonth: $0)
                }
            case .year:
                DatePicker("On", selection: $draft.startDay, displayedComponents: .date)
            }
            ProtoFootnote(draft: draft)
        }
    }

    private func nextDate(on weekday: Weekday) -> Date {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        return (0..<7).compactMap { calendar.date(byAdding: .day, value: $0, to: today) }
            .first { calendar.component(.weekday, from: $0) == weekday.rawValue } ?? today
    }

    private func nextDate(dayOfMonth: Int) -> Date {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        for offset in 0..<12 {
            guard let month = calendar.date(byAdding: .month, value: offset, to: today),
                  let range = calendar.range(of: .day, in: .month, for: month),
                  range.count >= dayOfMonth else { continue }
            var parts = calendar.dateComponents([.year, .month], from: month)
            parts.day = dayOfMonth
            if let date = calendar.date(from: parts), date >= today { return date }
        }
        return today
    }
}

private struct ProtoChip: View {
    @Environment(\.theme) private var theme
    let title: String
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(theme.fonts.caption)
                .frame(maxWidth: .infinity, minHeight: 36)
                .background(Capsule().fill(isSelected ? theme.colors.accent : theme.colors.textSecondary.opacity(0.12)))
                .foregroundStyle(isSelected ? theme.colors.background : theme.colors.textPrimary)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
    }
}

private struct DayOfMonthGrid: View {
    @Environment(\.theme) private var theme
    let selected: Int
    let onTap: (Int) -> Void

    var body: some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 4), count: 7), spacing: 4) {
            ForEach(1...31, id: \.self) { day in
                Button { onTap(day) } label: {
                    Text("\(day)")
                        .font(theme.fonts.caption)
                        .frame(maxWidth: .infinity, minHeight: 36)
                        .background(Circle().fill(day == selected ? theme.colors.accent : Color.clear))
                        .foregroundStyle(day == selected ? theme.colors.background : theme.colors.textPrimary)
                        .contentShape(Circle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Day \(day)")
            }
        }
        .padding(.vertical, theme.spacing.xs)
    }
}

// MARK: - E: Calendar

private struct VariantE: View {
    @Environment(\.theme) private var theme
    @Binding var draft: ProtoDraft
    @State private var month = Calendar.current.startOfDay(for: Date())

    var body: some View {
        Section("Schedule") {
            HStack(spacing: theme.spacing.sm) {
                Text("Every")
                Spacer()
                Button { setCount(draft.count - 1) } label: { Image(systemName: "minus.circle.fill") }
                    .disabled(draft.count == 1)
                    .accessibilityLabel("Fewer")
                Text("\(draft.count)").monospacedDigit().frame(minWidth: 24)
                Button { setCount(draft.count + 1) } label: { Image(systemName: "plus.circle.fill") }
                    .accessibilityLabel("More")
                Picker("Unit", selection: Binding(
                    get: { draft.unit },
                    set: { draft.unit = $0; draft.seedWeekdayIfNeeded() }
                )) {
                    ForEach(ProtoUnit.allCases) { Text($0.phrase(draft.count)).tag($0) }
                }
                .labelsHidden()
                .pickerStyle(.menu)
            }
            .buttonStyle(.borderless)
            .font(theme.fonts.body)
            MonthGrid(
                month: $month,
                isFilled: draft.occurs,
                isStart: { draft.showsStartDay && Calendar.current.isDate($0, inSameDayAs: draft.startDay) },
                onTap: tap
            )
            ProtoFootnote(draft: draft, hint: hint)
        }
    }

    private var hint: String {
        if draft.isEveryDay { return "Every day is filled. Raise the count or change the unit." }
        if draft.picksWeekdays { return "Tap a day to add or remove that weekday." }
        return "Tap a day to start there."
    }

    private func setCount(_ value: Int) {
        draft.count = min(max(value, 1), 99)
        draft.seedWeekdayIfNeeded()
    }

    private func tap(_ day: Date) {
        if draft.picksWeekdays {
            draft.toggle(ProtoDraft.weekday(of: day))
        } else if draft.showsStartDay {
            draft.startDay = day
        }
    }
}

private struct MonthGrid: View {
    @Environment(\.theme) private var theme
    @Binding var month: Date
    let isFilled: (Date) -> Bool
    let isStart: (Date) -> Bool
    let onTap: (Date) -> Void

    private var calendar: Calendar { .current }

    var body: some View {
        VStack(spacing: theme.spacing.sm) {
            HStack {
                Button { shift(-1) } label: { Image(systemName: "chevron.left") }
                    .accessibilityLabel("Previous month")
                Spacer()
                Text(month.formatted(.dateTime.month(.wide).year())).font(theme.fonts.bodyEmphasized)
                Spacer()
                Button { shift(1) } label: { Image(systemName: "chevron.right") }
                    .accessibilityLabel("Next month")
            }
            .buttonStyle(.borderless)
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 2), count: 7), spacing: 2) {
                ForEach(0..<7, id: \.self) { index in
                    Text(calendar.veryShortStandaloneWeekdaySymbols[(index + calendar.firstWeekday - 1) % 7])
                        .font(theme.fonts.caption)
                        .foregroundStyle(theme.colors.textSecondary)
                }
                ForEach(Array(cells.enumerated()), id: \.offset) { _, day in
                    if let day {
                        cell(day)
                    } else {
                        Color.clear.frame(height: 36)
                    }
                }
            }
        }
        .padding(.vertical, theme.spacing.xs)
    }

    private func cell(_ day: Date) -> some View {
        let filled = isFilled(day)
        let today = calendar.isDateInToday(day)
        return Button { onTap(day) } label: {
            Text("\(calendar.component(.day, from: day))")
                .font(theme.fonts.caption)
                .frame(maxWidth: .infinity, minHeight: 36)
                .background(Circle().fill(filled ? theme.colors.accent : Color.clear))
                .overlay(Circle().stroke(theme.colors.textPrimary, lineWidth: isStart(day) ? 2 : 0))
                .overlay(alignment: .bottom) {
                    if today { Capsule().fill(theme.colors.textPrimary).frame(width: 10, height: 2).offset(y: -3) }
                }
                .foregroundStyle(filled ? theme.colors.background : theme.colors.textPrimary)
                .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(day.formatted(.dateTime.month().day()) + (filled ? ", repeats" : ""))
    }

    private var cells: [Date?] {
        guard let first = calendar.date(from: calendar.dateComponents([.year, .month], from: month)),
              let range = calendar.range(of: .day, in: .month, for: first) else { return [] }
        let lead = (calendar.component(.weekday, from: first) - calendar.firstWeekday + 7) % 7
        let days = range.compactMap { calendar.date(byAdding: .day, value: $0 - 1, to: first) }
        return Array(repeating: nil, count: lead) + days
    }

    private func shift(_ delta: Int) {
        if let next = calendar.date(byAdding: .month, value: delta, to: month) { month = next }
    }
}

// MARK: - F: Sheet + upcoming

private struct VariantF: View {
    @Environment(\.theme) private var theme
    @Binding var draft: ProtoDraft
    @Binding var isEditing: Bool

    var body: some View {
        Section("Schedule") {
            Button { isEditing = true } label: {
                LabeledContent("Repeats") {
                    HStack(spacing: theme.spacing.xs) {
                        Text(draft.summary).multilineTextAlignment(.trailing)
                        Image(systemName: "chevron.right").font(theme.fonts.caption)
                    }
                    .foregroundStyle(theme.colors.textSecondary)
                }
                .foregroundStyle(theme.colors.textPrimary)
            }
            if !draft.isEveryDay {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: theme.spacing.sm) {
                        ForEach(draft.upcoming(4), id: \.self) { day in
                            VStack(spacing: 0) {
                                Text(day.formatted(.dateTime.weekday(.abbreviated)))
                                Text(day.formatted(.dateTime.month(.abbreviated).day())).bold()
                                if !Calendar.current.isDate(day, equalTo: Date(), toGranularity: .year) {
                                    Text(day.formatted(.dateTime.year()))
                                }
                            }
                            .font(theme.fonts.caption)
                            .padding(.horizontal, theme.spacing.md)
                            .padding(.vertical, theme.spacing.sm)
                            .background(
                                RoundedRectangle(cornerRadius: theme.radius.card, style: .continuous)
                                    .fill(theme.colors.accent.opacity(Calendar.current.isDateInToday(day) ? 1 : 0.15))
                            )
                            .foregroundStyle(Calendar.current.isDateInToday(day) ? theme.colors.background : theme.colors.textPrimary)
                        }
                    }
                }
                .accessibilityLabel("Upcoming: " + draft.upcoming(4).map { $0.formatted(.dateTime.month().day().year()) }.joined(separator: ", "))
                if draft.isNotScheduledToday {
                    Text("Not scheduled today")
                        .font(theme.fonts.caption)
                        .foregroundStyle(theme.colors.textSecondary)
                }
            }
        }
    }
}

struct RepeatSheet: View {
    @Environment(\.theme) private var theme
    @Environment(\.dismiss) private var dismiss
    @Binding var draft: ProtoDraft

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Text(draft.summary).font(theme.fonts.headline)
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
                    .frame(height: 140)
                }
                if draft.picksWeekdays {
                    Section("On") {
                        WeekdayPicker(isSelected: { draft.weekdays.contains($0) }, onToggle: { draft.toggle($0) })
                    }
                }
                if draft.showsStartDay {
                    Section("Starts") {
                        DatePicker("Starts", selection: $draft.startDay, displayedComponents: .date)
                            .datePickerStyle(.graphical)
                    }
                }
            }
            .navigationTitle("Repeats")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } }
            }
        }
    }
}

// MARK: - Shared

private struct ProtoFootnote: View {
    @Environment(\.theme) private var theme
    let draft: ProtoDraft
    var hint: String?

    var body: some View {
        VStack(alignment: .leading, spacing: theme.spacing.xs) {
            if let hint { Text(hint) }
            if !draft.isEveryDay {
                Text(draft.summary)
                Text("Next: " + draft.upcoming(4).map { $0.formatted(.dateTime.weekday().month().day()) }.joined(separator: " · "))
                if draft.isNotScheduledToday { Text("Not scheduled today") }
            }
        }
        .font(theme.fonts.caption)
        .foregroundStyle(theme.colors.textSecondary)
        .accessibilityElement(children: .combine)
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

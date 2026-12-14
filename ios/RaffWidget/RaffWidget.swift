import SwiftUI
import WidgetKit

private let appGroupId = "group.com.hsmsoftware.raff"

private enum NightShelfPalette {
    static let navy = Color(red: 0x10 / 255.0, green: 0x0B / 255.0, blue: 0x20 / 255.0)
    static let coral = Color(red: 0xEF / 255.0, green: 0x82 / 255.0, blue: 0x62 / 255.0)
    static let amber = Color(red: 0xE8 / 255.0, green: 0xA3 / 255.0, blue: 0x3D / 255.0)
    static let cream = Color(red: 0xF3 / 255.0, green: 0xE5 / 255.0, blue: 0xD0 / 255.0)
    static let wood = Color(red: 0x8A / 255.0, green: 0x5A / 255.0, blue: 0x33 / 255.0)
}

struct RaffEntry: TimelineEntry {
    let date: Date
    let currentBook: String
    let goalText: String
}

struct RaffTimelineProvider: TimelineProvider {
    func placeholder(in context: Context) -> RaffEntry {
        RaffEntry(
            date: Date(),
            currentBook: "Raff — رفّ",
            goalText: "خلّصت 0 من 12 السنة دي"
        )
    }

    func getSnapshot(in context: Context, completion: @escaping (RaffEntry) -> Void) {
        completion(loadEntry())
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<RaffEntry>) -> Void) {
        let entry = loadEntry()
        let nextUpdate = Calendar.current.date(byAdding: .hour, value: 1, to: Date()) ?? Date()
        completion(Timeline(entries: [entry], policy: .after(nextUpdate)))
    }

    private func loadEntry() -> RaffEntry {
        let defaults = UserDefaults(suiteName: appGroupId)
        let book = defaults?.string(forKey: "current_book")?.trimmingCharacters(in: .whitespacesAndNewlines)
        let goal = defaults?.string(forKey: "goal_text")?.trimmingCharacters(in: .whitespacesAndNewlines)
        return RaffEntry(
            date: Date(),
            currentBook: (book?.isEmpty == false ? book! : "Raff — رفّ"),
            goalText: (goal?.isEmpty == false ? goal! : "رفّك اللي شايل كل كتبك")
        )
    }
}

struct RaffWidgetEntryView: View {
    var entry: RaffEntry

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 6) {
                Image(systemName: "books.vertical.fill")
                    .font(.caption.weight(.bold))
                    .foregroundColor(NightShelfPalette.coral)
                Text("Raff — رفّ")
                    .font(.caption.weight(.bold))
                    .foregroundColor(NightShelfPalette.amber)
            }
            Spacer(minLength: 2)
            Text(entry.currentBook)
                .font(.subheadline.weight(.semibold))
                .foregroundColor(NightShelfPalette.cream)
                .lineLimit(2)
            Text(entry.goalText)
                .font(.caption2)
                .foregroundColor(NightShelfPalette.cream.opacity(0.75))
                .lineLimit(2)
            RoundedRectangle(cornerRadius: 2)
                .fill(NightShelfPalette.wood)
                .frame(height: 3)
        }
        .padding(12)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(NightShelfPalette.navy)
    }
}

@main
struct RaffWidget: Widget {
    let kind: String = "RaffWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: RaffTimelineProvider()) { entry in
            if #available(iOS 17.0, *) {
                RaffWidgetEntryView(entry: entry)
                    .containerBackground(NightShelfPalette.navy, for: .widget)
            } else {
                RaffWidgetEntryView(entry: entry)
            }
        }
        .configurationDisplayName("Raff — رفّ")
        .description("Current book and yearly reading goal from your shelf.")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}

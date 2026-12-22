import SwiftUI

struct ContentView: View {
    var body: some View {
        TabView {
            AdhkarListView(title: "أذكار الصباح", icon: "sunrise.fill", items: AdhkarData.morning)
                .tabItem { Label("الصباح", systemImage: "sunrise.fill") }
            AdhkarListView(title: "أذكار المساء", icon: "moon.stars.fill", items: AdhkarData.evening)
                .tabItem { Label("المساء", systemImage: "moon.stars.fill") }
            DuasView()
                .tabItem { Label("الأدعية", systemImage: "hands.sparkles.fill") }
            SettingsView()
                .tabItem { Label("الإعدادات", systemImage: "gearshape.fill") }
        }
        .tint(.teal)
    }
}

struct AdhkarListView: View {
    let title: String
    let icon: String
    let items: [Dhikr]
    @State private var counts: [UUID: Int] = [:]

    private var doneCount: Int {
        items.filter { (counts[$0.id] ?? 0) >= $0.repeatCount }.count
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    ProgressView(value: Double(doneCount), total: Double(items.count))
                        .tint(.teal)
                    Text("أنجزت \(doneCount) من \(items.count)")
                        .font(.subheadline).foregroundStyle(.secondary)
                    ForEach(items) { item in
                        DhikrCard(item: item, count: counts[item.id] ?? 0) {
                            let current = counts[item.id] ?? 0
                            if current < item.repeatCount {
                                counts[item.id] = current + 1
                                UIImpactFeedbackGenerator(style: .light).impactOccurred()
                            }
                        }
                    }
                    Button("إعادة البدء") { counts = [:] }
                        .buttonStyle(.bordered)
                        .padding(.vertical, 8)
                }
                .padding()
            }
            .navigationTitle(title)
            .background(Color(.systemGroupedBackground))
        }
    }
}

struct DhikrCard: View {
    let item: Dhikr
    let count: Int
    let onTap: () -> Void
    private var done: Bool { count >= item.repeatCount }

    var body: some View {
        Button(action: onTap) {
            VStack(alignment: .leading, spacing: 10) {
                Text(item.text)
                    .font(.body)
                    .multilineTextAlignment(.leading)
                    .foregroundStyle(.primary)
                HStack {
                    Text(item.virtue)
                        .font(.caption).foregroundStyle(.secondary)
                    Spacer()
                    Text(done ? "✓ تم" : "\(count) / \(item.repeatCount)")
                        .font(.headline)
                        .foregroundStyle(done ? .green : .teal)
                        .padding(.horizontal, 12).padding(.vertical, 4)
                        .background((done ? Color.green : Color.teal).opacity(0.12), in: Capsule())
                }
            }
            .padding()
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 16))
            .opacity(done ? 0.65 : 1)
        }
        .buttonStyle(.plain)
    }
}

struct DuasView: View {
    @State private var index = Int.random(in: 0..<AdhkarData.duas.count)

    var body: some View {
        NavigationStack {
            VStack(spacing: 24) {
                Spacer()
                Image(systemName: "hands.sparkles.fill")
                    .font(.system(size: 44)).foregroundStyle(.teal)
                Text(AdhkarData.duas[index])
                    .font(.title3).fontWeight(.medium)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal)
                Button {
                    withAnimation { index = Int.random(in: 0..<AdhkarData.duas.count) }
                } label: {
                    Label("دعاء آخر", systemImage: "arrow.triangle.2.circlepath")
                }
                .buttonStyle(.borderedProminent).tint(.teal)
                Spacer()
                List {
                    Section("كل الأدعية") {
                        ForEach(AdhkarData.duas, id: \.self) { dua in
                            Text(dua).font(.body)
                        }
                    }
                }
                .frame(maxHeight: 320)
            }
            .navigationTitle("الأدعية")
        }
    }
}

struct SettingsView: View {
    @AppStorage("morningOn") private var morningOn = true
    @AppStorage("eveningOn") private var eveningOn = true
    @AppStorage("duasOn") private var duasOn = true
    @AppStorage("morningHour") private var morningHour = 6
    @AppStorage("eveningHour") private var eveningHour = 17
    @AppStorage("duaInterval") private var duaInterval = 3

    var body: some View {
        NavigationStack {
            Form {
                Section("تذكير الأذكار") {
                    Toggle("أذكار الصباح", isOn: $morningOn)
                    if morningOn {
                        Stepper("الساعة: \(morningHour):00", value: $morningHour, in: 3...11)
                    }
                    Toggle("أذكار المساء", isOn: $eveningOn)
                    if eveningOn {
                        Stepper("الساعة: \(eveningHour):00", value: $eveningHour, in: 13...22)
                    }
                }
                Section("إشعارات الأدعية أثناء اليوم") {
                    Toggle("تفعيل إشعارات الأدعية", isOn: $duasOn)
                    if duasOn {
                        Stepper("كل \(duaInterval) ساعات", value: $duaInterval, in: 1...6)
                        Text("تصلك أدعية من 8 صباحًا حتى 10 مساءً")
                            .font(.caption).foregroundStyle(.secondary)
                    }
                }
                Section {
                    Button("حفظ وتطبيق الإشعارات") {
                        NotificationManager.shared.schedule()
                    }
                }
            }
            .navigationTitle("الإعدادات")
            .onChange(of: morningOn) { _ in NotificationManager.shared.schedule() }
            .onChange(of: eveningOn) { _ in NotificationManager.shared.schedule() }
            .onChange(of: duasOn) { _ in NotificationManager.shared.schedule() }
            .onChange(of: morningHour) { _ in NotificationManager.shared.schedule() }
            .onChange(of: eveningHour) { _ in NotificationManager.shared.schedule() }
            .onChange(of: duaInterval) { _ in NotificationManager.shared.schedule() }
        }
    }
}

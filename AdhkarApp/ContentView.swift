import SwiftUI
import AVFoundation

extension Font {
    static func main(_ size: CGFloat, bold: Bool = false) -> Font {
        .custom(bold ? "IBMPlexSansArabic-Bold" : "IBMPlexSansArabic-Regular", size: size)
    }
    static func classic(_ size: CGFloat, bold: Bool = false) -> Font {
        .custom(bold ? "Amiri-Bold" : "Amiri-Regular", size: size)
    }
}

let bgGradient = LinearGradient(colors: [Color(red: 0.04, green: 0.13, blue: 0.16),
                                         Color(red: 0.02, green: 0.07, blue: 0.10)],
                                startPoint: .top, endPoint: .bottom)
let accent = Color(red: 0.85, green: 0.72, blue: 0.42)


struct ContentView: View {
    var body: some View {
        TabView {
            AdhkarPagerView(title: "أذكار الصباح", kind: "morning", items: AdhkarData.morning)
                .tabItem { Label("الصباح", systemImage: "sunrise.fill") }
            AdhkarPagerView(title: "أذكار المساء", kind: "evening", items: AdhkarData.evening)
                .tabItem { Label("المساء", systemImage: "moon.stars.fill") }
            DuasView()
                .tabItem { Label("الأدعية", systemImage: "hands.sparkles.fill") }
            SettingsView()
                .tabItem { Label("الإعدادات", systemImage: "gearshape.fill") }
        }
        .tint(accent)
        .preferredColorScheme(.dark)
    }
}

struct AdhkarPagerView: View {
    let title: String
    let kind: String
    let items: [Dhikr]
    @State private var page = 0
    @State private var counts: [Int: Int] = [:]
    @State private var doneToday = false
    @ObservedObject private var player = AdhkarPlayer.shared

    private var item: Dhikr { items[page] }
    private var count: Int { counts[page] ?? 0 }
    private var finishedAll: Bool { items.indices.allSatisfy { (counts[$0] ?? 0) >= items[$0].repeatCount } }

    var body: some View {
        ZStack {
            bgGradient.ignoresSafeArea()
            VStack(spacing: 16) {
                Text(title).font(.main(26, bold: true)).foregroundStyle(.white)
                Text("\(page + 1) من \(items.count)")
                    .font(.main(15)).foregroundStyle(.white.opacity(0.6))
                ProgressView(value: Double(page + 1), total: Double(items.count))
                    .tint(accent).padding(.horizontal, 40)

                Spacer()
                ScrollView {
                    VStack(spacing: 18) {
                        Text(item.text)
                            .font(.classic(30))
                            .foregroundStyle(.white)
                            .multilineTextAlignment(.center)
                            .lineSpacing(10)
                        Text(item.virtue)
                            .font(.main(15)).foregroundStyle(accent)
                            .multilineTextAlignment(.center)
                    }
                    .padding(.horizontal, 24)
                }
                Spacer()

                HStack(spacing: 12) {
                    Button {
                        player.toggle(kind: kind, track: item.track)
                    } label: {
                        Label(player.playingKey == "\(kind)-\(item.track)" ? "إيقاف الصوت" : "اسمع بصوت العفاسي",
                              systemImage: player.playingKey == "\(kind)-\(item.track)" ? "stop.circle.fill" : "speaker.wave.2.fill")
                            .font(.main(17, bold: true))
                    }
                    .buttonStyle(.bordered).tint(accent)
                    Toggle("متتابع", isOn: $player.sequential)
                        .font(.main(15, bold: true)).foregroundStyle(.white)
                        .fixedSize()
                }

                Text(count >= item.repeatCount ? "✓ تم" : "\(count) / \(item.repeatCount)")
                    .font(.main(34, bold: true))
                    .foregroundStyle(count >= item.repeatCount ? .green : .white)
                Text("اضغط أي مكان في الشاشة للعدّ")
                    .font(.main(13)).foregroundStyle(.white.opacity(0.5))

                HStack(spacing: 14) {
                    Button("السابق") { if page > 0 { page -= 1; if player.isPlaying { player.play(kind: kind, track: items[page].track) } } }
                        .font(.main(16, bold: true)).buttonStyle(.bordered).tint(.white)
                        .disabled(page == 0)
                    Button(page == items.count - 1 ? "الأخير" : "التالي") {
                        if page < items.count - 1 {
                            page += 1
                            if player.isPlaying { player.play(kind: kind, track: items[page].track) }
                        }
                    }
                    .font(.main(16, bold: true)).buttonStyle(.borderedProminent).tint(accent)
                    .disabled(page == items.count - 1)
                }

                Button(doneToday ? "✓ قريتها اليوم" : "قريتها") {
                    NotificationManager.shared.markDone(kind)
                    doneToday = true
                }
                .font(.main(17, bold: true))
                .buttonStyle(.borderedProminent)
                .tint(doneToday ? .green : accent)
                .padding(.bottom, 8)
            }
            .padding(.top, 12)
        }
        .contentShape(Rectangle())
        .onTapGesture {
            if count < item.repeatCount {
                counts[page] = count + 1
                UIImpactFeedbackGenerator(style: .light).impactOccurred()
                if count + 1 >= item.repeatCount {
                    UINotificationFeedbackGenerator().notificationOccurred(.success)
                    if page < items.count - 1 {
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.45) { page += 1 }
                    }
                }
            }
        }
        .onAppear {
            doneToday = NotificationManager.shared.isDone(kind)
            player.onAdvance = {
                if page < items.count - 1 {
                    page += 1
                    player.play(kind: kind, track: items[page].track)
                }
            }
            player.preload(kind: kind, track: item.track)
            if page + 1 < items.count { player.preload(kind: kind, track: items[page + 1].track) }
        }
        .onChange(of: page) { _ in
            if page + 1 < items.count { player.preload(kind: kind, track: items[page + 1].track) }
        }
        .onChange(of: finishedAll) { done in
            if done {
                NotificationManager.shared.markDone(kind)
                doneToday = true
            }
        }
    }
}

struct DuasView: View {
    @State private var index = Int.random(in: 0..<AdhkarData.duas.count)
    @ObservedObject private var player = AdhkarPlayer.shared

    var body: some View {
        ZStack {
            bgGradient.ignoresSafeArea()
            VStack(spacing: 24) {
                Text("الأدعية").font(.main(26, bold: true)).foregroundStyle(.white)
                Spacer()
                Image(systemName: "hands.sparkles.fill")
                    .font(.system(size: 44)).foregroundStyle(accent)
                ScrollView {
                    Text(AdhkarData.duas[index])
                        .font(.classic(30))
                        .foregroundStyle(.white)
                        .multilineTextAlignment(.center)
                        .lineSpacing(10)
                        .padding(.horizontal, 24)
                }
                HStack(spacing: 14) {
                    Button {
                        player.speakDua(AdhkarData.duas[index])
                    } label: {
                        Label("اسمع الدعاء", systemImage: "speaker.wave.2.fill")
                            .font(.main(16, bold: true))
                    }
                    .buttonStyle(.bordered).tint(accent)
                    Button {
                        let wasPlaying = player.isPlaying
                        withAnimation { index = Int.random(in: 0..<AdhkarData.duas.count) }
                        if wasPlaying { player.speakDua(AdhkarData.duas[index]) }
                    } label: {
                        Label("دعاء آخر", systemImage: "arrow.triangle.2.circlepath")
                            .font(.main(16, bold: true))
                    }
                    .buttonStyle(.borderedProminent).tint(accent)
                }
                Spacer()
            }
            .padding(.top, 12)
        }
    }
}

struct SettingsView: View {
    @AppStorage("morningOn") private var morningOn = true
    @AppStorage("eveningOn") private var eveningOn = true
    @AppStorage("duasOn") private var duasOn = true
    @AppStorage("morningHour") private var morningHour = 6
    @AppStorage("eveningHour") private var eveningHour = 17

    var body: some View {
        NavigationStack {
            Form {
                Section("تذكير الأذكار كل ربع ساعة") {
                    Toggle("أذكار الصباح", isOn: $morningOn)
                    if morningOn {
                        Stepper("تبدأ الساعة: \(morningHour):00", value: $morningHour, in: 3...11)
                    }
                    Toggle("أذكار المساء", isOn: $eveningOn)
                    if eveningOn {
                        Stepper("تبدأ الساعة: \(eveningHour):00", value: $eveningHour, in: 13...22)
                    }
                    Text("يذكّرك كل ربع ساعة حتى تعلّم «قريتها» داخل التطبيق")
                        .font(.caption).foregroundStyle(.secondary)
                }
                Section("إشعارات الأدعية") {
                    Toggle("دعاء كل ربع ساعة", isOn: $duasOn)
                    Text("تصلك أدعية من 8 صباحًا حتى 10 مساءً")
                        .font(.caption).foregroundStyle(.secondary)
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
        }
    }
}

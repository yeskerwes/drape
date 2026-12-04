import SwiftUI

struct TodayView: View {
    @EnvironmentObject private var store: WardrobeStore

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                weatherCard
                Text("Today's look").font(.title3.weight(.bold))
                if let today = store.today, let top = today.top {
                    HStack(alignment: .top, spacing: 12) {
                        MannequinView(gender: store.gender, top: top.item, bottom: today.bottom?.item, shoes: today.shoes?.item)
                            .frame(width: 130, height: 290)
                            .padding(6)
                            .background(Theme.stageGradient, in: RoundedRectangle(cornerRadius: 18))
                        VStack(alignment: .leading, spacing: 10) {
                            ForEach([today.top, today.bottom, today.shoes].compactMap { $0 }, id: \.item.id) { s in
                                ItemRow(item: s.item)
                            }
                            Text(today.explanation)
                                .font(.footnote).foregroundStyle(Theme.deep)
                                .padding(10).background(Color(hex: "#EEF4FB"), in: RoundedRectangle(cornerRadius: 14))
                            Spacer(minLength: 0)
                        }
                    }
                    .padding(14)
                    .background(.white, in: RoundedRectangle(cornerRadius: 24))
                } else {
                    ContentUnavailableView("No look yet", systemImage: "camera",
                                           description: Text("Snap your first top to get today's outfit."))
                }
            }
            .padding(20)
        }
        .background(Theme.paper.ignoresSafeArea())
        .navigationTitle("Good morning")
        .refreshable { await store.refresh() }
    }

    private var weatherCard: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text("Weather now").font(.caption).opacity(0.85)
                Text(store.today.map { "\(Int($0.weather.temperatureC.rounded()))°" } ?? "—")
                    .font(.system(size: 44, weight: .bold))
                Text(store.today?.weather.description ?? "Loading…").font(.subheadline)
            }
            Spacer()
            Image(systemName: "cloud.snow").font(.system(size: 48))
        }
        .foregroundStyle(.white)
        .padding(20)
        .background(Theme.brandGradient, in: RoundedRectangle(cornerRadius: 24))
    }
}

struct ItemRow: View {
    let item: Item
    var body: some View {
        HStack(spacing: 10) {
            RoundedRectangle(cornerRadius: 8).fill(Color(hex: item.colorHex))
                .frame(width: 26, height: 26)
                .overlay(RoundedRectangle(cornerRadius: 8).stroke(.black.opacity(0.1)))
            VStack(alignment: .leading, spacing: 0) {
                Text(item.title).font(.subheadline.weight(.semibold))
                Text(item.isBasic ? "Basic" : "Yours").font(.caption).foregroundStyle(Theme.soft)
            }
        }
    }
}

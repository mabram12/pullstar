import SwiftUI

struct LevelSelectView: View {
    @EnvironmentObject private var progress: PlayerProgress
    @Binding var path: [Route]

    private let columns = Array(repeating: GridItem(.flexible(), spacing: 12), count: 4)

    var body: some View {
        ZStack {
            Theme.background.ignoresSafeArea()
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    ForEach(LevelPack.allCases) { pack in
                        packSection(pack)
                    }
                }
                .padding()
            }
        }
        .navigationTitle("Levels")
        .navigationBarTitleDisplayMode(.inline)
    }

    @ViewBuilder
    private func packSection(_ pack: LevelPack) -> some View {
        let levels = LevelLibrary.levels(in: pack)
        let earned = levels.reduce(0) { $0 + progress.best($1.id) }
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(pack.title).font(.title2.bold())
                Spacer()
                Image(systemName: "star.fill").foregroundStyle(Theme.spark)
                Text("\(earned)/\(levels.count * 3)").font(.subheadline.monospacedDigit())
            }
            if pack == .deepField && !progress.hasDeepField {
                Button { path.append(.store) } label: {
                    HStack {
                        Image(systemName: "lock.fill")
                        VStack(alignment: .leading) {
                            Text("Unlock Deep Field").font(.headline)
                            Text("12 harder levels: fixed wells, bumpers, no-place zones and the final box.")
                                .font(.caption).foregroundStyle(.white.opacity(0.7))
                        }
                        Spacer()
                        Image(systemName: "chevron.right")
                    }
                    .padding()
                    .background(RoundedRectangle(cornerRadius: 14).fill(Theme.attract.opacity(0.25)))
                    .overlay(RoundedRectangle(cornerRadius: 14).stroke(Theme.attract, lineWidth: 1))
                }
                .buttonStyle(.plain)
            }
            LazyVGrid(columns: columns, spacing: 12) {
                ForEach(levels) { level in
                    let open = progress.isUnlocked(level)
                    Button {
                        if open { path.append(.game(level.id)) }
                    } label: {
                        VStack(spacing: 6) {
                            if open {
                                Text("\(level.id)").font(.title3.bold().monospacedDigit())
                                StarRow(count: progress.best(level.id), size: 9)
                            } else {
                                Image(systemName: "lock.fill").font(.title3)
                                    .foregroundStyle(.white.opacity(0.35))
                            }
                        }
                        .frame(maxWidth: .infinity, minHeight: 68)
                        .background(RoundedRectangle(cornerRadius: 14).fill(Theme.card))
                        .overlay(
                            RoundedRectangle(cornerRadius: 14)
                                .stroke(progress.best(level.id) == 3 ? Theme.spark : Theme.accent.opacity(open ? 0.5 : 0.1), lineWidth: 1)
                        )
                    }
                    .buttonStyle(.plain)
                    .disabled(!open)
                }
            }
        }
    }
}

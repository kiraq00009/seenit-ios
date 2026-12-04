import SwiftUI

/// ترحيب أصليّ (~3 ثواني): جدار بوسترات مائل، العين تنرسم، تغمّض، وتصير ✓، وبعدها الاسم.
struct SplashView: View {
    let done: () -> Void
    @State private var posters: [URL] = []
    @State private var wall = false
    @State private var eye: CGFloat = 0
    @State private var check: CGFloat = 0
    @State private var blink: CGFloat = 1
    @State private var tile = false
    @State private var word = false
    @State private var finished = false

    var body: some View {
        ZStack {
            C.bg.ignoresSafeArea()
            // جدار البوسترات
            GeometryReader { g in
                let cols = 4, w = g.size.width / 3.2
                VStack(spacing: 8) {
                    ForEach(0..<4, id: \.self) { r in
                        HStack(spacing: 8) {
                            ForEach(0..<cols, id: \.self) { c in
                                let i = (r * cols + c)
                                Pic(posters.isEmpty ? nil : posters[i % posters.count]).frame(width: w, height: w * 1.5).clipShape(RoundedRectangle(cornerRadius: 3))
                            }
                        }.offset(x: (r % 2 == 0 ? -1 : 1) * (wall ? 30 : 0))
                    }
                }
                .rotationEffect(.degrees(-10)).scaleEffect(1.25)
                .frame(width: g.size.width, height: g.size.height)
                .opacity(wall ? 0.28 : 0)
            }.ignoresSafeArea()
            LinearGradient(colors: [C.bg.opacity(0.2), C.bg.opacity(0.85), C.bg], startPoint: .top, endPoint: .bottom).ignoresSafeArea()

            VStack(spacing: 22) {
                ZStack {
                    RoundedRectangle(cornerRadius: 18).fill(C.sub).frame(width: 128, height: 128).scaleEffect(tile ? 1 : 0.6).opacity(tile ? 1 : 0)
                    ZStack {
                        EyeShape().trim(from: 0, to: eye).stroke(tile ? C.ink : C.tx, style: StrokeStyle(lineWidth: 7, lineCap: .round, lineJoin: .round))
                            .scaleEffect(x: 1, y: blink)
                        CheckShape().trim(from: 0, to: check).stroke(tile ? C.ink : C.sub, style: StrokeStyle(lineWidth: 7, lineCap: .round, lineJoin: .round))
                    }.frame(width: 88, height: 88)
                }
                .environment(\.layoutDirection, .leftToRight)
                VStack(spacing: 6) {
                    Text("شفته").font(F(46, .k)).foregroundColor(C.tx)
                    Text("كلّ اللي شفته، بمكان واحد").font(F(15)).foregroundColor(C.mut)
                }.opacity(word ? 1 : 0).offset(y: word ? 0 : 12)
            }
        }
        .contentShape(Rectangle())
        .onTapGesture { finish() }
        .task { await run() }
    }

    private func run() async {
        if let j = try? await Api.get("/api/trending") {
            posters = Card.list(A(j, "results")).compactMap { Api.img($0.poster, "w185") }
        }
        withAnimation(.easeOut(duration: 1.2)) { wall = true }
        withAnimation(.easeInOut(duration: 0.8)) { eye = 1 }
        try? await Task.sleep(nanoseconds: 900_000_000)
        withAnimation(.easeIn(duration: 0.09)) { blink = 0.08 }
        try? await Task.sleep(nanoseconds: 110_000_000)
        withAnimation(.easeOut(duration: 0.12)) { blink = 1 }
        try? await Task.sleep(nanoseconds: 150_000_000)
        withAnimation(.spring(response: 0.45, dampingFraction: 0.75)) { tile = true }
        withAnimation(.easeOut(duration: 0.35).delay(0.1)) { check = 1 }
        try? await Task.sleep(nanoseconds: 350_000_000)
        withAnimation(.easeOut(duration: 0.4)) { word = true }
        try? await Task.sleep(nanoseconds: 1_100_000_000)
        finish()
    }
    private func finish() { if finished { return }; finished = true; done() }
}

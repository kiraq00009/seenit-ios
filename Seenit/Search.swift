import SwiftUI

/// تبويب «سجّل»: بحث فوريّ + زرّ «شفته» سريع، والرائج إذا البحث فارغ.
struct SearchView: View {
    @EnvironmentObject var r: Router
    @State private var q = ""
    @State private var res: [Card] = []
    @State private var trend: [Card] = []
    @State private var busy = false
    @State private var logged: [String: String] = [:]
    @FocusState private var focus: Bool

    var body: some View {
        VStack(spacing: 0) {
            VStack(alignment: .leading, spacing: 12) {
                Text("سجّل شي شفته").font(F(28, .k)).foregroundColor(C.tx)
                HStack(spacing: 10) {
                    Image(systemName: "magnifyingglass").foregroundColor(C.mut)
                    TextField("", text: $q, prompt: Text("اسم فيلم، مسلسل أو أنمي…").foregroundColor(C.mut))
                        .font(F(15)).foregroundColor(C.tx).focused($focus).submitLabel(.search)
                        .autocorrectionDisabled()
                    if !q.isEmpty { Button { q = "" } label: { Image(systemName: "xmark.circle.fill").foregroundColor(C.mut) } }
                }.padding(.horizontal, 14).frame(height: 50).background(C.surf)
                    .overlay(RoundedRectangle(cornerRadius: 3).stroke(focus ? C.sub : C.line, lineWidth: 1)).clipShape(RoundedRectangle(cornerRadius: 3))
            }.padding(.horizontal, 18).padding(.top, 14).padding(.bottom, 10)

            ScrollView {
                if q.trimmingCharacters(in: .whitespaces).count < 2 {
                    VStack(alignment: .leading, spacing: 0) {
                        Text("الرائج هسّه").font(F(18, .b)).foregroundColor(C.tx).padding(.horizontal, 18).padding(.vertical, 10)
                        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: 3), spacing: 16) {
                            ForEach(trend) { c in
                                Button { r.title(c.k) } label: {
                                    GeometryReader { g in PosterCard(c: c, w: g.size.width) }.aspectRatio(0.5, contentMode: .fit)
                                }.buttonStyle(Press())
                            }
                        }.padding(.horizontal, 18)
                    }
                } else if busy && res.isEmpty { Loading() }
                else if res.isEmpty { Text("ما لكينا شي بهالاسم").font(F(14)).foregroundColor(C.mut).padding(40) }
                else {
                    LazyVStack(spacing: 0) {
                        ForEach(res) { c in item(c); C.line.frame(height: 0.5).padding(.horizontal, 18) }
                    }
                }
            }
            .scrollDismissesKeyboard(.immediately)
            .padding(.bottom, 60)
        }
        .background(C.bg.ignoresSafeArea())
        .task { if let j = try? await Api.get("/api/trending") { trend = Card.list(A(j, "results")) } }
        .task(id: q) {
            let t = q.trimmingCharacters(in: .whitespaces)
            guard t.count >= 2 else { res = []; return }
            try? await Task.sleep(nanoseconds: 350_000_000)
            if Task.isCancelled { return }
            busy = true
            if let j = try? await Api.get("/api/search?q=" + Api.enc(t)) { if !Task.isCancelled { res = Card.list(A(j, "results")) } }
            busy = false
        }
    }

    @ViewBuilder private func item(_ c: Card) -> some View {
        let st = logged[c.k] ?? c.myStatus
        HStack(spacing: 12) {
            Button { r.title(c.k) } label: {
                HStack(spacing: 12) {
                    Pic(Api.img(c.poster, "w185")).frame(width: 52, height: 78).clipShape(RoundedRectangle(cornerRadius: 3))
                    VStack(alignment: .leading, spacing: 3) {
                        Text(c.name).font(F(15, .b)).foregroundColor(C.tx).lineLimit(2).multilineTextAlignment(.leading)
                        Text([c.year > 0 ? "\(c.year)" : "", kindAr(c.kind)].filter { !$0.isEmpty }.joined(separator: " · ")).font(F(12)).foregroundColor(C.mut)
                    }
                    Spacer(minLength: 0)
                }.contentShape(Rectangle())
            }.buttonStyle(.plain)
            Button {
                guard st != "seen" else { return }
                logged[c.k] = "seen"
                UIImpactFeedbackGenerator(style: .light).impactOccurred()
                Task { do { _ = try await Api.post("/api/log", ["k": c.k, "status": "seen"]) } catch { logged[c.k] = nil } }
            } label: {
                Text(st == "seen" ? "✓ شفته" : "شفته").font(F(13, .b)).foregroundColor(st == "seen" ? C.ink : C.tx)
                    .padding(.horizontal, 14).frame(height: 38).background(st == "seen" ? C.sub : C.surf2).clipShape(RoundedRectangle(cornerRadius: 3))
            }.buttonStyle(Press())
        }.padding(.horizontal, 18).padding(.vertical, 10)
    }
}

import SwiftUI

struct HomeView: View {
    @EnvironmentObject var r: Router
    @State private var h: [String: Any]?
    @State private var u: [String: Any]?
    @State private var err: String?

    var body: some View {
        Group {
            if let H = h { content(H) }
            else if let e = err { ErrorBox(msg: e) { Task { await load() } } }
            else { Loading().padding(.top, 160) }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .background(C.bg.ignoresSafeArea())
        .task(id: r.refresh) { await load() }
    }

    private func load() async {
        err = nil
        async let a = Api.get("/api/home")
        async let b = try? Api.get("/api/u/" + Api.enc(Api.me ?? ""))
        do { let x = try await a; let y = await b; h = x; u = y } catch { if h == nil { err = errAr(error) } }
    }

    @ViewBuilder private func content(_ H: [String: Any]) -> some View {
        let recent = Card.list(A(H, "recent")), watching = Card.list(A(H, "watching"))
        let counts = O(u, "counts"), st = O(u, "stats")
        let top = recent.first ?? watching.first ?? Card.list(A(H, "trending")).first(where: { $0.backdrop != nil })
        let yr = Calendar.current.component(.year, from: Date())
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 0) {
                // ── البطل: آخر واحد سجّلته + أرقامك ──
                ZStack(alignment: .bottomLeading) {
                    Pic(Api.img(top?.backdrop ?? top?.poster, "w780")).frame(height: 470).frame(maxWidth: .infinity)
                    LinearGradient(colors: [C.bg.opacity(0.55), .clear, C.bg.opacity(0.7), C.bg], startPoint: .top, endPoint: .bottom)
                    VStack(alignment: .leading, spacing: 0) {
                        HStack(spacing: 10) { LogoMark(size: 30); Text("شفته").font(F(22, .k)).foregroundColor(C.tx) }
                            .padding(.top, 60)
                        Spacer()
                        Text(recent.isEmpty ? "الرائج هسّه" : "آخر واحد سجّلته").font(F(12)).foregroundColor(C.tx2)
                        Text(top?.name ?? "أهلًا بيك").font(F(32, .k)).foregroundColor(C.tx).lineLimit(2).padding(.top, 2)
                            .onTapGesture { if let k = top?.k { r.title(k) } }
                        HStack(alignment: .lastTextBaseline, spacing: 6) {
                            Text(fmtN(I(counts, "seen"))).font(F(26, .k)).foregroundColor(C.tx)
                            Text("عمل").font(F(13)).foregroundColor(C.tx2)
                            Text("·").foregroundColor(C.mut)
                            Text(fmtN(I(st, "minutes") / 60)).font(F(26, .k)).foregroundColor(C.tx)
                            Text("ساعة").font(F(13)).foregroundColor(C.tx2)
                        }.padding(.top, 10)
                        HStack(spacing: 10) {
                            Btn("+ سجّل شي شفته", primary: true) { r.go(1) }
                            Btn("ملخّص \(String(yr))") { r.goWeb("#/u/\(Api.enc(Api.me ?? ""))/recap/\(yr)") }
                        }.padding(.top, 16)
                    }.padding(.horizontal, 18).padding(.bottom, 20)
                }.frame(height: 470).clipped()

                if let w = watching.first {
                    SecHead(t: "أكمل المشاهدة", more: "الكلّ") { r.goWeb("#/u/\(Api.enc(Api.me ?? ""))/watching") }
                    Button { r.title(w.k) } label: {
                        HStack(spacing: 14) {
                            Pic(Api.img(w.backdrop ?? w.poster, "w780")).frame(width: 170, height: 110)
                            VStack(alignment: .leading, spacing: 4) {
                                Text(w.name).font(F(17, .b)).foregroundColor(C.tx).lineLimit(2).multilineTextAlignment(.leading)
                                Text([w.year > 0 ? "\(w.year)" : "", kindAr(w.kind)].filter { !$0.isEmpty }.joined(separator: " · ")).font(F(12)).foregroundColor(C.mut)
                                Text("كمّل ‹").font(F(13, .b)).foregroundColor(C.sub2).padding(.top, 4)
                            }
                            Spacer(minLength: 0)
                        }.background(C.surf).clipShape(RoundedRectangle(cornerRadius: 3)).padding(.horizontal, 18)
                    }.buttonStyle(Press())
                }
                if !recent.isEmpty { SecHead(t: "آخر اللي شفته", more: "السجلّ") { r.goWeb("#/u/\(Api.enc(Api.me ?? ""))/diary") }; Row(list: recent) }
                ForEach([("forYou", "مقترحة لك"), ("trending", "الرائج هذا الأسبوع"), ("want", "قائمة المشاهدة"), ("popular", "الأكثر مشاهدة عندنا")], id: \.0) { item in
                    let key = item.0, t = item.1
                    let l = Card.list(A(H, key))
                    if !l.isEmpty {
                        SecHead(t: t, more: key == "want" ? "الكلّ" : nil) { r.goWeb("#/u/\(Api.enc(Api.me ?? ""))/want") }
                        Row(list: l)
                    }
                }
                let ms = A(H, "matches")
                if !ms.isEmpty {
                    SecHead(t: "ناس ذوقهم يشبهك", sub: "التوافق من الأعمال المشتركة وقرب تقييماتكم", more: "الكلّ") { r.goWeb("#/people") }
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 10) {
                            ForEach(0..<ms.count, id: \.self) { i in
                                let m = ms[i], p = O(m, "u")
                                Button { r.goWeb("#/u/" + Api.enc(S(p, "user"))) } label: {
                                    VStack(alignment: .leading, spacing: 8) {
                                        HStack { Avatar(u: p, size: 34); Text("\(I(m, "pct"))%").font(F(22, .k)).foregroundColor(C.sub) }
                                        Text(S(p, "name").isEmpty ? S(p, "user") : S(p, "name")).font(F(14, .b)).foregroundColor(C.tx).lineLimit(1)
                                        Text("\(I(m, "common")) عمل مشترك").font(F(11)).foregroundColor(C.mut)
                                    }.padding(14).frame(width: 150, alignment: .leading).background(C.surf).clipShape(RoundedRectangle(cornerRadius: 3))
                                }.buttonStyle(Press())
                            }
                        }.padding(.horizontal, 18)
                    }
                }
            }.padding(.bottom, 110)
        }
        .refreshable { await load() }
        .ignoresSafeArea(edges: .top)
    }
}

struct Row: View {
    @EnvironmentObject var r: Router
    let list: [Card]
    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            LazyHStack(alignment: .top, spacing: 12) {
                ForEach(list) { c in Button { r.title(c.k) } label: { PosterCard(c: c) }.buttonStyle(Press()) }
            }.padding(.horizontal, 18)
        }
    }
}

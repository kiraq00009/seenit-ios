import SwiftUI

/// «ملفّي»: الغلاف والأرقام والمفضّلة والإحصاء، ومشاركة الملفّ.
struct ProfileView: View {
    @EnvironmentObject var r: Router
    @State private var u: [String: Any]?
    @State private var g: [String: Any]?
    @State private var err: String?
    @State private var askOut = false
    @State private var grow = false

    var body: some View {
        Group {
            if let U = u { content(U) }
            else if let e = err { ErrorBox(msg: e) { Task { await load() } } }
            else { Loading().padding(.top, 160) }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .background(C.bg.ignoresSafeArea())
        .task(id: r.refresh) { await load() }
        .confirmationDialog("تطلع من حسابك؟", isPresented: $askOut, titleVisibility: .visible) {
            Button("اطلع", role: .destructive) {
                Task { _ = try? await Api.post("/api/auth/logout", [:]); Api.setSession(nil, nil); NotificationCenter.default.post(name: .seenitLoggedOut, object: nil) }
            }
            Button("لا", role: .cancel) {}
        }
    }

    private func load() async {
        do { u = try await Api.get("/api/u/" + Api.enc(Api.me ?? "")) } catch { if u == nil { err = errAr(error) } }
        if g == nil { g = O(try? await Api.get("/api/genres"), "genres") }
        grow = false; withAnimation(.easeOut(duration: 0.9).delay(0.2)) { grow = true }
    }

    @ViewBuilder private func content(_ U: [String: Any]) -> some View {
        let p = O(U, "u") ?? [:], cnt = O(U, "counts") ?? [:], st = O(U, "stats") ?? [:]
        let user = S(p, "user"), me = Api.enc(user)
        let favs = Card.list(A(U, "favs")), recent = Card.list(A(U, "recent"))
        let backs = (O(U, "cover")?["backs"] as? [String]) ?? []
        let cover = backs.first ?? favs.first?.backdrop ?? recent.first?.backdrop
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                ZStack(alignment: .topLeading) {
                    Pic(Api.img(cover, "w780")).frame(height: 230).frame(maxWidth: .infinity)
                    LinearGradient(colors: [.clear, C.bg], startPoint: .center, endPoint: .bottom)
                    HStack(spacing: 8) {
                        Spacer()
                        Chip("الإعدادات") { r.goWeb("#/settings") }
                        Chip("خروج") { askOut = true }
                    }.padding(.horizontal, 14).padding(.top, 54)
                }.frame(height: 230)
                VStack(alignment: .leading, spacing: 14) {
                    HStack(alignment: .bottom, spacing: 14) {
                        Avatar(u: p, size: 86).overlay(Circle().stroke(C.bg, lineWidth: 4))
                        VStack(alignment: .leading, spacing: 2) {
                            Text(S(p, "name").isEmpty ? user : S(p, "name")).font(F(26, .k)).foregroundColor(C.tx).lineLimit(1)
                            Text("@" + user).font(F(13)).foregroundColor(C.mut).environment(\.layoutDirection, .leftToRight)
                        }
                    }.offset(y: -30).padding(.bottom, -30)
                    HStack(spacing: 18) {
                        Num(n: I(cnt, "seen"), l: "شاهدها") { r.goWeb("#/u/\(me)/diary") }
                        Num(n: I(cnt, "film"), l: "أفلام") { r.goWeb("#/u/\(me)/diary?kind=film") }
                        Num(n: I(cnt, "series"), l: "مسلسلات") { r.goWeb("#/u/\(me)/diary?kind=series") }
                        Num(n: I(cnt, "anime"), l: "أنمي") { r.goWeb("#/u/\(me)/diary?kind=anime") }
                    }
                    HStack(spacing: 18) {
                        Num(n: I(U, "followers"), l: "متابع") { r.goWeb("#/u/\(me)/followers") }
                        Num(n: I(U, "following"), l: "يتابع") { r.goWeb("#/u/\(me)/following") }
                        Num(n: I(cnt, "reviews"), l: "مراجعة") { r.goWeb("#/u/\(me)/reviews") }
                    }
                    HStack(spacing: 10) {
                        Btn("السجلّ كامل", primary: true) { r.goWeb("#/u/\(me)/diary") }
                        Btn("شارك ملفّك") { r.goWeb("#/u/\(me)?share=1") }
                        Btn("عدّل") { r.goWeb("#/u/\(me)") }
                    }.padding(.top, 4)
                }.padding(.horizontal, 18)

                if !favs.isEmpty { SecHead(t: "المفضّلة"); Row(list: favs) }

                SecHead(t: "أرقامك", more: "كلّ الإحصاء") { r.goWeb("#/u/\(me)/stats") }
                HStack(spacing: 10) {
                    Tile(v: fmtN(I(st, "minutes") / 60), l: "ساعة مشاهدة")
                    Tile(v: D(st, "avg").map { stars($0) } ?? "–", l: "متوسّط تقييمك")
                }.padding(.horizontal, 18)

                let gs = A(st, "genres").prefix(6)
                if let top = gs.first.map({ I($0, "n") }), top > 0 {
                    Text("أكثر الأنواع").font(F(15, .b)).foregroundColor(C.tx).padding(.horizontal, 18).padding(.top, 22).padding(.bottom, 10)
                    VStack(spacing: 10) {
                        ForEach(Array(gs.enumerated()), id: \.offset) { e in
                            let o = e.element
                            let nm = S(O(g, "\(I(o, "id"))"), "ar"), n = I(o, "n")
                            HStack(spacing: 10) {
                                Text(nm).font(F(13)).foregroundColor(C.tx2).frame(width: 90, alignment: .leading).lineLimit(1)
                                GeometryReader { geo in
                                    ZStack(alignment: .leading) {
                                        C.surf2
                                        C.sub.frame(width: geo.size.width * (grow ? CGFloat(n) / CGFloat(top) : 0))
                                    }
                                }.frame(height: 10).clipShape(RoundedRectangle(cornerRadius: 2))
                                Text("\(n)").font(F(12, .b)).foregroundColor(C.tx).frame(width: 34, alignment: .trailing)
                            }
                        }
                    }.padding(.horizontal, 18)
                }
                if !recent.isEmpty { SecHead(t: "آخر ما شفته", more: "السجلّ") { r.goWeb("#/u/\(me)/diary") }; Row(list: recent) }
            }.padding(.bottom, 110)
        }
        .refreshable { await load() }
        .ignoresSafeArea(edges: .top)
    }
}

struct Chip: View {
    let t: String; let action: () -> Void
    init(_ t: String, action: @escaping () -> Void) { self.t = t; self.action = action }
    var body: some View {
        Button(action: action) { Text(t).font(F(12, .b)).foregroundColor(C.tx).padding(.horizontal, 12).padding(.vertical, 8).background(Color.black.opacity(0.6)).clipShape(RoundedRectangle(cornerRadius: 3)) }.buttonStyle(Press())
    }
}
struct Num: View {
    let n: Int; let l: String; let action: () -> Void
    var body: some View {
        Button(action: action) {
            HStack(alignment: .lastTextBaseline, spacing: 4) { Text(fmtN(n)).font(F(18, .k)).foregroundColor(C.tx); Text(l).font(F(12)).foregroundColor(C.mut) }
        }.buttonStyle(.plain)
    }
}
struct Tile: View {
    let v: String; let l: String
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(l).font(F(12)).foregroundColor(C.mut)
            Text(v).font(F(30, .k)).foregroundColor(C.tx).lineLimit(1).minimumScaleFactor(0.6)
        }.padding(16).frame(maxWidth: .infinity, alignment: .leading).background(C.surf).clipShape(RoundedRectangle(cornerRadius: 3))
    }
}

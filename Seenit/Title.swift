import SwiftUI

/// صفحة العمل: الحالة، التقييم بنصّ نجمة، الإعجاب، الرأي، القصّة، الممثّلين، والمشابه.
struct TitleView: View {
    @EnvironmentObject var r: Router
    let k: String
    @State private var d: [String: Any]?
    @State private var err: String?
    @State private var status: String?
    @State private var rating: Double?
    @State private var liked = false
    @State private var note = ""
    @State private var toast: String?
    @State private var busy = false

    var body: some View {
        ZStack(alignment: .top) {
            C.bg.ignoresSafeArea()
            if let d = d { content(d) }
            else if let e = err { ErrorBox(msg: e) { Task { await load() } }.padding(.top, 120) }
            else { Loading().padding(.top, 200) }
            HStack {
                Button { r.pop() } label: {
                    Image(systemName: "chevron.right").font(.system(size: 17, weight: .semibold)).foregroundColor(.white)
                        .frame(width: 42, height: 42).background(Color.black.opacity(0.5)).clipShape(Circle())
                }
                Spacer()
            }.padding(.horizontal, 14).padding(.top, 6)
            if let t = toast {
                VStack { Spacer(); Text(t).font(F(14, .b)).foregroundColor(C.ink).padding(.horizontal, 18).padding(.vertical, 12).background(C.sub).clipShape(RoundedRectangle(cornerRadius: 4)).padding(.bottom, 40) }
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .gesture(DragGesture().onEnded { v in if v.translation.width < -90 && abs(v.translation.height) < 60 { r.pop() } })
        .task { await load() }
    }

    private func load() async {
        err = nil
        do {
            let j = try await Api.get("/api/title/" + k); d = j
            let m = O(j, "me"); let s = S(m, "status")
            status = s.isEmpty ? nil : s; rating = D(m, "rating"); liked = I(m, "liked") == 1; note = S(m, "note")
        } catch { err = errAr(error) }
    }

    private func save(_ body: [String: Any], _ ok: String) {
        var b = body; b["k"] = k
        busy = true
        Task {
            do { _ = try await Api.post("/api/log", b); show(ok) } catch { show(errAr(error)) }
            busy = false
        }
    }
    private func show(_ t: String) {
        withAnimation(.easeOut(duration: 0.2)) { toast = t }
        Task { try? await Task.sleep(nanoseconds: 2_200_000_000); withAnimation(.easeOut(duration: 0.2)) { if toast == t { toast = nil } } }
    }
    private func setStatus(_ s: String) {
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
        if status == s {
            Task { _ = try? await Api.post("/api/log/delete", ["k": k]); status = nil; rating = nil; liked = false; show("انشال من أرشيفك") }
            return
        }
        status = s
        save(["status": s], s == "seen" ? "انحفظ بأرشيفك ✓" : s == "watching" ? "صار ضمن «أتابعه»" : "انضاف لقائمة المشاهدة")
    }

    @ViewBuilder private func content(_ d: [String: Any]) -> some View {
        let t = O(d, "t") ?? [:], ex = O(t, "extra") ?? [:], com = O(d, "community")
        let name = S(t, "title_ar").isEmpty ? S(t, "title") : S(t, "title_ar")
        let ov = S(t, "overview_ar").isEmpty ? S(t, "overview") : S(t, "overview_ar")
        let tag = S(ex, "tagline_ar").isEmpty ? S(ex, "tagline") : S(ex, "tagline_ar")
        let meta = [I(t, "year") > 0 ? "\(I(t, "year"))" : "", kindAr(S(t, "kind")), I(t, "seasons") > 0 ? "\(I(t, "seasons")) مواسم" : (I(t, "runtime") > 0 ? "\(I(t, "runtime")) دقيقة" : ""), (D(t, "vote") ?? 0) > 0 ? String(format: "TMDB %.1f", D(t, "vote") ?? 0) : ""].filter { !$0.isEmpty }.joined(separator: " · ")
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                ZStack(alignment: .bottomLeading) {
                    Pic(Api.img(S(t, "backdrop").isEmpty ? S(t, "poster") : S(t, "backdrop"), "w780")).frame(height: 300).frame(maxWidth: .infinity)
                    LinearGradient(colors: [.clear, C.bg.opacity(0.6), C.bg], startPoint: .center, endPoint: .bottom)
                    HStack(alignment: .bottom, spacing: 14) {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(name).font(F(26, .k)).foregroundColor(C.tx).lineLimit(3)
                            Text(meta).font(F(12)).foregroundColor(C.tx2)
                        }
                        Spacer(minLength: 0)
                        Pic(Api.img(S(t, "poster"))).frame(width: 96, height: 144).clipShape(RoundedRectangle(cornerRadius: 3)).shadow(color: .black.opacity(0.5), radius: 12, y: 8)
                    }.padding(.horizontal, 18).padding(.bottom, 4).offset(y: 40)
                }.frame(height: 300).padding(.bottom, 56)

                VStack(alignment: .leading, spacing: 14) {
                    HStack(spacing: 8) {
                        StatusBtn(t: "✓ شفته", on: status == "seen") { setStatus("seen") }
                        StatusBtn(t: "◐ أتابعه", on: status == "watching") { setStatus("watching") }
                        StatusBtn(t: "+ أريد أشوفه", on: status == "want") { setStatus("want") }
                    }
                    VStack(alignment: .leading, spacing: 10) {
                        Text("قيّمه").font(F(12)).foregroundColor(C.mut)
                        HStack {
                            Stars(value: rating) { v in
                                rating = v; if status == nil { status = "seen" }
                                save(["rating": v.map { $0 as Any } ?? NSNull(), "status": status ?? "seen"], v == nil ? "انشال التقييم" : "تقييمك: \(stars(v ?? 0)) ★")
                            }
                            Spacer()
                            Button {
                                liked.toggle(); if status == nil { status = "seen" }
                                UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                                save(["liked": liked, "status": status ?? "seen"], liked ? "عجبك ♥" : "انشال الإعجاب")
                            } label: { Image(systemName: liked ? "heart.fill" : "heart").font(.system(size: 24)).foregroundColor(liked ? C.heart : C.tx2) }
                        }
                    }.padding(16).background(C.surf).clipShape(RoundedRectangle(cornerRadius: 3))
                    VStack(alignment: .leading, spacing: 8) {
                        Text("رأيك (اختياري)").font(F(12)).foregroundColor(C.mut)
                        ZStack(alignment: .topLeading) {
                            if note.isEmpty { Text("شنو حسّيت؟ بلا حرق…").font(F(14)).foregroundColor(C.mut).padding(.top, 8).padding(.leading, 5) }
                            TextEditor(text: $note).font(F(14)).foregroundColor(C.tx).scrollContentBackground(.hidden).frame(minHeight: 90)
                        }
                        Btn("احفظ رأيك", enabled: !busy) { if status == nil { status = "seen" }; save(["note": note, "status": status ?? "seen"], "انحفظ رأيك") }
                    }.padding(16).background(C.surf).clipShape(RoundedRectangle(cornerRadius: 3))

                    if !tag.isEmpty { Text("«\(tag)»").font(F(16, .b)).foregroundColor(C.sub2).padding(.top, 8) }
                    if !ov.isEmpty { Text(ov).font(F(15)).foregroundColor(C.tx2).lineSpacing(6) }
                    if I(com, "seen") > 0 {
                        HStack(alignment: .lastTextBaseline, spacing: 6) {
                            Text("\(I(com, "seen"))").font(F(26, .k)).foregroundColor(C.tx)
                            Text("عضو شافه").font(F(13)).foregroundColor(C.mut)
                            if let a = D(com, "avg") { Text(stars(a)).font(F(26, .k)).foregroundColor(C.sub).padding(.leading, 14); Text("متوسّط الأعضاء").font(F(13)).foregroundColor(C.mut) }
                        }.padding(.top, 6)
                    }
                    HStack(spacing: 10) {
                        let play = S(d, "play")
                        if !play.isEmpty { Btn("▶ شغّل بدورلي", primary: true) { openExternal(play) } }
                        Btn("الصفحة الكاملة") { r.goWeb("#/t/" + k) }
                    }.padding(.top, 8)
                }.padding(.horizontal, 18)

                let cast = A(ex, "cast")
                if !cast.isEmpty {
                    SecHead(t: "الممثّلين")
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(alignment: .top, spacing: 12) {
                            ForEach(0..<min(cast.count, 16), id: \.self) { i in
                                let p = cast[i]
                                VStack(spacing: 6) {
                                    Pic(Api.img(S(p, "p"), "w185")).frame(width: 74, height: 74).clipShape(Circle())
                                    Text(S(p, "n")).font(F(12, .b)).foregroundColor(C.tx).lineLimit(2).multilineTextAlignment(.center)
                                    Text(S(p, "c")).font(F(11)).foregroundColor(C.mut).lineLimit(1)
                                }.frame(width: 86)
                            }
                        }.padding(.horizontal, 18)
                    }
                }
                let recs = Card.list(A(ex, "recs"))
                if !recs.isEmpty { SecHead(t: "إذا عجبك هذا"); Row(list: recs) }
            }.padding(.bottom, 60)
        }.ignoresSafeArea(edges: .top)
    }
}

struct StatusBtn: View {
    let t: String; let on: Bool; let action: () -> Void
    var body: some View {
        Button(action: action) {
            Text(t).font(F(13, .b)).foregroundColor(on ? C.ink : C.tx).lineLimit(1).minimumScaleFactor(0.8)
                .frame(maxWidth: .infinity).frame(height: 46)
                .background(on ? C.sub : C.surf2).overlay(RoundedRectangle(cornerRadius: 3).stroke(on ? Color.clear : C.line, lineWidth: 1))
                .clipShape(RoundedRectangle(cornerRadius: 3))
        }.buttonStyle(Press())
    }
}

/// خمس نجوم بأنصاف (القيمة من 1 لـ10)؛ نفس القيمة مرّة ثانية تشيل التقييم.
struct Stars: View {
    let value: Double?; let set: (Double?) -> Void
    var body: some View {
        HStack(spacing: 6) {
            ForEach(0..<5, id: \.self) { i in
                let v = value ?? 0, full = Double(i * 2 + 2), half = Double(i * 2 + 1)
                let frac: CGFloat = v >= full ? 1 : (v >= half ? 0.5 : 0)
                ZStack(alignment: .leading) {
                    Image(systemName: "star").font(.system(size: 30)).foregroundColor(C.mut)
                    Image(systemName: "star.fill").font(.system(size: 30)).foregroundColor(C.sub)
                        .mask(GeometryReader { g in Rectangle().frame(width: g.size.width * frac).frame(maxWidth: .infinity, alignment: .leading) })
                }
                .overlay {
                    HStack(spacing: 0) {
                        Color.clear.contentShape(Rectangle()).onTapGesture { tap(half) }
                        Color.clear.contentShape(Rectangle()).onTapGesture { tap(full) }
                    }
                }
            }
        }
    }
    private func tap(_ v: Double) { UISelectionFeedbackGenerator().selectionChanged(); set(value == v ? nil : v) }
}

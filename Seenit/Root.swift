import SwiftUI

@main
struct SeenitApp: App {
    var body: some Scene {
        WindowGroup {
            RootView().environment(\.layoutDirection, .rightToLeft).preferredColorScheme(.dark)
        }
    }
}

/// التنقّل بين التبويبات وصفحات الأعمال والموقع.
final class Router: ObservableObject {
    @Published var tab = 0
    @Published var stack: [String] = []
    @Published var refresh = 0
    let web = WebHost()
    func title(_ k: String) { withAnimation(.easeOut(duration: 0.28)) { stack.append(k) } }
    func pop() { withAnimation(.easeOut(duration: 0.22)) { _ = stack.popLast() }; refresh += 1 }
    func goWeb(_ path: String) { stack.removeAll(); tab = 3; web.open(path) }
    func go(_ i: Int) { stack.removeAll(); if i == 0 || i == 2 { refresh += 1 }; if i == 3 && tab != 3 { web.open("#/people") }; tab = i }
}

struct RootView: View {
    @State private var phase = 0 // 0 ترحيب · 1 تطبيق
    @State private var authed = Api.token != nil
    @StateObject private var r = Router()

    var body: some View {
        ZStack {
            C.bg.ignoresSafeArea()
            if phase == 1 {
                if authed { MainView().environmentObject(r).transition(.opacity) }
                else { AuthView { authed = true; r.refresh += 1; r.tab = 0 }.transition(.opacity) }
            }
            if phase == 0 { SplashView { withAnimation(.easeOut(duration: 0.3)) { phase = 1 } }.transition(.opacity) }
        }
        .onReceive(NotificationCenter.default.publisher(for: .seenitLoggedOut)) { _ in authed = false; r.stack.removeAll(); r.tab = 0 }
        .onOpenURL { u in
            // روابط seenit.dawwirli.watch/#/t/m123
            let f = u.fragment ?? ""
            if f.hasPrefix("/t/") { r.title(String(f.dropFirst(3))) } else if !f.isEmpty { r.goWeb("#" + f) }
        }
    }
}

struct MainView: View {
    @EnvironmentObject var r: Router
    var body: some View {
        ZStack(alignment: .bottom) {
            ZStack {
                Layer(on: r.tab == 0) { HomeView() }
                Layer(on: r.tab == 1) { SearchView() }
                Layer(on: r.tab == 2) { ProfileView() }
                Layer(on: r.tab == 3) { WebTab(host: r.web).ignoresSafeArea(edges: .bottom).padding(.bottom, 60) }
            }
            ForEach(Array(r.stack.enumerated()), id: \.offset) { e in
                TitleView(k: e.element).zIndex(Double(10 + e.offset)).transition(.move(edge: .leading).combined(with: .opacity))
            }
            if r.stack.isEmpty { TabBar(tab: r.tab) { r.go($0) }.zIndex(5) }
        }
        .background(C.bg.ignoresSafeArea())
    }
}

/// التبويب يبقى حيّ بعد أوّل فتح (ما ينعاد تحميله).
struct Layer<Content: View>: View {
    let on: Bool; @ViewBuilder let content: () -> Content
    @State private var opened = false
    var body: some View {
        Group { if opened || on { content() } }
            .opacity(on ? 1 : 0).allowsHitTesting(on)
            .onChange(of: on) { v in if v { opened = true } }
            .onAppear { if on { opened = true } }
    }
}

struct TabBar: View {
    let tab: Int; let onTab: (Int) -> Void
    let items: [(String, String)] = [("الرئيسيّة", "house"), ("سجّل", "plus.circle"), ("ملفّي", "person"), ("المزيد", "line.3.horizontal")]
    var body: some View {
        HStack(spacing: 0) {
            ForEach(0..<4, id: \.self) { i in
                let on = tab == i
                Button { onTab(i) } label: {
                    VStack(spacing: 4) {
                        Image(systemName: items[i].1).font(.system(size: 19, weight: on ? .semibold : .regular))
                        Text(items[i].0).font(F(11, on ? .b : .m))
                    }.foregroundColor(on ? C.sub : C.mut).frame(maxWidth: .infinity).frame(height: 56).contentShape(Rectangle())
                }.buttonStyle(.plain)
            }
        }
        .padding(.bottom, 4)
        .background(Color(hex: 0x0B0B0B, alpha: 0.96).ignoresSafeArea(edges: .bottom))
        .overlay(alignment: .top) { C.line.frame(height: 0.5) }
    }
}

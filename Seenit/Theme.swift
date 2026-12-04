import SwiftUI
import UIKit

/* ═══ هويّة «نُصُب»: أسود + برونزيّ + عاجيّ، خطّ Alexandria ═══ */
enum C {
    static let bar = Color(hex: 0x0B0B0B), bg = Color(hex: 0x111111), surf = Color(hex: 0x1A1A1A), surf2 = Color(hex: 0x232323)
    static let line = Color(hex: 0x2A2A2A), tx = Color(hex: 0xF2F2F2), tx2 = Color(hex: 0xCBCBCB), mut = Color(hex: 0x9B9B9B)
    static let sub = Color(hex: 0xB89A82), sub2 = Color(hex: 0xCDB19B), ink = Color(hex: 0x111111), heart = Color(hex: 0xE0636F)
}
extension Color {
    init(hex: UInt32, alpha: Double = 1) {
        self.init(.sRGB, red: Double((hex >> 16) & 0xFF) / 255, green: Double((hex >> 8) & 0xFF) / 255, blue: Double(hex & 0xFF) / 255, opacity: alpha)
    }
}
enum W { case m, b, k }
func F(_ size: CGFloat, _ w: W = .m) -> Font {
    switch w {
    case .m: return .custom("Alexandria-Medium", size: size)
    case .b: return .custom("Alexandria-ExtraBold", size: size)
    case .k: return .custom("Alexandria-Black", size: size)
    }
}

/* ═══ تحميل الصور: كاش بالذاكرة ═══ */
final class ImgCache {
    static let shared = ImgCache()
    let cache = NSCache<NSURL, UIImage>()
    init() { cache.totalCostLimit = 80 * 1024 * 1024 }
    func load(_ url: URL) async -> UIImage? {
        if let i = cache.object(forKey: url as NSURL) { return i }
        var r = URLRequest(url: url); r.setValue(Api.ua, forHTTPHeaderField: "User-Agent"); r.timeoutInterval = 15
        let res = try? await URLSession.shared.data(for: r)
        guard let d = res?.0, let i = UIImage(data: d) else { return nil }
        cache.setObject(i, forKey: url as NSURL, cost: d.count)
        return i
    }
}

struct Pic: View {
    let url: URL?
    @State private var img: UIImage?
    init(_ url: URL?) { self.url = url; _img = State(initialValue: url.flatMap { ImgCache.shared.cache.object(forKey: $0 as NSURL) }) }
    var body: some View {
        C.surf2.overlay {
            if let img = img { Image(uiImage: img).resizable().scaledToFill().transition(.opacity) }
        }
        .clipped()
        .task(id: url) {
            guard img == nil, let u = url else { return }
            if let i = await ImgCache.shared.load(u) { withAnimation(.easeOut(duration: 0.25)) { img = i } }
        }
    }
}

/* ═══ الشعار: عين بؤبؤها ✓ ═══ */
struct EyeShape: Shape {
    func path(in r: CGRect) -> Path {
        let s = r.width / 24
        func p(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: r.minX + x * s, y: r.minY + y * s) }
        var path = Path()
        path.move(to: p(1.8, 12))
        path.addCurve(to: p(12, 4.9), control1: p(5.4, 6.6), control2: p(8.8, 4.9))
        path.addCurve(to: p(22.2, 12), control1: p(15.2, 4.9), control2: p(18.6, 6.6))
        path.addCurve(to: p(12, 19.1), control1: p(18.6, 17.4), control2: p(15.2, 19.1))
        path.addCurve(to: p(1.8, 12), control1: p(8.8, 19.1), control2: p(5.4, 17.4))
        path.closeSubpath()
        return path
    }
}
struct CheckShape: Shape {
    func path(in r: CGRect) -> Path {
        let s = r.width / 24
        var path = Path()
        path.move(to: CGPoint(x: r.minX + 8 * s, y: r.minY + 12.3 * s))
        path.addLine(to: CGPoint(x: r.minX + 10.9 * s, y: r.minY + 15.2 * s))
        path.addLine(to: CGPoint(x: r.minX + 16.2 * s, y: r.minY + 9.6 * s))
        return path
    }
}
struct LogoMark: View {
    var size: CGFloat = 30
    var body: some View {
        let inner = size * 0.68, lw = inner / 24 * 2.2
        RoundedRectangle(cornerRadius: size * 0.14).fill(C.sub).frame(width: size, height: size)
            .overlay {
                ZStack {
                    EyeShape().stroke(C.ink, style: StrokeStyle(lineWidth: lw, lineCap: .round, lineJoin: .round))
                    CheckShape().stroke(C.ink, style: StrokeStyle(lineWidth: lw, lineCap: .round, lineJoin: .round))
                }.frame(width: inner, height: inner)
            }
            .environment(\.layoutDirection, .leftToRight)
    }
}

/* ═══ قطع مشتركة ═══ */
struct PosterCard: View {
    let c: Card; var w: CGFloat = 118
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Pic(Api.img(c.poster)).frame(width: w, height: w * 1.5).clipShape(RoundedRectangle(cornerRadius: 3))
                .overlay(alignment: .topLeading) {
                    if let b = badge { Text(b).font(F(11, .b)).foregroundColor(C.ink).padding(.horizontal, 6).padding(.vertical, 2).background(C.sub).clipShape(RoundedRectangle(cornerRadius: 2)).padding(6) }
                }
            Text(c.name).font(F(13, .b)).foregroundColor(C.tx).lineLimit(1).padding(.top, 7)
            Text([c.year > 0 ? "\(c.year)" : nil, kindAr(c.kind).isEmpty ? nil : kindAr(c.kind)].compactMap { $0 }.joined(separator: " · "))
                .font(F(11)).foregroundColor(C.mut).lineLimit(1)
        }.frame(width: w, alignment: .leading)
    }
    var badge: String? {
        switch c.myStatus {
        case "seen": return c.myRating.map { "✓ " + stars($0) } ?? "✓"
        case "watching": return "◐"
        case "want": return "＋"
        default: return nil
        }
    }
}

struct SecHead: View {
    let t: String; var sub: String? = nil; var more: String? = nil; var onMore: (() -> Void)? = nil
    var body: some View {
        HStack(alignment: .bottom) {
            VStack(alignment: .leading, spacing: 3) {
                Text(t).font(F(23, .b)).foregroundColor(C.tx)
                if let sub = sub { Text(sub).font(F(12)).foregroundColor(C.mut) }
            }
            Spacer()
            if let more = more, let onMore = onMore { Button(action: onMore) { Text("\(more) ‹").font(F(12)).foregroundColor(C.sub2).padding(6) } }
        }.padding(.horizontal, 18).padding(.top, 34).padding(.bottom, 14)
    }
}

struct Btn: View {
    let t: String; var primary = false; var enabled = true; let action: () -> Void
    init(_ t: String, primary: Bool = false, enabled: Bool = true, action: @escaping () -> Void) { self.t = t; self.primary = primary; self.enabled = enabled; self.action = action }
    var body: some View {
        Button(action: action) {
            Text(t).font(F(14, .b)).foregroundColor(primary ? C.ink : C.tx)
                .padding(.horizontal, 18).padding(.vertical, 13).frame(minHeight: 46)
                .background(primary ? C.tx : C.surf2)
                .overlay(RoundedRectangle(cornerRadius: 3).stroke(primary ? Color.clear : C.line, lineWidth: 1))
                .clipShape(RoundedRectangle(cornerRadius: 3))
                .opacity(enabled ? 1 : 0.4)
        }.buttonStyle(Press()).disabled(!enabled)
    }
}
struct Press: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.scaleEffect(configuration.isPressed ? 0.97 : 1).animation(.easeOut(duration: 0.12), value: configuration.isPressed)
    }
}

struct Loading: View {
    @State private var on = false
    var body: some View {
        LogoMark(size: 34).opacity(on ? 1 : 0.4).frame(maxWidth: .infinity).padding(60)
            .onAppear { withAnimation(.easeInOut(duration: 0.9).repeatForever(autoreverses: true)) { on = true } }
    }
}
struct ErrorBox: View {
    let msg: String; let retry: () -> Void
    var body: some View {
        VStack(spacing: 16) {
            Text(msg).font(F(15)).foregroundColor(C.tx2).multilineTextAlignment(.center)
            Btn("جرّب مرّة ثانية", action: retry)
        }.frame(maxWidth: .infinity).padding(40)
    }
}

struct Avatar: View {
    let u: [String: Any]?; var size: CGFloat = 40
    static let cols: [UInt32] = [0xC9A27E, 0x8FA9B8, 0xB98E9E, 0xC78F6D, 0x9DB28F, 0xA99BC2, 0xD8C3A5, 0x8FB5A8]
    var body: some View {
        let av = S(u, "avatar"), nm = S(u, "name").isEmpty ? S(u, "user") : S(u, "name")
        ZStack {
            Color(hex: Avatar.cols[abs(I(u, "color")) % Avatar.cols.count])
            if !av.isEmpty { Pic(Api.img(av)) } else { Text(String(nm.prefix(1)).uppercased()).font(F(size * 0.42, .b)).foregroundColor(C.ink) }
        }.frame(width: size, height: size).clipShape(Circle())
    }
}

/// يفتح رابط برّا التطبيق (المتصفّح أو تطبيق دورلي).
func openExternal(_ s: String) { if let u = URL(string: s) { UIApplication.shared.open(u) } }

import Foundation
import SwiftUI

extension Notification.Name { static let seenitLoggedOut = Notification.Name("seenitLoggedOut") }

enum ApiErr: Error { case http(Int, String), net }

/// نفس واجهة الموقع (/api/…) وبنفس التوكن (Bearer) — حساب واحد للموقع والتطبيق.
enum Api {
    static let base = "https://seenit.dawwirli.watch"
    static let ua = "SeenitApp-iOS/" + (Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0")
    private static let ud = UserDefaults.standard

    static var token: String? { ud.string(forKey: "tok") }
    static var me: String? { ud.string(forKey: "me") }
    static func setSession(_ t: String?, _ u: String?) {
        ud.set(t, forKey: "tok"); ud.set(u, forKey: "me")
    }

    static func call(_ method: String, _ path: String, _ body: [String: Any]? = nil) async throws -> [String: Any] {
        guard let url = URL(string: base + path) else { throw ApiErr.net }
        var r = URLRequest(url: url)
        r.httpMethod = method; r.timeoutInterval = 20
        r.setValue("application/json", forHTTPHeaderField: "Accept")
        r.setValue(ua, forHTTPHeaderField: "User-Agent")
        if let t = token { r.setValue("Bearer \(t)", forHTTPHeaderField: "Authorization") }
        if let b = body {
            r.httpBody = try? JSONSerialization.data(withJSONObject: b)
            r.setValue("application/json; charset=utf-8", forHTTPHeaderField: "Content-Type")
        }
        let res: (Data, URLResponse)
        do { res = try await URLSession.shared.data(for: r) } catch { throw ApiErr.net }
        let code = (res.1 as? HTTPURLResponse)?.statusCode ?? 0
        let j = (try? JSONSerialization.jsonObject(with: res.0)) as? [String: Any] ?? [:]
        if !(200..<300).contains(code) {
            if code == 401 && token != nil && path != "/api/auth/login" {
                setSession(nil, nil)
                await MainActor.run { NotificationCenter.default.post(name: .seenitLoggedOut, object: nil) }
            }
            throw ApiErr.http(code, (j["error"] as? String) ?? "http_\(code)")
        }
        return j
    }
    static func get(_ p: String) async throws -> [String: Any] { try await call("GET", p) }
    static func post(_ p: String, _ b: [String: Any]) async throws -> [String: Any] { try await call("POST", p, b) }

    static func img(_ p: String?, _ size: String = "w342") -> URL? {
        guard let p = p, !p.isEmpty else { return nil }
        if p.hasPrefix("http") { return URL(string: p) }
        if p.hasPrefix("/up/") { return URL(string: base + p) }
        return URL(string: "\(base)/img/\(size)\(p)")
    }
    static func enc(_ s: String) -> String { s.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed.subtracting(CharacterSet(charactersIn: "&+=?/#"))) ?? s }
}

/* ── قراءة JSON بأمان ── */
func S(_ o: [String: Any]?, _ k: String) -> String { (o?[k] as? String) ?? "" }
func I(_ o: [String: Any]?, _ k: String) -> Int { (o?[k] as? NSNumber)?.intValue ?? 0 }
func D(_ o: [String: Any]?, _ k: String) -> Double? { (o?[k] as? NSNumber)?.doubleValue }
func O(_ o: [String: Any]?, _ k: String) -> [String: Any]? { o?[k] as? [String: Any] }
func A(_ o: [String: Any]?, _ k: String) -> [[String: Any]] { (o?[k] as? [[String: Any]]) ?? [] }

/// بطاقة عمل كما يرجعها الخادم.
struct Card: Identifiable, Hashable {
    let k: String, title: String, titleAr: String
    let poster: String?, backdrop: String?
    let year: Int, kind: String
    let myStatus: String?, myRating: Double?
    var id: String { k }
    var name: String { titleAr.isEmpty ? title : titleAr }

    init?(_ o: [String: Any]) {
        k = S(o, "k"); if k.isEmpty { return nil }
        title = S(o, "title"); titleAr = S(o, "title_ar")
        let p = S(o, "poster"), b = S(o, "backdrop")
        poster = p.isEmpty ? nil : p; backdrop = b.isEmpty ? nil : b
        year = I(o, "year"); kind = S(o, "kind")
        let m = O(o, "me"); let s = S(m, "s")
        myStatus = s.isEmpty ? nil : s
        myRating = D(m, "r") ?? D(o, "myRating")
    }
    static func list(_ a: [[String: Any]]) -> [Card] { a.compactMap(Card.init) }
}

func kindAr(_ k: String) -> String { ["film": "فيلم", "series": "مسلسل", "anime": "أنمي"][k] ?? "" }
func stars(_ r: Double) -> String { let v = r / 2; return v.truncatingRemainder(dividingBy: 1) == 0 ? "\(Int(v))" : String(format: "%.1f", v) }
func fmtN(_ n: Int) -> String { let f = NumberFormatter(); f.numberStyle = .decimal; f.locale = Locale(identifier: "en_US"); return f.string(from: NSNumber(value: n)) ?? "\(n)" }

func errAr(_ e: Error) -> String {
    guard case let ApiErr.http(_, key) = e else { return "ما كدرنا نوصل، تأكّد من النت" }
    switch key {
    case "bad_login": return "اسم المستخدم أو كلمة المرور غلط"
    case "user_taken": return "هذا الاسم مأخوذ، جرّب غيره"
    case "email_taken": return "هذا الإيميل مسجّل بحساب ثاني"
    case "weak_pass": return "كلمة المرور ضعيفة (8 أحرف على الأقل)"
    case "bad_user": return "الاسم: حروف إنكليزيّة وأرقام و _ فقط (3 إلى 20)"
    case "bad_email": return "الإيميل مو صحيح"
    case "slow_down": return "محاولات كثيرة، استنّى شوي"
    case "need_login", "auth": return "لازم تسجّل دخول"
    default: return "صار خطأ، جرّب مرّة ثانية"
    }
}

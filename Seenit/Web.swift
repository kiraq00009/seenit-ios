import SwiftUI
import WebKit

/// صفحات الموقع داخل التطبيق (الرسائل، القوائم، الإعدادات، الناس…). WKWebView وحدة تبقى حيّة.
/// - التوكن ينزرع بـlocalStorage (sn_tok) قبل تحميل أيّ صفحة (WKUserScript بأوّل الوثيقة).
/// - ترحيب الموقع وشريطه السفليّ ينخفون (التطبيق إله ترحيبه وشريطه).
/// - الروابط الخارجيّة تفتح برّا التطبيق؛ المشاركة ورفع الصور يشتغلون من WebKit نفسه.
final class WebHost: NSObject, ObservableObject, WKNavigationDelegate, WKUIDelegate {
    let view: WKWebView
    @Published var loading = false
    @Published var failed = false
    private var bootedTok: String?? = .none
    private let host = URL(string: Api.base)?.host ?? ""

    override init() {
        let cfg = WKWebViewConfiguration()
        cfg.allowsInlineMediaPlayback = true
        cfg.applicationNameForUserAgent = Api.ua
        view = WKWebView(frame: .zero, configuration: cfg)
        super.init()
        view.isOpaque = false
        view.backgroundColor = UIColor(red: 0x11 / 255, green: 0x11 / 255, blue: 0x11 / 255, alpha: 1)
        view.scrollView.backgroundColor = view.backgroundColor
        view.allowsBackForwardNavigationGestures = true
        view.navigationDelegate = self
        view.uiDelegate = self
    }

    private func scripts() {
        let uc = view.configuration.userContentController
        uc.removeAllUserScripts()
        let f = DateFormatter(); f.locale = Locale(identifier: "en_US_POSIX"); f.dateFormat = "yyyy-MM-dd"
        let today = f.string(from: Date())
        let tokJs: String
        if let t = Api.token, let d = try? JSONSerialization.data(withJSONObject: [t]), let s = String(data: d, encoding: .utf8) {
            tokJs = "localStorage.setItem('sn_tok',\(s)[0]);"
        } else { tokJs = "localStorage.removeItem('sn_tok');" }
        let start = "if(location.host===\(quote(host))){try{\(tokJs)localStorage.setItem('sn_splash','\(today)');if(!localStorage.getItem('sn_lang'))localStorage.setItem('sn_lang','ar')}catch(e){}}"
        uc.addUserScript(WKUserScript(source: start, injectionTime: .atDocumentStart, forMainFrameOnly: true))
        let css = ".tb{display:none!important}.foot{padding-bottom:24px!important}#sp{display:none!important}html.sp-on,html.sp-on body{overflow:auto!important}"
        let end = "(function(){if(document.getElementById('sn-app'))return;var s=document.createElement('style');s.id='sn-app';s.textContent=\(quote(css));document.head.appendChild(s)})();"
        uc.addUserScript(WKUserScript(source: end, injectionTime: .atDocumentEnd, forMainFrameOnly: true))
    }
    private func quote(_ s: String) -> String {
        if let d = try? JSONSerialization.data(withJSONObject: [s]), let j = String(data: d, encoding: .utf8) { return String(j.dropFirst().dropLast()) }
        return "''"
    }

    /// يفتح مسار (#/...) — يعيد الإقلاع إذا تغيّر الحساب.
    func open(_ path: String) {
        let p = path.hasPrefix("#") ? path : "#" + path
        if bootedTok == .none || bootedTok! != Api.token {
            bootedTok = .some(Api.token)
            scripts()
            if let u = URL(string: Api.base + "/?app=1" + p) { view.load(URLRequest(url: u)) }
        } else {
            view.evaluateJavaScript("(function(h){if(location.hash===h&&typeof route==='function')route();else location.hash=h})(\(quote(p)))")
        }
    }
    func reload() { if bootedTok == .none || bootedTok! != Api.token { open("#/") } else { view.reload() } }

    // MARK: التنقّل
    func webView(_ w: WKWebView, decidePolicyFor a: WKNavigationAction, decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
        guard let u = a.request.url else { return decisionHandler(.cancel) }
        if u.host == host || u.scheme == "about" || u.scheme == "blob" || u.scheme == "data" { return decisionHandler(.allow) }
        if a.navigationType == .linkActivated || a.targetFrame == nil || a.targetFrame?.isMainFrame == true { UIApplication.shared.open(u) }
        decisionHandler(.cancel)
    }
    func webView(_ w: WKWebView, didStartProvisionalNavigation n: WKNavigation!) { loading = true; failed = false }
    func webView(_ w: WKWebView, didFinish n: WKNavigation!) { loading = false }
    func webView(_ w: WKWebView, didFailProvisionalNavigation n: WKNavigation!, withError e: Error) { loading = false; if (e as NSError).code != NSURLErrorCancelled { failed = true } }
    // روابط target=_blank
    func webView(_ w: WKWebView, createWebViewWith c: WKWebViewConfiguration, for a: WKNavigationAction, windowFeatures f: WKWindowFeatures) -> WKWebView? {
        if let u = a.request.url { if u.host == host { w.load(a.request) } else { UIApplication.shared.open(u) } }
        return nil
    }
    func webView(_ w: WKWebView, runJavaScriptAlertPanelWithMessage m: String, initiatedByFrame f: WKFrameInfo, completionHandler: @escaping () -> Void) {
        present(UIAlertController(title: nil, message: m, preferredStyle: .alert), ok: { completionHandler() }, cancel: nil)
    }
    func webView(_ w: WKWebView, runJavaScriptConfirmPanelWithMessage m: String, initiatedByFrame f: WKFrameInfo, completionHandler: @escaping (Bool) -> Void) {
        present(UIAlertController(title: nil, message: m, preferredStyle: .alert), ok: { completionHandler(true) }, cancel: { completionHandler(false) })
    }
    private func present(_ a: UIAlertController, ok: @escaping () -> Void, cancel: (() -> Void)?) {
        a.addAction(UIAlertAction(title: "تمام", style: .default) { _ in ok() })
        if let c = cancel { a.addAction(UIAlertAction(title: "إلغاء", style: .cancel) { _ in c() }) }
        var top = view.window?.rootViewController
        while let p = top?.presentedViewController { top = p }
        if let t = top { t.present(a, animated: true) } else if let c = cancel { c() } else { ok() }
    }
}

struct WebTab: View {
    @ObservedObject var host: WebHost
    var body: some View {
        ZStack(alignment: .top) {
            WebViewRep(view: host.view)
            if host.failed {
                C.bg.overlay(ErrorBox(msg: "ما كدرنا نفتح الصفحة، تأكّد من النت") { host.reload() })
            } else if host.loading {
                C.sub.frame(height: 2)
            }
        }
    }
}
struct WebViewRep: UIViewRepresentable {
    let view: WKWebView
    func makeUIView(context: Context) -> WKWebView { view }
    func updateUIView(_ v: WKWebView, context: Context) {}
}

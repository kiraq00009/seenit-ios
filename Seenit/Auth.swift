import SwiftUI

/// دخول / حساب جديد — نفس حساب الموقع.
struct AuthView: View {
    let onIn: () -> Void
    @State private var signup = false
    @State private var user = ""
    @State private var pass = ""
    @State private var email = ""
    @State private var busy = false
    @State private var msg: String?
    @State private var posters: [URL] = []

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                // شريط بوسترات الرائج — overlay حتى عرضه (496) ما يوسّع الصفحة أكثر من الشاشة
                Color.clear.frame(maxWidth: .infinity).frame(height: 210)
                .overlay(
                    HStack(spacing: 8) {
                        ForEach(0..<4, id: \.self) { i in
                            Pic(posters.count > i ? posters[i] : nil).frame(width: 118, height: 177).clipShape(RoundedRectangle(cornerRadius: 3))
                                .rotationEffect(.degrees(Double(i - 2) * 2.5))
                        }
                    }.fixedSize()
                )
                .clipped()
                .overlay(LinearGradient(colors: [C.bg.opacity(0.3), C.bg.opacity(0.6), C.bg], startPoint: .top, endPoint: .bottom))

                VStack(alignment: .leading, spacing: 14) {
                    LogoMark(size: 40)
                    Text(signup ? "سوّي حسابك" : "أهلًا بيك بشفته").font(F(32, .k)).foregroundColor(C.tx)
                    Text(signup ? "دقيقة وحدة، وتبدي أرشيفك." : "نفس حسابك بالموقع.").font(F(14)).foregroundColor(C.tx2)
                    Field(ph: signup ? "اسم المستخدم (إنكليزي)" : "اسم المستخدم أو الإيميل", text: $user)
                    if signup { Field(ph: "الإيميل (اختياري، للاستعادة)", text: $email, kb: .emailAddress) }
                    Field(ph: "كلمة المرور", text: $pass, secure: true)
                    if let m = msg { Text(m).font(F(13)).foregroundColor(C.heart) }
                    Button(action: go) {
                        Text(busy ? "لحظة…" : (signup ? "سوّي الحساب" : "دخول")).font(F(15, .b)).foregroundColor(C.ink)
                            .frame(maxWidth: .infinity).frame(height: 50).background(C.tx).clipShape(RoundedRectangle(cornerRadius: 3))
                    }.buttonStyle(Press()).disabled(busy || user.isEmpty || pass.isEmpty).opacity(user.isEmpty || pass.isEmpty ? 0.5 : 1)
                    Button { withAnimation(.easeOut(duration: 0.2)) { signup.toggle(); msg = nil } } label: {
                        Text(signup ? "عندي حساب ← دخول" : "ما عندي حساب ← سوّي حساب جديد").font(F(14)).foregroundColor(C.sub2)
                    }.frame(maxWidth: .infinity).padding(.top, 6)
                }.padding(.horizontal, 22).padding(.top, 4)
            }.padding(.bottom, 40)
        }
        .scrollDismissesKeyboard(.interactively)
        .background(C.bg.ignoresSafeArea())
        .task {
            if let j = try? await Api.get("/api/trending") { posters = Card.list(A(j, "results")).compactMap { Api.img($0.poster) } }
        }
    }

    private func go() {
        busy = true; msg = nil
        Task {
            do {
                let j: [String: Any]
                if signup { j = try await Api.post("/api/auth/signup", ["user": user.trimmingCharacters(in: .whitespaces), "pass": pass, "email": email.trimmingCharacters(in: .whitespaces), "lang": "ar"]) }
                else { j = try await Api.post("/api/auth/login", ["login": user.trimmingCharacters(in: .whitespaces), "pass": pass]) }
                let u = (j["user"] as? String) ?? S(O(j, "user"), "user")
                Api.setSession(S(j, "token"), u)
                busy = false; onIn()
            } catch { msg = errAr(error); busy = false }
        }
    }
}

struct Field: View {
    let ph: String; @Binding var text: String; var secure = false; var kb: UIKeyboardType = .default
    var body: some View {
        Group {
            if secure { SecureField("", text: $text, prompt: Text(ph).foregroundColor(C.mut)) }
            else { TextField("", text: $text, prompt: Text(ph).foregroundColor(C.mut)).keyboardType(kb) }
        }
        .textInputAutocapitalization(.never).autocorrectionDisabled()
        .font(F(15)).foregroundColor(C.tx)
        .padding(.horizontal, 14).frame(height: 50)
        .background(C.surf).overlay(RoundedRectangle(cornerRadius: 3).stroke(C.line, lineWidth: 1))
        .clipShape(RoundedRectangle(cornerRadius: 3))
    }
}

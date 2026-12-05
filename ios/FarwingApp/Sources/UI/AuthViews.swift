import SwiftUI
import UniformTypeIdentifiers
import FarwingProtocol

@MainActor struct ServerSetupView: View {
    @EnvironmentObject private var app: AppContainer
    @EnvironmentObject private var repository: FarwingRepository
    @Environment(\.dismiss) private var dismiss
    @State private var address = ""
    @State private var pem = ""
    @State private var mode = TrustMode.pin
    @State private var confirmed = false
    @State private var importing = false
    @State private var probe: ServerProbe?
    var body: some View {
        Page(maxWidth: 620) {
            SoftCard(padding: 22) {
                VStack(alignment: .leading, spacing: 18) {
                    Image(systemName: "server.rack").font(.largeTitle).foregroundColor(FarwingTheme.primary)
                    Text("Farwing 服务器").font(.title3.bold())
                    SoftTextField(title: "https://example.com/farwing", text: $address, keyboard: .URL)
                    Picker("证书信任方式", selection: $mode) { Text("固定 SHA-256 指纹").tag(TrustMode.pin); Text("系统 CA").tag(TrustMode.system); Text("自定义 PEM CA").tag(TrustMode.customCA) }.pickerStyle(.inline)
                    if mode == .customCA { Button(pem.isEmpty ? "导入 PEM CA" : "更换 PEM CA") { importing = true } }
                    PrimaryAction(title: app.busy > 0 ? "正在探测…" : "探测服务器", enabled: app.busy == 0 && !address.isEmpty && (mode != .customCA || !pem.isEmpty)) {
                        app.perform { probe = try await repository.probeServer(address, mode: mode, pem: pem); confirmed = false }
                    }
                }.disabled(app.busy > 0)
            }
            if let probe {
                SoftCard(padding: 22) {
                    VStack(alignment: .leading, spacing: 14) {
                        Text(probe.info.server.instanceName.isEmpty ? probe.info.server.name : probe.info.server.instanceName).font(.headline)
                        Text("协议 \(probe.info.protocol.min)–\(probe.info.protocol.max) · \(probe.info.server.version)").font(.caption).foregroundColor(FarwingTheme.secondary)
                        Text(probe.fingerprint).font(.system(.caption, design: .monospaced)).textSelection(.enabled)
                        if mode == .pin { Toggle("已与管理员核对证书指纹", isOn: $confirmed) }
                        PrimaryAction(title: "确认并保存", enabled: app.busy == 0 && (mode != .pin || confirmed)) { app.perform { try repository.saveServer(probe); dismiss() } }
                    }
                }
            } else if let config = repository.preferences.server, config.mode == .pin {
                Text("已固定的证书指纹\n\(config.trustMaterial)").font(.system(.caption, design: .monospaced)).foregroundColor(FarwingTheme.secondary).textSelection(.enabled)
            }
            Button("跳过服务器，仅使用局域网直连") { app.perform { try repository.localOnly(); dismiss() } }.frame(maxWidth: .infinity).padding()
        }.subpage("连接自建服务器")
        .onAppear { if address.isEmpty { address = repository.preferences.server?.address ?? ""; mode = repository.preferences.server?.mode ?? .pin; pem = repository.preferences.server?.mode == .customCA ? repository.preferences.server?.trustMaterial ?? "" : "" } }
        .onChange(of: address) { _ in invalidate() }.onChange(of: mode) { _ in invalidate() }
        .fileImporter(isPresented: $importing, allowedContentTypes: [.data, .text]) { result in
            app.perform {
                let url = try result.get(); let access = url.startAccessingSecurityScopedResource(); defer { if access { url.stopAccessingSecurityScopedResource() } }
                let bytes = try Data(contentsOf: url, options: .mappedIfSafe)
                guard bytes.count <= 100_000, let text = String(data: bytes, encoding: .utf8) else { throw AppFailure("证书文件过大或不是 UTF-8 PEM") }
                pem = text; invalidate()
            }
        }
    }
    private func invalidate() { probe = nil; confirmed = false }
}
@MainActor struct LoginView: View {
    @EnvironmentObject private var app: AppContainer
    @EnvironmentObject private var repository: FarwingRepository
    @State private var username = ""
    @State private var password = ""
    var body: some View {
        Page(maxWidth: 560) {
            SoftCard(padding: 24) {
                VStack(alignment: .leading, spacing: 18) {
                    Label("账号登录", systemImage: "person.crop.circle").font(.title3.bold())
                    Text(repository.preferences.server?.address ?? "").font(.caption).foregroundColor(FarwingTheme.secondary)
                    SoftTextField(title: "账号", text: $username)
                    SoftTextField(title: "密码", text: $password, secure: true)
                    PrimaryAction(title: app.busy > 0 ? "正在连接…" : "登录", enabled: app.busy == 0 && !username.isEmpty && !password.isEmpty) { app.perform { try await repository.login(username, password); password = "" } }
                }
            }
            SoftCard {
                Button { app.perform { try await repository.guest() } } label: { InfoRow(title: "游客远程协助", subtitle: "使用伙伴的设备号发起协助") }.disabled(app.busy > 0)
                Divider(); NavigationLink { ServerSetupView() } label: { InfoRow(title: "切换服务器") }
            }.buttonStyle(.plain)
            Button("仅使用局域网直连") { app.perform { try repository.localOnly() } }.frame(maxWidth: .infinity)
        }.subpage("登录 Farwing")
    }
}

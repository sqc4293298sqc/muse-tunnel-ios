import SwiftUI
import NetworkExtension

struct ContentView: View {
    @AppStorage("server") private var server = ""
    @AppStorage("port") private var port = "1080"
    @AppStorage("username") private var username = ""
    @AppStorage("password") private var password = ""
    @AppStorage("onlyMuse") private var onlyMuse = true

    @StateObject private var tunnel = TunnelManager()
    @State private var message = ""

    var body: some View {
        NavigationView {
            Form {
                Section(header: Text("SOCKS5 代理")) {
                    TextField("服务器地址", text: $server)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                    TextField("端口", text: $port)
                        .keyboardType(.numberPad)
                    TextField("用户名（可选）", text: $username)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                    SecureField("密码（可选）", text: $password)
                }

                Section(header: Text("分流模式")) {
                    Toggle("只代理 Muse 相关域名", isOn: $onlyMuse)
                    Text("开启：muse.ai 及 Meta 登录域名走代理，其余流量直连。\n关闭：全部流量走代理。")
                        .font(.footnote)
                        .foregroundColor(.secondary)
                }

                Section(header: Text("隧道")) {
                    HStack {
                        Text("当前状态")
                        Spacer()
                        Text(statusText)
                            .foregroundColor(statusColor)
                    }

                    Button(action: connect) {
                        Text(tunnel.status == .connected ? "已连接" : "启动隧道")
                            .frame(maxWidth: .infinity)
                    }
                    .disabled(tunnel.status == .connected || tunnel.status == .connecting)

                    Button(action: {
                        tunnel.stop()
                        message = ""
                    }) {
                        Text("断开")
                            .frame(maxWidth: .infinity)
                    }
                    .disabled(tunnel.status != .connected && tunnel.status != .connecting)

                    if let error = tunnel.lastError {
                        Text(error)
                            .foregroundColor(.red)
                            .font(.footnote)
                    }
                    if !message.isEmpty {
                        Text(message)
                            .foregroundColor(.orange)
                            .font(.footnote)
                    }
                }

                Section(header: Text("说明")) {
                    Text("首次连接需要在系统弹窗里允许添加 VPN 配置。代理节点需为未被 Muse 屏蔽地区的 SOCKS5 服务器。")
                        .font(.footnote)
                        .foregroundColor(.secondary)
                }
            }
            .navigationTitle("MuseTunnel")
        }
        .navigationViewStyle(.stack)
        .onAppear {
            tunnel.reload()
        }
    }

    private var statusText: String {
        switch tunnel.status {
        case .connected: return "已连接"
        case .connecting: return "连接中…"
        case .disconnecting: return "断开中…"
        case .reasserting: return "重新断言中…"
        case .invalid: return "未配置"
        default: return "未连接"
        }
    }

    private var statusColor: Color {
        switch tunnel.status {
        case .connected: return .green
        case .connecting, .reasserting: return .orange
        default: return .secondary
        }
    }

    private func connect() {
        let trimmedHost = server.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedHost.isEmpty else {
            message = "请先填写 SOCKS5 服务器地址"
            return
        }
        guard let portNumber = Int(port), portNumber > 0, portNumber <= 65535 else {
            message = "端口需在 1–65535 之间"
            return
        }
        message = "正在创建 VPN 配置，请在系统弹窗中允许…"
        tunnel.start(
            host: trimmedHost,
            port: portNumber,
            username: username.trimmingCharacters(in: .whitespacesAndNewlines),
            password: password,
            onlyMuse: onlyMuse
        ) { error in
            DispatchQueue.main.async {
                if let error {
                    message = "启动失败：\(error.localizedDescription)"
                } else {
                    message = ""
                }
            }
        }
    }
}
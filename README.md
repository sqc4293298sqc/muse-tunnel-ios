# MuseTunnel iOS

一个最小的 iOS Packet Tunnel 应用：在 App 里填写 SOCKS5 节点，通过 sing-box（Libbox v1.12.0）把流量分流到该节点。

- **只代理 Muse 相关域名**（默认）：`muse.ai`、`meta.ai`、`meta.com`、`facebook.com`、`fbcdn.net`、`instagram.com`、`cdninstagram.com`、`whatsapp.com`、`whatsapp.net`、`messenger.com` 走 SOCKS5，其余流量直连。
- **全部流量走代理**：关掉「只代理 Muse 相关域名」开关。

注意：Muse 仍会校验 Meta 账号 / App Store 地区，这个工具只解决网络出口这一层。

## 在 GitHub Actions 上出 IPA

推送到 `main` 或手动触发 `Build unsigned IPA`：

1. `macos-15` runner 克隆 sing-box `v1.12.0`，用 gomobile v0.1.7 编译 `Libbox.xcframework`（约 10 分钟）。
2. `xcodegen generate` 生成 `MuseTunnel.xcodeproj`。
3. `xcodebuild` 编译 `MuseTunnel.app`（含 `MuseTunnelExtension.appex`）。
4. 对扩展和主 App 做 ad-hoc 签名并写入 `packet-tunnel-provider` entitlement，打包成 `MuseTunnel-unsigned.ipa`。
5. 自动上传到 Releases（`build-<run_number>` 标签）和 Actions artifact。

## 本地 macOS 编译

```bash
./scripts/build-libbox.sh
brew install xcodegen
xcodegen generate
open MuseTunnel.xcodeproj
```

## 安装

- **TrollStore**：直接安装 `MuseTunnel-unsigned.ipa`。TrollStore 可写入 Network Extension entitlement，装好后打开 App，填写 SOCKS5 节点并点击「启动隧道」，在系统弹窗里允许添加 VPN 配置。
- **普通自签 / AltStore**：免费 Apple ID 的 provisioning profile 通常不含 `com.apple.developer.networking.networkextension` 权限，扩展会启动失败；需要付费 Apple Developer 账号并把 Network Extension capability 加到 App ID 与 provisioning profile 后重签。
- 运行环境：iOS 15.0+。

## 排查

扩展日志使用 `NSLog`，前缀 `[MuseTunnel]`，可在 macOS 控制台或 Xcode Devices 日志里过滤。

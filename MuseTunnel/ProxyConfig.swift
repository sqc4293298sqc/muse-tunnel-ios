import Foundation

enum ProxyConfig {
    /// Domains that must go through the SOCKS5 proxy in "Muse only" mode.
    static let museDomains: [String] = [
        "muse.ai",
        "meta.ai",
        "meta.com",
        "facebook.com",
        "fbcdn.net",
        "instagram.com",
        "cdninstagram.com",
        "whatsapp.com",
        "whatsapp.net",
        "messenger.com"
    ]

    static func make(host: String, port: Int, username: String, password: String, onlyMuse: Bool) -> String {
        var proxy: [String: Any] = [
            "type": "socks",
            "tag": "proxy",
            "server": host,
            "server_port": port,
            "version": "5"
        ]
        if !username.isEmpty {
            proxy["username"] = username
            proxy["password"] = password
        }

        let dnsProxy: [String: Any] = [
            "type": "tls",
            "tag": "dns-proxy",
            "server": "8.8.8.8",
            "detour": "proxy"
        ]
        let dnsDirect: [String: Any] = [
            "type": "udp",
            "tag": "dns-direct",
            "server": "223.5.5.5",
            "detour": "direct"
        ]

        var dns: [String: Any] = [
            "servers": [dnsProxy, dnsDirect]
        ]
        var rules: [[String: Any]] = []
        if onlyMuse {
            dns["rules"] = [
                [
                    "domain_suffix": museDomains,
                    "server": "dns-proxy"
                ]
            ]
            dns["final"] = "dns-direct"
            rules = [
                [
                    "domain_suffix": museDomains,
                    "outbound": "proxy"
                ],
                [
                    "ip_is_private": true,
                    "outbound": "direct"
                ]
            ]
        } else {
            dns["final"] = "dns-proxy"
            rules = [
                [
                    "ip_is_private": true,
                    "outbound": "direct"
                ]
            ]
        }

        let config: [String: Any] = [
            "log": [
                "level": "info",
                "timestamp": true
            ],
            "dns": dns,
            "inbounds": [
                [
                    "type": "tun",
                    "tag": "tun-in",
                    "interface_name": "tun0",
                    "inet4_address": "172.19.0.1/30",
                    "inet6_address": "fdfe:dcba:9876::1/126",
                    "mtu": 9000,
                    "auto_route": true,
                    "strict_route": true,
                    "stack": "system",
                    "sniff": true
                ] as [String: Any]
            ],
            "outbounds": [
                proxy,
                [
                    "type": "direct",
                    "tag": "direct"
                ]
            ],
            "route": [
                "rules": rules,
                "final": onlyMuse ? "direct" : "proxy",
                "auto_detect_interface": true
            ]
        ]

        let data = try! JSONSerialization.data(withJSONObject: config, options: [.prettyPrinted, .sortedKeys])
        return String(data: data, encoding: .utf8)!
    }
}
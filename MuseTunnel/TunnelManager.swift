import Foundation
import NetworkExtension

final class TunnelManager: NSObject, ObservableObject {
    static let extensionBundleID = "com.musetunnel.app.extension"

    @Published var status: NEVPNStatus = .disconnected
    @Published var lastError: String?

    private var manager: NETunnelProviderManager?

    override init() {
        super.init()
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(vpnStatusChanged),
            name: .NEVPNStatusDidChange,
            object: nil
        )
        reload()
    }

    deinit {
        NotificationCenter.default.removeObserver(self)
    }

    @objc private func vpnStatusChanged() {
        DispatchQueue.main.async {
            self.status = self.manager?.connection.status ?? .disconnected
        }
    }

    func reload() {
        NETunnelProviderManager.loadAllFromPreferences { [weak self] managers, error in
            DispatchQueue.main.async {
                guard let self else { return }
                if let error {
                    self.lastError = error.localizedDescription
                }
                self.manager = managers?.first {
                    ($0.protocolConfiguration as? NETunnelProviderProtocol)?.providerBundleIdentifier == Self.extensionBundleID
                } ?? managers?.first
                self.status = self.manager?.connection.status ?? .disconnected
            }
        }
    }

    func start(host: String, port: Int, username: String, password: String, onlyMuse: Bool, completion: @escaping (Error?) -> Void) {
        let config = ProxyConfig.make(
            host: host,
            port: port,
            username: username,
            password: password,
            onlyMuse: onlyMuse
        )

        NETunnelProviderManager.loadAllFromPreferences { [weak self] managers, error in
            if let error {
                completion(error)
                return
            }
            let manager = managers?.first {
                ($0.protocolConfiguration as? NETunnelProviderProtocol)?.providerBundleIdentifier == Self.extensionBundleID
            } ?? NETunnelProviderManager()

            let proto = (manager.protocolConfiguration as? NETunnelProviderProtocol) ?? NETunnelProviderProtocol()
            proto.providerBundleIdentifier = Self.extensionBundleID
            proto.serverAddress = "MuseTunnel Local"
            proto.providerConfiguration = ["configContent": config]
            proto.disconnectOnSleep = false

            manager.protocolConfiguration = proto
            manager.localizedDescription = "MuseTunnel"
            manager.isEnabled = true

            manager.saveToPreferences { error in
                if let error {
                    completion(error)
                    return
                }
                manager.loadFromPreferences { error in
                    if let error {
                        completion(error)
                        return
                    }
                    do {
                        try manager.connection.startVPNTunnel()
                        DispatchQueue.main.async {
                            self?.manager = manager
                            self?.status = manager.connection.status
                            self?.lastError = nil
                        }
                        completion(nil)
                    } catch {
                        completion(error)
                    }
                }
            }
        }
    }

    func stop() {
        manager?.connection.stopVPNTunnel()
    }
}
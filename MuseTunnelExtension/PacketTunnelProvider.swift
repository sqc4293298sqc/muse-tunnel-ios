import Foundation
import NetworkExtension
import Libbox

final class PacketTunnelProvider: NEPacketTunnelProvider {
    private var service: LibboxBoxService?
    private var platformInterface: TunnelPlatformInterface?

    override func startTunnel(options: [String: NSObject]? = nil) async throws {
        guard let proto = protocolConfiguration as? NETunnelProviderProtocol,
              let configContent = proto.providerConfiguration?["configContent"] as? String,
              !configContent.isEmpty
        else {
            throw NSError(
                domain: "MuseTunnel",
                code: 1,
                userInfo: [NSLocalizedDescriptionKey: "providerConfiguration 缺少 configContent"]
            )
        }

        LibboxClearServiceError()

        let base = NSTemporaryDirectory() + "/muse-tunnel"
        let setupOptions = LibboxSetupOptions()
        setupOptions.basePath = base
        setupOptions.workingPath = base + "/working"
        setupOptions.tempPath = base + "/temp"

        var error: NSError?
        LibboxSetup(setupOptions, &error)
        if let error {
            throw error
        }

        let platform = TunnelPlatformInterface(provider: self)
        platformInterface = platform

        let boxService = LibboxNewService(configContent, platform, &error)
        if let error {
            throw error
        }
        guard let boxService else {
            throw NSError(
                domain: "MuseTunnel",
                code: 2,
                userInfo: [NSLocalizedDescriptionKey: "Libbox 创建服务失败"]
            )
        }

        try boxService.start()
        service = boxService
        NSLog("[MuseTunnel] tunnel started")
    }

    override func stopTunnel(with reason: NEProviderStopReason, completionHandler: @escaping () -> Void) {
        NSLog("[MuseTunnel] stopTunnel reason=%d", reason.rawValue)
        if let service {
            do {
                try service.close()
            } catch {
                NSLog("[MuseTunnel] close service error: %@", error.localizedDescription)
            }
        }
        service = nil
        platformInterface = nil
        completionHandler()
    }
}
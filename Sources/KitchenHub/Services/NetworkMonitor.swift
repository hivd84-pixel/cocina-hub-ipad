import Foundation
import Network

final class NetworkMonitor: ObservableObject {
    @Published private(set) var isConnected: Bool = true
    private let monitor = NWPathMonitor()
    private let queue = DispatchQueue(label: "KitchenHub.NetworkMonitor")
    private var wasDisconnected = false
    var onReconnect: (() -> Void)?

    init() {
        monitor.pathUpdateHandler = { [weak self] path in
            let connected = (path.status == .satisfied)
            DispatchQueue.main.async {
                guard let self = self else { return }
                let didReconnect = connected && self.wasDisconnected
                self.isConnected = connected
                self.wasDisconnected = !connected
                if didReconnect {
                    self.onReconnect?()
                }
            }
        }
        monitor.start(queue: queue)
    }

    deinit {
        monitor.cancel()
    }
}

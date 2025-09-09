//
//  BaseXPCClient.swift
//  Scalefusion-XPCManager
//
//   Created by Ankush Ganesh on 17/04/25.
//

import Foundation

open class BaseXPCClient<ClientXPCProtocol, ServiceXPCProtocol>: NSObject, NSXPCListenerDelegate {
    //MARK: PROPERTIES
    private var isSetupDone: Bool = false
    private let connectionQueue: DispatchQueue
    private(set) var machServiceName: String
    private(set) var connectionRetryDuration: Double
    private var _remoteObject: ServiceXPCProtocol?
    private(set) var serviceConnection: NSXPCConnection?
    private let eventHandler: ClientXPCProtocol?
    private var clientInterface: NSXPCInterface
    private var serviceInterface: NSXPCInterface
    private var anonListener: NSXPCListener
    // Connection state
    private var _isConnected: Bool = false
    public var isConnected: Bool { _isConnected }
    private var _isConnecting: Bool = false

    private let accessQueue: DispatchQueue
    private let logger: XPCLoggingProtocol

    public var remoteObject: ServiceXPCProtocol? {
        get {
            return accessQueue.sync { self._remoteObject }
        }
        set {
            accessQueue.sync { self._remoteObject = newValue }
        }
    }

    public init(
        machServiceName: String,
        clientInterface: NSXPCInterface,
        serviceInterface: NSXPCInterface,
        clientEventHandler: ClientXPCProtocol,
        connectionRetryDuration: Double = 5,
        logger: XPCLoggingProtocol = XPCServiceLogger()
    ) {
        self.machServiceName = machServiceName
        self.serviceInterface = serviceInterface
        self.clientInterface = clientInterface
        self.eventHandler = clientEventHandler
        self.connectionQueue = DispatchQueue(label: machServiceName + ".xpc", qos: .userInteractive)
        self.connectionRetryDuration = connectionRetryDuration
        self.anonListener = NSXPCListener.anonymous()
        self.accessQueue = DispatchQueue(
            label: "\(machServiceName).xpc.access", qos: .userInitiated)
        self.logger = logger
    }

    //MARK: METHODS
    public func setup() {
        guard !isSetupDone else { return }
        isSetupDone = true
        anonListener.delegate = self
        anonListener.resume()
        connect()
    }

    private func connect() {
        connectionQueue.async {
            // Prevent duplicate connections
            guard !self._isConnected && !self._isConnecting else { return }

            self.logger.info("Client Connection: \(self.machServiceName) | connecting")
            self._isConnecting = true

            let connection = NSXPCConnection(machServiceName: self.machServiceName)
            connection.remoteObjectInterface = self.serviceInterface
            connection.exportedInterface = self.clientInterface
            connection.exportedObject = self.eventHandler

            connection.invalidationHandler = { [weak self] in
                guard let self else { return }
                logger.info("Client Connection: \(machServiceName) | invalidated")
                self.cleanup()
                return
            }

            connection.interruptionHandler = { [weak self] in
                guard let self else { return }
                logger.warn("Client Connection: \(machServiceName) | interrupted")
                self.cleanup()
                return
            }

            connection.resume()

            self.serviceConnection = connection

            guard
                let remoteObject =
                    connection.synchronousRemoteObjectProxyWithErrorHandler({ error in
                        self.logger.error(
                            "Client -> Service Connection: \(self.machServiceName) | failed to get remote object with error: \(error)"
                        )
                        return
                    }) as? ServiceXPCProtocol
            else {
                self.logger.error(
                    "Client -> Service Connection: \(self.machServiceName) | failed to cast remote object to ServiceXPCProtocol"
                )
                self.cleanup()
                return
            }
            self.remoteObject = remoteObject
            self.sendClientEndpoint(clientEndpoint: self.anonListener.endpoint) {
                self.logger.info(
                    "Client -> Service Connection: \(self.machServiceName) | service acknowledged client's endpoint"
                )
                self._isConnected = true
                self._isConnecting = false
                self.connectionOpened()
            }
        }
    }

    open func sendClientEndpoint(
        clientEndpoint: NSXPCListenerEndpoint, with reply: @escaping () -> Void
    ) {
        // Override in subclass to call `agentCheckIn`, Basically send the client endpoint
        fatalError("Subclasses must override sendClientEndpoint")
    }

    private func cleanup() {
        self._isConnecting = false
        self._isConnected = false
        self.remoteObject = nil
        self.connectionClosed()

        connectionQueue.asyncAfter(deadline: .now() + connectionRetryDuration) { [weak self] in
            guard let self else { return }
            logger.info("Client Connection: \(self.machServiceName) | retrying connection")
            self.connect()
        }
    }

    open func connectionClosed() {
        logger.info("Client Connection: \(machServiceName) | closed")
    }

    open func connectionOpened() {
        logger.info("Client Connection: \(machServiceName) | opened")
    }

    public func listener(
        _ listener: NSXPCListener, shouldAcceptNewConnection newConnection: NSXPCConnection
    ) -> Bool {
        logger.debug("Client Connection: \(machServiceName) | shouldAcceptNewConnection called")
        let exportedObject = eventHandler
        newConnection.exportedInterface = clientInterface
        newConnection.remoteObjectInterface = serviceInterface
        newConnection.exportedObject = exportedObject
        newConnection.invalidationHandler = {
            self.logger.info("Service -> Client Connection: \(self.machServiceName) | invalidated")
            self.connectionClosed()
        }
        newConnection.interruptionHandler = {
            self.logger.warn("Service -> Client Connection: \(self.machServiceName) | interrupted")
            self.connectionClosed()
        }
        newConnection.resume()
        return true
    }
}

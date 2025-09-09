//
//  BaseXPCServer.swift
//  Scalefusion-XPCManager
//
//  Created by Ankush Ganesh on 17/04/25.
//

import Foundation

open class BaseXPCServer<ServiceXPCProtocol, ClientXPCProtocol>: NSObject,
    NSXPCListenerDelegate
{
    private var isSetupDone: Bool = false

    private(set) var machServiceName: String
    private(set) var clientConnection: NSXPCConnection?
    private var _remoteObject: ClientXPCProtocol?
    private let eventHandler: ServiceXPCProtocol
    private var serviceInterface: NSXPCInterface
    private var clientInterface: NSXPCInterface
    private let listener: NSXPCListener

    // Serial queue for thread-safe access to remoteObject
    private let accessQueue: DispatchQueue
    private let logger: XPCLoggingProtocol

    // Thread-safe computed property for remoteObject
    public var remoteObject: ClientXPCProtocol? {
        get {
            return accessQueue.sync { _remoteObject }
        }
        set {
            accessQueue.sync { _remoteObject = newValue }
        }
    }

    public init(
        machServiceName: String,
        serviceInterface: NSXPCInterface,
        clientInterface: NSXPCInterface,
        serviceEventHandler: ServiceXPCProtocol,
        logger: XPCLoggingProtocol = XPCServiceLogger()
    ) {
        self.machServiceName = machServiceName
        self.serviceInterface = serviceInterface
        self.clientInterface = clientInterface
        self.eventHandler = serviceEventHandler
        self.listener = NSXPCListener(machServiceName: machServiceName)
        self.accessQueue = DispatchQueue(
            label: "\(machServiceName).xpc.access", qos: .userInitiated)
        self.logger = logger
        super.init()
    }

    public func setup() {
        guard !isSetupDone else { return }
        isSetupDone = true
        listener.delegate = self
        listener.resume()
        logger.info("Service starting to listen on port: \(machServiceName)")
    }

    // make sure to call this in the eventHandler' check in function, to begin the 2 way communication
    public func handleClientEndpoint(_ clientEndpoint: NSXPCListenerEndpoint) {
        logger.info("Client: \(machServiceName) checked in, will start 2 way communication")
        let connection = NSXPCConnection(listenerEndpoint: clientEndpoint)
        connection.remoteObjectInterface = clientInterface

        // Add proper handlers with weak self
        connection.invalidationHandler = { [weak self] in
            guard let self = self else { return }
            logger.info("Service -> Client Connection: \(self.machServiceName) | invalidated")
            self.cleanup()
        }

        connection.interruptionHandler = { [weak self] in
            guard let self = self else { return }
            logger.warn("Service -> Client Connection: \(self.machServiceName) | interrupted")
            self.cleanup()
        }

        connection.resume()
        self.clientConnection = connection

        // Use weak self in error handler and set remoteObject thread-safely
        let remoteObject =
            connection.synchronousRemoteObjectProxyWithErrorHandler { [weak self] error in
                guard let self = self else { return }
                logger.error(
                    "Service -> Service Connection: \(self.machServiceName) | failed to get remote object with error: \(error)"
                )
            } as? ClientXPCProtocol

        self.remoteObject = remoteObject
    }

    public func listener(
        _ listener: NSXPCListener, shouldAcceptNewConnection newConnection: NSXPCConnection
    ) -> Bool {
        logger.debug("Service Connection: \(machServiceName) | shouldAcceptNewConnection called")

        newConnection.exportedInterface = serviceInterface
        newConnection.remoteObjectInterface = clientInterface
        newConnection.exportedObject = eventHandler as AnyObject

        newConnection.invalidationHandler = { [weak self] in
            guard let self = self else { return }
            logger.info("Client -> Service Connection: \(self.machServiceName) | invalidated")
            self.cleanup()
        }

        newConnection.interruptionHandler = { [weak self] in
            guard let self = self else { return }
            logger.warn("Client -> Service Connection: \(self.machServiceName) | interrupted")
            self.cleanup()
        }

        newConnection.resume()
        return true
    }

    private func cleanup() {
        remoteObject = nil
    }

    public func isActive() -> Bool {
        return remoteObject != nil
    }

    public func invalidateConnection() {
        guard let clientConnection else { return }
        logger.info("Service Connection: \(self.machServiceName) | invalidating on request")
        clientConnection.invalidate()
        cleanup()
    }
}

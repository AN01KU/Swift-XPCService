//
//  BaseXPCClient.swift
//  Scalefusion-XPCManager
//
//   Created by Ankush Ganesh on 17/04/25.
//

import Foundation



open class BaseXPCClient<ClientXPCProtocol, ServiceXPCProcotol>: NSObject, NSXPCListenerDelegate {
    //MARK: PROPERTIES
    private var isSetupDone: Bool = false
    private let connectionQueue: DispatchQueue
    private(set) var machServiceName: String
    private(set) var connectionRetryDuration: Double
    private var _remoteObject: ServiceXPCProcotol?
    private(set) var serviceConnection: NSXPCConnection?
    private let eventHandler: ClientXPCProtocol?
    private var clientInterface: NSXPCInterface
    private var serviceInterface: NSXPCInterface
    private var anonListner: NSXPCListener
    // connection States
    private var _isConnected: Bool = false
    public var isConnected: Bool { get { _isConnected } }
    private var _isConnecting: Bool = false
    private var _isConnectingCounter: Int = 0
    
    private let accessQueue: DispatchQueue
    private let logger: XPCLoggingProtocol
    
    public var remoteObject: ServiceXPCProcotol? {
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
        self.anonListner = NSXPCListener.anonymous()
        self.accessQueue = DispatchQueue(label: "\(machServiceName).xpc.access", qos: .userInitiated)
        self.logger = logger
    }
    
    //MARK: METHODS
    public func setup() {
        guard !isSetupDone else { return }
        isSetupDone = true
        anonListner.delegate = self
        anonListner.resume()
        connect()
    }
    
    private func connect() {
        connectionQueue.async {
            // should connect?
            if self._isConnected { return }
            if self._isConnecting {
                self.logger.debug("Client Connection: \(self.machServiceName) | already in connecting state")
                self._isConnectingCounter += 1
                if self._isConnectingCounter > 10 {
                    self.logger.warn("Client Connection: \(self.machServiceName) | connecting state timed out, so will retry now")
                    self._isConnectingCounter = 0
                } else {
                    return
                }
            }
            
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
            
            let remoteObject = connection.synchronousRemoteObjectProxyWithErrorHandler { error in
                self.logger.error("Client -> Service Connection: \(self.machServiceName) | failed to get remote object with error: \(error)")
                return
            } as? ServiceXPCProcotol
            self.remoteObject = remoteObject
            self.sendClientEndpoint(clientEndpoint: self.anonListner.endpoint) {
                self.logger.info("Client -> Service Connection: \(self.machServiceName) | service acknowledged client's endpoint")
                self._isConnected = true
                self._isConnecting = false
                self.connectionOpened()
            }
        }
    }
    
    open func sendClientEndpoint(clientEndpoint: NSXPCListenerEndpoint, with reply: @escaping () -> ()) {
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
    
    open func connectionTried() { }
    
    func quitClientIfRequired() { }
    
    public func listener(_ listener: NSXPCListener, shouldAcceptNewConnection newConnection: NSXPCConnection) -> Bool {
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

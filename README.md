# XPCService Package

A Swift package providing robust, type-safe XPC (Cross-Process Communication) infrastructure for macOS applications. This package simplifies the creation of XPC services and clients with automatic connection management, error handling, and bi-directional communication.

## Features

- 🔄 **Bi-directional Communication**: Full duplex XPC communication between processes
- 🔒 **Type Safety**: Generic-based implementation for compile-time type checking
- ⚡ **Automatic Reconnection**: Built-in connection retry logic with exponential backoff
- 🧵 **Thread Safety**: Thread-safe operations with proper queue management
- 🎯 **Protocol-Based**: Clean protocol-driven architecture for easy testing
- 📊 **Connection Monitoring**: Built-in connection state tracking and logging
- 🛡️ **Error Resilience**: Robust error handling and recovery mechanisms

## Installation

### Swift Package Manager

Add the following to your `Package.swift` file:

```swift
dependencies: [
    .package(path: "path/to/XPCService")
]
```

Or add it directly in Xcode:
1. File → Add Package Dependencies
2. Enter the package URL
3. Select the version/branch
4. Add to your target

## Architecture Overview

The XPCService package provides two main components:

1. **BaseXPCServer**: For creating XPC services that listen for client connections
2. **BaseXPCClient**: For creating XPC clients that connect to services

Both components support bi-directional communication through protocol-based interfaces.

## Quick Start

### 1. Define Your Protocols

```swift
import XPCService

// Service protocol - what the service can do
@objc protocol MyServiceProtocol {
    func processData(_ data: String, reply: @escaping (String) -> Void)
    func getStatus() -> String
    func shutdown()
}

// Client protocol - what the client can receive
@objc protocol MyClientProtocol {
    func serviceDidStart()
    func serviceDidUpdateStatus(_ status: String)
    func serviceDidEncounterError(_ error: String)
}
```

### 2. Create XPC Service

```swift
class MyServiceImplementation: NSObject, MyServiceProtocol {
    weak var clientProxy: MyClientProtocol?
    
    func processData(_ data: String, reply: @escaping (String) -> Void) {
        // Process the data
        let result = "Processed: \(data)"
        reply(result)
        
        // Notify client of status update
        clientProxy?.serviceDidUpdateStatus("Processing completed")
    }
    
    func getStatus() -> String {
        return "Service is running"
    }
    
    func shutdown() {
        print("Service shutting down...")
        exit(0)
    }
}

// Set up the XPC server
let serviceImplementation = MyServiceImplementation()
let serviceInterface = NSXPCInterface(with: MyServiceProtocol.self)
let clientInterface = NSXPCInterface(with: MyClientProtocol.self)

let server = BaseXPCServer<MyServiceProtocol, MyClientProtocol>(
    machServiceName: "com.yourcompany.myservice",
    serviceInterface: serviceInterface,
    clientInterface: clientInterface,
    serviceEventHandler: serviceImplementation
)

server.setup()
RunLoop.main.run()
```

### 3. Create XPC Client

```swift
class MyClientImplementation: NSObject, MyClientProtocol {
    func serviceDidStart() {
        print("Service has started")
    }
    
    func serviceDidUpdateStatus(_ status: String) {
        print("Service status: \(status)")
    }
    
    func serviceDidEncounterError(_ error: String) {
        print("Service error: \(error)")
    }
}

// Set up the XPC client
let clientImplementation = MyClientImplementation()
let serviceInterface = NSXPCInterface(with: MyServiceProtocol.self)
let clientInterface = NSXPCInterface(with: MyClientProtocol.self)

let client = BaseXPCClient<MyClientImplementation, MyServiceProtocol>(
    machServiceName: "com.yourcompany.myservice",
    clientInterface: clientInterface,
    serviceInterface: serviceInterface,
    clientEventHandler: clientImplementation,
    connectionRetryDuration: 3.0
)

client.setup()

// Use the service
if let service = client.remoteObject {
    service.processData("Hello XPC") { result in
        print("Result: \(result)")
    }
}
```

## Advanced Usage

### Connection State Monitoring

```swift
class ConnectionMonitor {
    private let client: BaseXPCClient<MyClientImplementation, MyServiceProtocol>
    
    init(client: BaseXPCClient<MyClientImplementation, MyServiceProtocol>) {
        self.client = client
        startMonitoring()
    }
    
    func startMonitoring() {
        Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { _ in
            let isConnected = self.client.isConnected
            print("Connection status: \(isConnected ? "Connected" : "Disconnected")")
            
            if !isConnected {
                print("Attempting to reconnect...")
                self.client.setup()
            }
        }
    }
}
```

### Error Handling and Recovery

```swift
extension MyServiceImplementation {
    func handleError(_ error: Error) {
        let errorMessage = "Service error: \(error.localizedDescription)"
        print(errorMessage)
        
        // Notify connected clients
        clientProxy?.serviceDidEncounterError(errorMessage)
        
        // Implement recovery logic
        performRecovery()
    }
    
    private func performRecovery() {
        // Clean up resources
        // Reset state
        // Notify clients of recovery
        clientProxy?.serviceDidUpdateStatus("Service recovered")
    }
}
```

### Custom Configuration

```swift
// Client with custom retry duration
let client = BaseXPCClient<MyClientImplementation, MyServiceProtocol>(
    machServiceName: "com.yourcompany.myservice",
    clientInterface: clientInterface,
    serviceInterface: serviceInterface,
    clientEventHandler: clientImplementation,
    connectionRetryDuration: 5.0  // 5 second retry interval
)

// Server with custom configuration
class CustomServer: BaseXPCServer<MyServiceProtocol, MyClientProtocol> {
    override func listener(_ listener: NSXPCListener, shouldAcceptNewConnection newConnection: NSXPCConnection) -> Bool {
        // Custom connection acceptance logic
        let shouldAccept = super.listener(listener, shouldAcceptNewConnection: newConnection)
        
        if shouldAccept {
            // Additional setup for accepted connections
            configureConnection(newConnection)
        }
        
        return shouldAccept
    }
    
    private func configureConnection(_ connection: NSXPCConnection) {
        // Custom connection configuration
        connection.invalidationHandler = {
            print("Custom: Connection invalidated")
        }
        
        connection.interruptionHandler = {
            print("Custom: Connection interrupted")
        }
    }
}
```

### Multiple Client Support

```swift
class MultiClientServer: NSObject, MyServiceProtocol {
    private var connectedClients: [NSXPCConnection: MyClientProtocol] = [:]
    private let clientQueue = DispatchQueue(label: "client.management", attributes: .concurrent)
    
    func addClient(_ client: MyClientProtocol, connection: NSXPCConnection) {
        clientQueue.async(flags: .barrier) {
            self.connectedClients[connection] = client
            print("Client connected. Total clients: \(self.connectedClients.count)")
        }
    }
    
    func removeClient(connection: NSXPCConnection) {
        clientQueue.async(flags: .barrier) {
            self.connectedClients.removeValue(forKey: connection)
            print("Client disconnected. Total clients: \(self.connectedClients.count)")
        }
    }
    
    func broadcastToAllClients(_ message: String) {
        clientQueue.async {
            for (_, client) in self.connectedClients {
                client.serviceDidUpdateStatus(message)
            }
        }
    }
    
    // MyServiceProtocol implementation
    func processData(_ data: String, reply: @escaping (String) -> Void) {
        let result = "Processed: \(data)"
        reply(result)
        
        // Broadcast to all connected clients
        broadcastToAllClients("Data processing completed")
    }
}
```

## Security Considerations

### Code Signing and Entitlements

For XPC services to work properly, ensure:

1. **Proper code signing**: Both service and client must be properly signed
2. **Entitlements**: Configure appropriate entitlements for XPC communication
3. **Service registration**: Register your XPC service properly

Example entitlements for XPC service:
```xml
<key>com.apple.security.temporary-exception.mach-register.global-name</key>
<string>com.yourcompany.myservice</string>
```

### Access Control

```swift
class SecureServiceImplementation: NSObject, MyServiceProtocol {
    private let allowedClients = ["com.yourcompany.clientapp"]
    
    func validateClient(connection: NSXPCConnection) -> Bool {
        // Implement client validation logic
        guard let auditToken = connection.auditToken else { return false }
        
        // Check code signature, bundle identifier, etc.
        return performSecurityCheck(auditToken: auditToken)
    }
    
    private func performSecurityCheck(auditToken: audit_token_t) -> Bool {
        // Implement your security validation
        // Check bundle ID, code signature, etc.
        return true
    }
}
```

## API Reference

### BaseXPCServer

The main class for creating XPC services.

#### Initialization
```swift
public init(
    machServiceName: String,
    serviceInterface: NSXPCInterface,
    clientInterface: NSXPCInterface,
    serviceEventHandler: ServiceEventHandler
)
```

#### Key Methods
- `setup()`: Initialize and start the XPC listener
- `isActive() -> Bool`: Check if the service is actively listening
- `handleClientEndpoint(_:)`: Handle incoming client connections

#### Properties
- `machServiceName: String`: The Mach service name for the XPC service
- `remoteObject: ClientXPCProtocol?`: Proxy object for communicating with clients

### BaseXPCClient

The main class for creating XPC clients.

#### Initialization
```swift
public init(
    machServiceName: String,
    clientInterface: NSXPCInterface,
    serviceInterface: NSXPCInterface,
    clientEventHandler: ClientEventHandler,
    connectionRetryDuration: Double = 5.0
)
```

#### Key Methods
- `setup()`: Initialize and establish connection to the XPC service
- `sendClientEndpoint(clientEndpoint:with:)`: Send client endpoint to service

#### Properties
- `isConnected: Bool`: Current connection status
- `remoteObject: ServiceXPCProtocol?`: Proxy object for communicating with service
- `connectionRetryDuration: Double`: Retry interval for reconnection attempts

## Best Practices

### 1. Protocol Design
- Keep protocols focused and cohesive
- Use `@objc` protocol for XPC compatibility
- Design for asynchronous operations with reply blocks
- Include error handling in protocol methods

### 2. Connection Management
- Always check `isConnected` before using `remoteObject`
- Implement proper connection state monitoring
- Handle connection interruptions gracefully
- Use appropriate retry intervals

### 3. Error Handling
- Implement comprehensive error handling in both client and service
- Provide meaningful error messages to users
- Log errors for debugging and monitoring
- Implement recovery mechanisms where possible

### 4. Performance
- Minimize the frequency of XPC calls
- Batch operations when possible
- Use appropriate queue management
- Monitor memory usage in long-running services

### 5. Security
- Validate client connections in services
- Use proper code signing and entitlements
- Implement access control where needed
- Audit XPC communication in security-sensitive applications

## Testing

The package includes comprehensive tests covering:

- ✅ Server initialization and setup
- ✅ Client initialization and connection management
- ✅ Thread safety and concurrent access
- ✅ Connection state management
- ✅ Mock implementations for testing

Run tests with:
```bash
swift test
```

### Testing Your XPC Components

```swift
// Mock service for testing
class MockServiceImplementation: NSObject, MyServiceProtocol {
    var processDataCallCount = 0
    var lastProcessedData: String?
    
    func processData(_ data: String, reply: @escaping (String) -> Void) {
        processDataCallCount += 1
        lastProcessedData = data
        reply("Mock result: \(data)")
    }
    
    func getStatus() -> String {
        return "Mock status"
    }
    
    func shutdown() {
        // Mock implementation
    }
}

// Test your XPC logic with mocks
func testXPCCommunication() {
    let mockService = MockServiceImplementation()
    // Test your logic with the mock service
    mockService.processData("test") { result in
        assert(result == "Mock result: test")
    }
}
```

## Troubleshooting

### Common Issues

1. **Connection failures**: Check service registration and entitlements
2. **Permission denied**: Verify code signing and security settings
3. **Service not found**: Ensure Mach service name is correct
4. **Memory leaks**: Properly manage connection lifecycle

### Debugging Tips

- Enable XPC logging: `DYLD_PRINT_TO_FILE=/tmp/xpc.log`
- Use Console.app to view XPC system messages
- Check Activity Monitor for XPC service processes
- Verify entitlements with `codesign -d --entitlements :- YourApp.app`

## Requirements

- Swift 5.5+
- macOS 10.15+
- Xcode 12.0+
- Proper code signing for XPC functionality

## Contributing

1. Fork the repository
2. Create a feature branch
3. Add tests for new functionality
4. Ensure all tests pass
5. Submit a pull request

## License

This package is available under the MIT license. See the LICENSE file for more info.

---

**Build robust inter-process communication with confidence!** 🚀


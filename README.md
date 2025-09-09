# XPCService

A lightweight, type-safe XPC (Cross-Process Communication) package for macOS applications with automatic connection management and bi-directional communication.

## Features

- **Bi-directional Communication**: Full duplex XPC communication between processes
- **Type Safety**: Generic-based implementation for compile-time type checking
- **Automatic Reconnection**: Built-in connection retry logic with configurable intervals
- **Thread Safety**: Thread-safe operations with proper queue management
- **Protocol-Based**: Clean protocol-driven architecture for easy testing
- **Connection Monitoring**: Built-in connection state tracking and logging

## Installation

Add XPCService to your project using Swift Package Manager:

```swift
dependencies: [
    .package(url: "https://github.com/yourusername/XPCService.git", from: "1.0.0")
]
```

## Quick Start

### Define Protocols

```swift
import XPCService

// Service protocol - what the service can do
@objc protocol CalculatorServiceProtocol {
    func add(_ a: Double, _ b: Double, reply: @escaping (Double) -> Void)
    func registerClient(endpoint: NSXPCListenerEndpoint, reply: @escaping () -> Void)
}

// Client protocol - what the client can receive
@objc protocol CalculatorClientProtocol {
    func calculationDidComplete(_ result: Double)
}
```

### Create XPC Service

```swift
class CalculatorService: NSObject, CalculatorServiceProtocol {
    weak var server: BaseXPCServer<CalculatorServiceProtocol, CalculatorClientProtocol>?
    
    func add(_ a: Double, _ b: Double, reply: @escaping (Double) -> Void) {
        let result = a + b
        // Send result back to client via bi-directional communication
        server?.remoteObject?.calculationDidComplete(result)
        reply(result)
    }
    
    func registerClient(endpoint: NSXPCListenerEndpoint, reply: @escaping () -> Void) {
        // Establish bi-directional communication with client
        server?.handleClientEndpoint(endpoint)
        reply()
    }
}

let service = CalculatorService()
let server = BaseXPCServer<CalculatorServiceProtocol, CalculatorClientProtocol>(
    machServiceName: "com.example.calculator",
    serviceInterface: NSXPCInterface(with: CalculatorServiceProtocol.self),
    clientInterface: NSXPCInterface(with: CalculatorClientProtocol.self),
    serviceEventHandler: service
)
// Assign server back-reference to enable bi-directional communication
service.server = server
server.setup()
```

### Create XPC Client

```swift
class CalculatorClient: NSObject, CalculatorClientProtocol {
    func calculationDidComplete(_ result: Double) {
        print("Calculation completed: \(result)")
    }
}

class MyXPCClient: BaseXPCClient<CalculatorClient, CalculatorServiceProtocol> {
    override func sendClientEndpoint(clientEndpoint: NSXPCListenerEndpoint, with reply: @escaping () -> Void) {
        remoteObject?.registerClient(endpoint: clientEndpoint, reply: reply)
    }
}

let client = MyXPCClient(
    machServiceName: "com.example.calculator",
    clientInterface: NSXPCInterface(with: CalculatorClientProtocol.self),
    serviceInterface: NSXPCInterface(with: CalculatorServiceProtocol.self),
    clientEventHandler: CalculatorClient()
)
client.setup()

// Use the service
client.remoteObject?.add(10, 5) { result in
        print("Result: \(result)")
}
```

## Configuration

### BaseXPCClient Parameters

| Parameter | Type | Description |
|-----------|------|-------------|
| `machServiceName` | `String` | Unique identifier for the XPC service |
| `clientInterface` | `NSXPCInterface` | Interface defining client protocol |
| `serviceInterface` | `NSXPCInterface` | Interface defining service protocol |
| `clientEventHandler` | `ClientXPCProtocol` | Object implementing client protocol |
| `connectionRetryDuration` | `Double` | Retry interval in seconds (default: 5.0) |
| `logger` | `XPCLoggingProtocol` | Custom logger (default: XPCServiceLogger) |

### BaseXPCServer Parameters

| Parameter | Type | Description |
|-----------|------|-------------|
| `machServiceName` | `String` | Unique identifier for the XPC service |
| `serviceInterface` | `NSXPCInterface` | Interface defining service protocol |
| `clientInterface` | `NSXPCInterface` | Interface defining client protocol |
| `serviceEventHandler` | `ServiceXPCProtocol` | Object implementing service protocol |
| `logger` | `XPCLoggingProtocol` | Custom logger (default: XPCServiceLogger) |

## Requirements

- Swift 5.9+
- macOS 12.0+

## License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.
# XPCService Examples

This directory contains comprehensive examples demonstrating the capabilities of the XPCService package. Each example showcases different aspects of inter-process communication using macOS XPC services.

## 📁 Example Files

### 1. **BasicXPCService.swift**
**Getting started with XPC communication**
- Protocol-based service and client design
- Bi-directional communication patterns
- Basic connection management
- Error handling fundamentals
- Connection state monitoring

**Run with:**
```bash
swift BasicXPCService.swift
```

### 2. **AdvancedXPCPatterns.swift**
**Production-ready XPC patterns**
- Security-aware service implementation
- Advanced error recovery mechanisms
- Performance monitoring and analytics
- Batch operations for efficiency
- Comprehensive testing infrastructure
- Multi-client service support

**Run with:**
```bash
swift AdvancedXPCPatterns.swift
```

## 🚀 Running Examples

### Prerequisites
- Swift 5.5+
- macOS 10.15+
- Xcode 12.0+
- Proper code signing for XPC functionality
- XPCService package

### Quick Start
1. Navigate to the Examples directory
2. Run any example directly with Swift:
   ```bash
   cd Examples
   swift BasicXPCService.swift
   ```

### Setting Up XPC Services
For actual XPC service deployment, you'll need:

1. **Proper entitlements** in your app's entitlements file
2. **Code signing** for both service and client
3. **Service registration** in your app bundle

Example entitlements:
```xml
<key>com.apple.security.temporary-exception.mach-register.global-name</key>
<string>com.yourcompany.yourservice</string>
```

## 📚 Learning Path

### For Beginners
1. Start with **BasicXPCService.swift** to understand core concepts
2. Learn about protocol design for XPC communication
3. Understand bi-directional communication patterns
4. Practice basic error handling and connection management

### For Production Applications
1. Study **AdvancedXPCPatterns.swift** thoroughly
2. Implement security validation and access controls
3. Add comprehensive error recovery mechanisms
4. Set up performance monitoring and analytics
5. Create testing infrastructure for your XPC services

## 🔧 Customizing Examples

### Enabling Code Execution
The example files contain commented code blocks. To run them:

1. Uncomment the import statements:
   ```swift
   import XPCService
   ```

2. Uncomment the relevant code blocks

3. Replace example service names with your actual service identifiers

4. Add proper entitlements and code signing

### Adapting for Your Use Case
- Change Mach service names to match your application
- Update protocol definitions for your specific functionality
- Modify security validation logic as needed
- Adjust retry intervals and timeout settings

## 🎯 Real-World Usage Patterns

### Basic Service Setup
```swift
// Define your protocols
@objc protocol MyServiceProtocol {
    func performOperation(_ data: String, reply: @escaping (String) -> Void)
}

@objc protocol MyClientProtocol {
    func operationDidComplete(_ result: String)
}

// Create service
let server = BaseXPCServer<MyServiceProtocol, MyClientProtocol>(
    machServiceName: "com.yourcompany.service",
    serviceInterface: NSXPCInterface(with: MyServiceProtocol.self),
    clientInterface: NSXPCInterface(with: MyClientProtocol.self),
    serviceEventHandler: serviceImplementation
)
server.setup()
```

### Client Connection
```swift
// Create client
let client = BaseXPCClient<MyClientImplementation, MyServiceProtocol>(
    machServiceName: "com.yourcompany.service",
    clientInterface: NSXPCInterface(with: MyClientProtocol.self),
    serviceInterface: NSXPCInterface(with: MyServiceProtocol.self),
    clientEventHandler: clientImplementation
)
client.setup()

// Use the service
if let service = client.remoteObject {
    service.performOperation("test data") { result in
        print("Operation result: \(result)")
    }
}
```

## 🔍 Common XPC Patterns

### Security Validation
```swift
class SecureService: NSObject, MyServiceProtocol {
    func validateClient(connection: NSXPCConnection) -> Bool {
        // Implement security checks
        guard let auditToken = connection.auditToken else { return false }
        return performSecurityValidation(auditToken)
    }
    
    func performOperation(_ data: String, reply: @escaping (String) -> Void) {
        // Validate operation permissions
        guard validateOperationPermissions(data) else {
            reply("Permission denied")
            return
        }
        
        // Perform secure operation
        let result = processSecureData(data)
        reply(result)
    }
}
```

### Error Recovery
```swift
class ResilientClient: NSObject, MyClientProtocol {
    private var reconnectionAttempts = 0
    private let maxReconnectionAttempts = 5
    
    func connectionDidInterrupt() {
        guard reconnectionAttempts < maxReconnectionAttempts else { return }
        
        let delay = pow(2.0, Double(reconnectionAttempts))
        reconnectionAttempts += 1
        
        DispatchQueue.main.asyncAfter(deadline: .now() + delay) {
            self.attemptReconnection()
        }
    }
    
    private func attemptReconnection() {
        // Implement reconnection logic
        client.setup()
    }
}
```

### Performance Monitoring
```swift
class PerformanceMonitor {
    func trackOperation<T>(
        operation: @escaping (@escaping (T) -> Void) -> Void,
        completion: @escaping (T, TimeInterval) -> Void
    ) {
        let startTime = Date()
        
        operation { result in
            let duration = Date().timeIntervalSince(startTime)
            completion(result, duration)
        }
    }
}
```

## 🧪 Testing Your XPC Services

### Mock Service Testing
```swift
class MockService: NSObject, MyServiceProtocol {
    var mockResponses: [String: String] = [:]
    
    func setMockResponse(for input: String, response: String) {
        mockResponses[input] = response
    }
    
    func performOperation(_ data: String, reply: @escaping (String) -> Void) {
        let response = mockResponses[data] ?? "Default response"
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
            reply(response)
        }
    }
}

// Test usage
func testMyService() {
    let mockService = MockService()
    mockService.setMockResponse(for: "test", response: "success")
    
    mockService.performOperation("test") { result in
        assert(result == "success")
    }
}
```

### Integration Testing
```swift
class XPCIntegrationTests {
    func testServiceCommunication() async throws {
        // Set up real XPC communication
        let client = createTestClient()
        
        // Wait for connection
        try await waitForConnection(client, timeout: 5.0)
        
        // Test operation
        let result = try await performTestOperation(client)
        XCTAssertEqual(result, expectedResult)
    }
}
```

## 🔐 Security Best Practices

### Code Signing Requirements
```bash
# Sign your XPC service
codesign --force --sign "Developer ID Application" YourService.xpc

# Verify signing
codesign --verify --verbose YourService.xpc
```

### Entitlements Configuration
```xml
<!-- Service entitlements -->
<key>com.apple.security.temporary-exception.mach-register.global-name</key>
<string>com.yourcompany.service</string>

<!-- Client entitlements -->
<key>com.apple.security.temporary-exception.mach-lookup.global-name</key>
<string>com.yourcompany.service</string>
```

### Access Control Implementation
```swift
class AccessControlValidator {
    func validateClientAccess(connection: NSXPCConnection) -> Bool {
        // Check bundle identifier
        guard let bundleId = getBundleIdentifier(connection) else { return false }
        
        // Verify code signature
        guard verifyCodeSignature(connection) else { return false }
        
        // Check permissions
        return hasRequiredPermissions(bundleId)
    }
}
```

## 📊 Performance Considerations

### Optimization Tips
- **Minimize XPC calls** - Batch operations when possible
- **Use appropriate timeouts** - Balance responsiveness with reliability
- **Implement connection pooling** - Reuse connections efficiently
- **Monitor memory usage** - Prevent memory leaks in long-running services

### Monitoring Metrics
- Connection establishment time
- Operation latency
- Success/failure rates
- Memory and CPU usage
- Error frequency and types

## 🚨 Troubleshooting

### Common Issues
1. **Service not found**: Check Mach service name and registration
2. **Permission denied**: Verify entitlements and code signing
3. **Connection timeouts**: Check network and system load
4. **Memory leaks**: Properly manage connection lifecycle

### Debugging Tools
- **Console.app**: View XPC system messages
- **Activity Monitor**: Monitor XPC service processes
- **Instruments**: Profile performance and memory usage
- **codesign**: Verify code signing and entitlements

### Debug Logging
```swift
// Enable XPC debugging
export DYLD_PRINT_TO_FILE=/tmp/xpc_debug.log

// Custom logging in your service
print("XPC Debug: Operation started - \(operationId)")
```

## 📖 Additional Resources

- [Main README](../README.md) - Package overview and API reference
- [Apple XPC Documentation](https://developer.apple.com/library/archive/documentation/MacOSX/Conceptual/BPSystemStartup/Chapters/CreatingXPCServices.html)
- [XPC Services Programming Guide](https://developer.apple.com/documentation/xpc)
- [Code Signing Guide](https://developer.apple.com/library/archive/documentation/Security/Conceptual/CodeSigningGuide/)

## 🤝 Contributing Examples

To contribute new examples:
1. Follow the existing example structure
2. Include comprehensive comments and explanations
3. Provide real-world use case scenarios
4. Add error handling and security considerations
5. Update this README with your example
6. Test thoroughly with proper XPC setup

---

**Build secure and efficient inter-process communication!** 🚀


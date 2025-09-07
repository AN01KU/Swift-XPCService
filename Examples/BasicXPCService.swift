#!/usr/bin/env swift

import Foundation

// MARK: - Basic XPC Service Examples
// This example demonstrates creating XPC services and clients with bi-directional communication

print("=== XPCService Package - Basic Usage Examples ===\n")

// Note: In a real application, you would import the XPCService package
// import XPCService

// MARK: - 1. Protocol Definitions
print("1. Defining XPC Protocols")

/*
// Service protocol - defines what the service can do
@objc protocol CalculatorServiceProtocol {
    func add(_ a: Double, _ b: Double, reply: @escaping (Double) -> Void)
    func multiply(_ a: Double, _ b: Double, reply: @escaping (Double) -> Void)
    func divide(_ a: Double, _ b: Double, reply: @escaping (Result<Double, String>) -> Void)
    func getCalculationHistory(reply: @escaping ([String]) -> Void)
    func clearHistory()
}

// Client protocol - defines what the client can receive from service
@objc protocol CalculatorClientProtocol {
    func serviceDidStart()
    func serviceDidPerformCalculation(_ calculation: String)
    func serviceDidClearHistory()
    func serviceDidEncounterError(_ error: String)
}
*/

print("   ✅ Service protocol defines remote operations")
print("   📱 Client protocol defines callbacks from service")
print("   🔒 @objc protocols required for XPC compatibility\n")

// MARK: - 2. Service Implementation
print("2. XPC Service Implementation")

/*
class CalculatorService: NSObject, CalculatorServiceProtocol {
    private var calculationHistory: [String] = []
    private weak var clientProxy: CalculatorClientProtocol?

    // Store reference to client for callbacks
    func setClientProxy(_ proxy: CalculatorClientProtocol) {
        self.clientProxy = proxy
        proxy.serviceDidStart()
    }

    func add(_ a: Double, _ b: Double, reply: @escaping (Double) -> Void) {
        let result = a + b
        let calculation = "\(a) + \(b) = \(result)"

        calculationHistory.append(calculation)
        print("📊 Service: Performed addition - \(calculation)")

        // Notify client of the calculation
        clientProxy?.serviceDidPerformCalculation(calculation)

        // Send result back to client
        reply(result)
    }

    func multiply(_ a: Double, _ b: Double, reply: @escaping (Double) -> Void) {
        let result = a * b
        let calculation = "\(a) × \(b) = \(result)"

        calculationHistory.append(calculation)
        print("📊 Service: Performed multiplication - \(calculation)")

        clientProxy?.serviceDidPerformCalculation(calculation)
        reply(result)
    }

    func divide(_ a: Double, _ b: Double, reply: @escaping (Result<Double, String>) -> Void) {
        guard b != 0 else {
            let error = "Cannot divide by zero"
            clientProxy?.serviceDidEncounterError(error)
            reply(.failure(error))
            return
        }

        let result = a / b
        let calculation = "\(a) ÷ \(b) = \(result)"

        calculationHistory.append(calculation)
        print("📊 Service: Performed division - \(calculation)")

        clientProxy?.serviceDidPerformCalculation(calculation)
        reply(.success(result))
    }

    func getCalculationHistory(reply: @escaping ([String]) -> Void) {
        print("📋 Service: Returning \(calculationHistory.count) calculations")
        reply(calculationHistory)
    }

    func clearHistory() {
        calculationHistory.removeAll()
        print("🗑️ Service: History cleared")
        clientProxy?.serviceDidClearHistory()
    }
}

// Create and configure the XPC server
func createCalculatorService() {
    let serviceImplementation = CalculatorService()

    // Configure interfaces
    let serviceInterface = NSXPCInterface(with: CalculatorServiceProtocol.self)
    let clientInterface = NSXPCInterface(with: CalculatorClientProtocol.self)

    // Create server
    let server = BaseXPCServer<CalculatorServiceProtocol, CalculatorClientProtocol>(
        machServiceName: "com.example.calculator",
        serviceInterface: serviceInterface,
        clientInterface: clientInterface,
        serviceEventHandler: serviceImplementation
    )

    print("🚀 Starting Calculator XPC Service...")
    server.setup()

    print("✅ Calculator service is now listening for connections")
    print("🔗 Mach service name: com.example.calculator")

    // Keep the service running
    RunLoop.main.run()
}
*/

print("   ✅ Service implements business logic")
print("   📞 Uses reply blocks for async responses")
print("   🔄 Maintains client proxy for callbacks\n")

// MARK: - 3. Client Implementation
print("3. XPC Client Implementation")

/*
class CalculatorClient: NSObject, CalculatorClientProtocol {
    private var connectionStatus = "Disconnected"

    // Client protocol implementation - callbacks from service
    func serviceDidStart() {
        connectionStatus = "Connected"
        print("✅ Client: Calculator service is ready")
    }

    func serviceDidPerformCalculation(_ calculation: String) {
        print("📊 Client: Service performed calculation - \(calculation)")
    }

    func serviceDidClearHistory() {
        print("🗑️ Client: Service cleared calculation history")
    }

    func serviceDidEncounterError(_ error: String) {
        print("❌ Client: Service error - \(error)")
    }

    func getConnectionStatus() -> String {
        return connectionStatus
    }
}

// Create and configure the XPC client
func createCalculatorClient() -> BaseXPCClient<CalculatorClient, CalculatorServiceProtocol> {
    let clientImplementation = CalculatorClient()

    // Configure interfaces
    let serviceInterface = NSXPCInterface(with: CalculatorServiceProtocol.self)
    let clientInterface = NSXPCInterface(with: CalculatorClientProtocol.self)

    // Create client
    let client = BaseXPCClient<CalculatorClient, CalculatorServiceProtocol>(
        machServiceName: "com.example.calculator",
        clientInterface: clientInterface,
        serviceInterface: serviceInterface,
        clientEventHandler: clientImplementation,
        connectionRetryDuration: 3.0  // Retry every 3 seconds
    )

    print("🔗 Connecting to Calculator XPC Service...")
    client.setup()

    // Wait for connection
    var attempts = 0
    while !client.isConnected && attempts < 10 {
        Thread.sleep(forTimeInterval: 0.5)
        attempts += 1
        print("⏳ Waiting for connection... attempt \(attempts)")
    }

    if client.isConnected {
        print("✅ Client connected successfully")
    } else {
        print("❌ Client failed to connect")
    }

    return client
}
*/

print("   ✅ Client implements callback protocols")
print("   🔄 Automatic reconnection with retry logic")
print("   📡 Connection state monitoring\n")

// MARK: - 4. Using the XPC Communication
print("4. Using XPC Communication")

/*
func demonstrateXPCCommunication() {
    let client = createCalculatorClient()

    guard let calculator = client.remoteObject else {
        print("❌ Calculator service not available")
        return
    }

    print("🧮 Performing calculations via XPC...")

    // Perform addition
    calculator.add(10, 5) { result in
        print("➕ Addition result: \(result)")
    }

    // Perform multiplication
    calculator.multiply(7, 8) { result in
        print("✖️ Multiplication result: \(result)")
    }

    // Perform division with error handling
    calculator.divide(15, 3) { result in
        switch result {
        case .success(let value):
            print("➗ Division result: \(value)")
        case .failure(let error):
            print("❌ Division error: \(error)")
        }
    }

    // Try division by zero
    calculator.divide(10, 0) { result in
        switch result {
        case .success(let value):
            print("➗ Division result: \(value)")
        case .failure(let error):
            print("⚠️ Expected error: \(error)")
        }
    }

    // Get calculation history
    calculator.getCalculationHistory { history in
        print("📋 Calculation history:")
        for (index, calculation) in history.enumerated() {
            print("   \(index + 1). \(calculation)")
        }
    }

    // Clear history
    calculator.clearHistory()

    // Verify history is cleared
    calculator.getCalculationHistory { history in
        print("📋 History after clearing: \(history.count) items")
    }
}
*/

print("   ✅ Bi-directional communication demonstrated")
print("   📞 Async operations with reply blocks")
print("   🎯 Real-time notifications from service\n")

// MARK: - 5. Connection State Management
print("5. Connection State Management")

/*
class ConnectionManager {
    private let client: BaseXPCClient<CalculatorClient, CalculatorServiceProtocol>
    private var monitoringTimer: Timer?

    init(client: BaseXPCClient<CalculatorClient, CalculatorServiceProtocol>) {
        self.client = client
    }

    func startMonitoring() {
        monitoringTimer = Timer.scheduledTimer(withTimeInterval: 2.0, repeats: true) { _ in
            self.checkConnectionStatus()
        }
    }

    func stopMonitoring() {
        monitoringTimer?.invalidate()
        monitoringTimer = nil
    }

    private func checkConnectionStatus() {
        let isConnected = client.isConnected
        let status = isConnected ? "🟢 Connected" : "🔴 Disconnected"
        print("Connection Status: \(status)")

        if !isConnected {
            print("🔄 Attempting to reconnect...")
            client.setup()
        }
    }

    func performSafeCalculation(a: Double, b: Double, operation: String) {
        guard client.isConnected, let calculator = client.remoteObject else {
            print("❌ Calculator service not available")
            return
        }

        switch operation {
        case "add":
            calculator.add(a, b) { result in
                print("✅ Safe calculation result: \(result)")
            }
        case "multiply":
            calculator.multiply(a, b) { result in
                print("✅ Safe calculation result: \(result)")
            }
        default:
            print("❓ Unknown operation: \(operation)")
        }
    }
}

func demonstrateConnectionManagement() {
    let client = createCalculatorClient()
    let connectionManager = ConnectionManager(client: client)

    // Start monitoring connection
    connectionManager.startMonitoring()

    // Perform calculations safely
    connectionManager.performSafeCalculation(a: 5, b: 3, operation: "add")
    connectionManager.performSafeCalculation(a: 4, b: 6, operation: "multiply")

    // Simulate some time passing
    Thread.sleep(forTimeInterval: 5)

    // Stop monitoring
    connectionManager.stopMonitoring()
}
*/

print("   ✅ Automatic connection monitoring")
print("   🔄 Intelligent reconnection logic")
print("   🛡️ Safe operation execution\n")

// MARK: - 6. Error Handling Patterns
print("6. Error Handling Patterns")

/*
extension CalculatorService {
    func handleCalculationError(_ error: Error, operation: String) {
        let errorMessage = "Error in \(operation): \(error.localizedDescription)"
        print("🚨 Service Error: \(errorMessage)")

        // Log error for debugging
        // Logger.error(errorMessage)

        // Notify client
        clientProxy?.serviceDidEncounterError(errorMessage)
    }

    func validateInput(_ value: Double, parameterName: String) -> Bool {
        guard value.isFinite else {
            let error = "Invalid \(parameterName): not a finite number"
            clientProxy?.serviceDidEncounterError(error)
            return false
        }

        guard !value.isNaN else {
            let error = "Invalid \(parameterName): not a number"
            clientProxy?.serviceDidEncounterError(error)
            return false
        }

        return true
    }

    // Enhanced division with validation
    func safeDivide(_ a: Double, _ b: Double, reply: @escaping (Result<Double, String>) -> Void) {
        // Validate inputs
        guard validateInput(a, parameterName: "dividend") else {
            reply(.failure("Invalid dividend"))
            return
        }

        guard validateInput(b, parameterName: "divisor") else {
            reply(.failure("Invalid divisor"))
            return
        }

        // Check for division by zero
        guard abs(b) > Double.ulpOfOne else {
            let error = "Cannot divide by zero or very small number"
            clientProxy?.serviceDidEncounterError(error)
            reply(.failure(error))
            return
        }

        // Perform calculation
        let result = a / b

        // Validate result
        guard result.isFinite else {
            let error = "Division result is not finite"
            clientProxy?.serviceDidEncounterError(error)
            reply(.failure(error))
            return
        }

        let calculation = "\(a) ÷ \(b) = \(result)"
        calculationHistory.append(calculation)
        clientProxy?.serviceDidPerformCalculation(calculation)
        reply(.success(result))
    }
}
*/

print("   ✅ Comprehensive input validation")
print("   🚨 Detailed error reporting")
print("   📝 Error logging and tracking\n")

// MARK: - 7. Best Practices Summary
print("7. Best Practices Summary")

print("   🏗️ Architecture:")
print("      • Separate service and client protocols clearly")
print("      • Use weak references for client proxies")
print("      • Implement proper connection lifecycle management")

print("\n   🔒 Security:")
print("      • Validate all inputs from clients")
print("      • Implement proper authentication if needed")
print("      • Use code signing for XPC services")

print("\n   ⚡ Performance:")
print("      • Minimize XPC calls frequency")
print("      • Batch operations when possible")
print("      • Use async operations with reply blocks")

print("\n   🧪 Testing:")
print("      • Mock XPC interfaces for unit tests")
print("      • Test connection failure scenarios")
print("      • Verify error handling paths")

print("\n   📊 Monitoring:")
print("      • Log connection state changes")
print("      • Monitor service performance")
print("      • Track error rates and types")

// MARK: - 8. Common Use Cases
print("\n8. Common XPC Service Use Cases")

print("   🔐 Security Services:")
print("      • Privileged operations requiring elevation")
print("      • Secure credential management")
print("      • System-level security monitoring")

print("\n   🖥️ System Services:")
print("      • File system monitoring")
print("      • Hardware device communication")
print("      • System configuration management")

print("\n   🧮 Computational Services:")
print("      • CPU-intensive background processing")
print("      • Data analysis and processing")
print("      • Media encoding/decoding")

print("\n   📡 Communication Services:")
print("      • Network communication")
print("      • Inter-application messaging")
print("      • Real-time data streaming")

print("\n=== Basic XPC Service Examples Completed! ===")
print("🚀 Ready to build robust inter-process communication")
print("🔗 XPC enables secure and efficient process separation")
print("📚 Check advanced examples for production patterns")





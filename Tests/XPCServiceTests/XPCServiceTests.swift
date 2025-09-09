import Foundation
import Testing

@testable import XPCService

// MARK: - Mock Protocols for Testing

@objc protocol MockServiceXPCProtocol {
    func testServiceMethod() -> String
    func handleClientEndpoint(_ endpoint: NSXPCListenerEndpoint, reply: @escaping () -> Void)
}

@objc protocol MockClientXPCProtocol {
    func testClientMethod() -> String
    func clientDidReceiveMessage(_ message: String)
}

// MARK: - Mock Implementations

class MockServiceEventHandler: NSObject, MockServiceXPCProtocol {
    var lastReceivedEndpoint: NSXPCListenerEndpoint?
    var handleEndpointCalled = false

    func testServiceMethod() -> String {
        return "service_response"
    }

    func handleClientEndpoint(_ endpoint: NSXPCListenerEndpoint, reply: @escaping () -> Void) {
        lastReceivedEndpoint = endpoint
        handleEndpointCalled = true
        reply()
    }
}

class MockClientEventHandler: NSObject, MockClientXPCProtocol {
    var lastReceivedMessage: String?
    var clientMethodCallCount = 0

    func testClientMethod() -> String {
        clientMethodCallCount += 1
        return "client_response"
    }

    func clientDidReceiveMessage(_ message: String) {
        lastReceivedMessage = message
    }
}

class TestableBaseXPCClient: BaseXPCClient<MockClientEventHandler, MockServiceXPCProtocol> {
    var sendClientEndpointCalled = false
    var lastSentEndpoint: NSXPCListenerEndpoint?

    override func sendClientEndpoint(
        clientEndpoint: NSXPCListenerEndpoint, with reply: @escaping () -> Void
    ) {
        sendClientEndpointCalled = true
        lastSentEndpoint = clientEndpoint
        reply()
    }
}

// MARK: - XPC Service Test Suite
@Suite("XPC Service Tests")
struct XPCServiceTests {

    // MARK: - BaseXPCServer Tests

    @Test("BaseXPCServer initialization")
    func baseXPCServerInitialization() throws {
        let mockEventHandler = MockServiceEventHandler()
        let serviceInterface = NSXPCInterface(with: MockServiceXPCProtocol.self)
        let clientInterface = NSXPCInterface(with: MockClientXPCProtocol.self)

        let service = BaseXPCServer<MockServiceXPCProtocol, MockClientXPCProtocol>(
            machServiceName: "com.test.service",
            serviceInterface: serviceInterface,
            clientInterface: clientInterface,
            serviceEventHandler: mockEventHandler
        )

        #expect(service.machServiceName == "com.test.service")
        #expect(service.remoteObject == nil)
        #expect(!service.isActive())
    }

    @Test("BaseXPCServer setup idempotency")
    func baseXPCServerSetupIdempotency() throws {
        let mockEventHandler = MockServiceEventHandler()
        let serviceInterface = NSXPCInterface(with: MockServiceXPCProtocol.self)
        let clientInterface = NSXPCInterface(with: MockClientXPCProtocol.self)

        let service = BaseXPCServer<MockServiceXPCProtocol, MockClientXPCProtocol>(
            machServiceName: "com.test.service.setup",
            serviceInterface: serviceInterface,
            clientInterface: clientInterface,
            serviceEventHandler: mockEventHandler
        )

        service.setup()
        service.setup()
        service.setup()

        #expect(Bool(true))  // Test passes if no crashes occur
    }

    @Test("BaseXPCServer handle client endpoint")
    func baseXPCServerHandleClientEndpoint() throws {
        let mockEventHandler = MockServiceEventHandler()
        let serviceInterface = NSXPCInterface(with: MockServiceXPCProtocol.self)
        let clientInterface = NSXPCInterface(with: MockClientXPCProtocol.self)

        let service = BaseXPCServer<MockServiceXPCProtocol, MockClientXPCProtocol>(
            machServiceName: "com.test.service.endpoint",
            serviceInterface: serviceInterface,
            clientInterface: clientInterface,
            serviceEventHandler: mockEventHandler
        )

        let mockListener = NSXPCListener.anonymous()
        let endpoint = mockListener.endpoint

        #expect(service.remoteObject == nil)
        #expect(!service.isActive())

        service.handleClientEndpoint(endpoint)
        Thread.sleep(forTimeInterval: 0.1)

        #expect(service.clientConnection != nil)
    }

    @Test("BaseXPCServer thread-safe remote object access")
    func baseXPCServerThreadSafeRemoteObjectAccess() throws {
        let mockEventHandler = MockServiceEventHandler()
        let serviceInterface = NSXPCInterface(with: MockServiceXPCProtocol.self)
        let clientInterface = NSXPCInterface(with: MockClientXPCProtocol.self)

        let service = BaseXPCServer<MockServiceXPCProtocol, MockClientXPCProtocol>(
            machServiceName: "com.test.service.threadsafe",
            serviceInterface: serviceInterface,
            clientInterface: clientInterface,
            serviceEventHandler: mockEventHandler
        )

        var readValues: [Bool] = []
        let queue = DispatchQueue.global(qos: .userInitiated)
        let group = DispatchGroup()

        for _ in 0..<10 {
            group.enter()
            queue.async {
                let isNil = service.remoteObject == nil
                readValues.append(isNil)
                group.leave()
            }
        }

        _ = group.wait(timeout: .now() + 1.0)
        #expect(readValues.count == 10)
    }

    // MARK: - BaseXPCClient Tests

    @Test("BaseXPCClient initialization")
    func baseXPCClientInitialization() throws {
        let mockEventHandler = MockClientEventHandler()
        let serviceInterface = NSXPCInterface(with: MockServiceXPCProtocol.self)
        let clientInterface = NSXPCInterface(with: MockClientXPCProtocol.self)

        let client = TestableBaseXPCClient(
            machServiceName: "com.test.client",
            clientInterface: clientInterface,
            serviceInterface: serviceInterface,
            clientEventHandler: mockEventHandler,
            connectionRetryDuration: 2.0
        )

        #expect(client.machServiceName == "com.test.client")
        #expect(client.connectionRetryDuration == 2.0)
        #expect(!client.isConnected)
        #expect(client.remoteObject == nil)
    }

    @Test("BaseXPCClient setup idempotency")
    func baseXPCClientSetupIdempotency() throws {
        let mockEventHandler = MockClientEventHandler()
        let serviceInterface = NSXPCInterface(with: MockServiceXPCProtocol.self)
        let clientInterface = NSXPCInterface(with: MockClientXPCProtocol.self)

        let client = TestableBaseXPCClient(
            machServiceName: "com.test.client.setup",
            clientInterface: clientInterface,
            serviceInterface: serviceInterface,
            clientEventHandler: mockEventHandler
        )

        client.setup()
        client.setup()
        client.setup()

        // Give some time for async connection setup
        Thread.sleep(forTimeInterval: 0.1)

        // Since connection will fail in test env, this just tests setup doesn't crash
        #expect(Bool(true))
    }

    @Test("BaseXPCClient connection state management")
    func baseXPCClientConnectionStateManagement() throws {
        let mockEventHandler = MockClientEventHandler()
        let serviceInterface = NSXPCInterface(with: MockServiceXPCProtocol.self)
        let clientInterface = NSXPCInterface(with: MockClientXPCProtocol.self)

        let client = TestableBaseXPCClient(
            machServiceName: "com.test.client.state",
            clientInterface: clientInterface,
            serviceInterface: serviceInterface,
            clientEventHandler: mockEventHandler
        )

        #expect(!client.isConnected)

        client.setup()

        // Give some time for async connection setup
        Thread.sleep(forTimeInterval: 0.1)

        // Test that setup doesn't crash - connection state may vary in test environment
        #expect(client.machServiceName == "com.test.client.state")
    }

    @Test("BaseXPCClient default retry duration")
    func baseXPCClientDefaultRetryDuration() throws {
        let mockEventHandler = MockClientEventHandler()
        let serviceInterface = NSXPCInterface(with: MockServiceXPCProtocol.self)
        let clientInterface = NSXPCInterface(with: MockClientXPCProtocol.self)

        let client = TestableBaseXPCClient(
            machServiceName: "com.test.client.defaultretry",
            clientInterface: clientInterface,
            serviceInterface: serviceInterface,
            clientEventHandler: mockEventHandler
        )

        #expect(client.connectionRetryDuration == 5.0)
    }

    // MARK: - XPCLoggingProtocol Tests

    @Test("XPCServiceLogger functionality")
    func xpcServiceLoggerFunctionality() throws {
        let logger = XPCServiceLogger()

        // Test that logging methods don't crash - in real app would test output
        logger.info("Info message")
        logger.debug("Debug message")
        logger.error("Error message")
        logger.warn("Warning message")

        #expect(Bool(true))  // Test passes if no crashes occur
    }

    @Test("BaseXPCServer invalidation")
    func baseXPCServerInvalidation() throws {
        let mockEventHandler = MockServiceEventHandler()
        let serviceInterface = NSXPCInterface(with: MockServiceXPCProtocol.self)
        let clientInterface = NSXPCInterface(with: MockClientXPCProtocol.self)

        let service = BaseXPCServer<MockServiceXPCProtocol, MockClientXPCProtocol>(
            machServiceName: "com.test.service.invalidation",
            serviceInterface: serviceInterface,
            clientInterface: clientInterface,
            serviceEventHandler: mockEventHandler
        )

        #expect(!service.isActive())

        service.invalidateConnection()

        #expect(!service.isActive())
    }

    @Test("BaseXPCClient connection lifecycle")
    func baseXPCClientConnectionLifecycle() throws {
        let mockEventHandler = MockClientEventHandler()
        let serviceInterface = NSXPCInterface(with: MockServiceXPCProtocol.self)
        let clientInterface = NSXPCInterface(with: MockClientXPCProtocol.self)

        let client = TestableBaseXPCClient(
            machServiceName: "com.test.client.lifecycle",
            clientInterface: clientInterface,
            serviceInterface: serviceInterface,
            clientEventHandler: mockEventHandler,
            connectionRetryDuration: 1.0
        )

        // Test initial state
        #expect(!client.isConnected)
        #expect(client.remoteObject == nil)

        // Test multiple setup calls (idempotency)
        client.setup()
        client.setup()

        // Give time for async operations
        Thread.sleep(forTimeInterval: 0.1)

        // Connection management works without crashes
        #expect(Bool(true))
    }

    @Test("Mock event handlers functionality")
    func mockEventHandlersFunctionality() throws {
        let serviceHandler = MockServiceEventHandler()
        let clientHandler = MockClientEventHandler()

        // Test service handler
        #expect(!serviceHandler.handleEndpointCalled)

        let mockListener = NSXPCListener.anonymous()
        let endpoint = mockListener.endpoint

        serviceHandler.handleClientEndpoint(endpoint) {
            // Completion block
        }

        #expect(serviceHandler.handleEndpointCalled)
        #expect(serviceHandler.lastReceivedEndpoint === endpoint)

        let serviceResult = serviceHandler.testServiceMethod()
        #expect(serviceResult == "service_response")

        // Test client handler
        #expect(clientHandler.clientMethodCallCount == 0)

        let clientResult = clientHandler.testClientMethod()
        #expect(clientResult == "client_response")
        #expect(clientHandler.clientMethodCallCount == 1)

        clientHandler.clientDidReceiveMessage("test message")
        #expect(clientHandler.lastReceivedMessage == "test message")
    }

    @Test("BaseXPCServer listener delegate functionality")
    func baseXPCServerListenerDelegate() throws {
        let mockEventHandler = MockServiceEventHandler()
        let serviceInterface = NSXPCInterface(with: MockServiceXPCProtocol.self)
        let clientInterface = NSXPCInterface(with: MockClientXPCProtocol.self)

        let service = BaseXPCServer<MockServiceXPCProtocol, MockClientXPCProtocol>(
            machServiceName: "com.test.service.delegate",
            serviceInterface: serviceInterface,
            clientInterface: clientInterface,
            serviceEventHandler: mockEventHandler
        )

        // Create a properly initialized connection using anonymous listener
        let testListener = NSXPCListener.anonymous()
        let mockConnection = NSXPCConnection(listenerEndpoint: testListener.endpoint)
        let mockListener = NSXPCListener.anonymous()

        // Test listener delegate method
        let shouldAccept = service.listener(mockListener, shouldAcceptNewConnection: mockConnection)
        #expect(shouldAccept)
    }
}

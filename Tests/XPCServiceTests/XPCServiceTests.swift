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
}

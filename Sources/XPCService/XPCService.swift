//
//  XPCService.swift
//  XPCService Package
//
//  Created by Ankush Ganesh on 01/09/25.
//

import Foundation

/// XPCService provides simple and clean XPC communication for macOS applications.
///
/// This package provides two main classes:
/// - `BaseXPCClient<ClientXPCProtocol, ServiceXPCProtocol>`: Generic XPC client base class
/// - `BaseXPCServer<ServiceXPCProtocol, ClientXPCProtocol>`: Generic XPC service base class
///
/// Example usage:
/// ```swift
/// class MyXPCClient: BaseXPCClient<MyClientProtocol, MyServiceProtocol> {
///     override func sendClientEndpoint(clientEndpoint: NSXPCListenerEndpoint, with reply: @escaping () -> ()) {
///         // Send endpoint to service for bi-directional communication
///         remoteObject?.registerClient(endpoint: clientEndpoint, reply: reply)
///     }
/// }
/// ```

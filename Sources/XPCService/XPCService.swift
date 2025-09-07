//
//  XPCService.swift
//  XPCService Package
//
//  Created by Ankush Ganesh on 01/09/25.
//

import Foundation
// Re-export the main classes for easier importing
@_exported import Foundation

// The main XPC classes are defined in their respective files:
// - BaseXPCClient: Generic XPC client base class
// - BaseXPCServer: Generic XPC service base class

// This package provides two main classes:
// 1. BaseXPCClient<ClientXPCProtocol, ServiceXPCProtocol>
// 2. BaseXPCServer<ServiceXPCProtocol, ClientXPCProtocol>

// Usage:
// import XPCService
//
// class MyXPCClient: BaseXPCClient<MyClientProtocol, MyServiceProtocol> {
//     override func sendClientEndpoint(clientEndpoint: NSXPCListenerEndpoint, with reply: @escaping () -> ()) {
//         // Implementation
//     }
// }
//
// class MyXPCService: BaseXPCServer<MyServiceProtocol, MyClientProtocol> {
//     // Implementation
// }

//
//  XPCLoggingProtocol.swift
//  XPCService
//
//  Created by Ankush Ganesh on 06/09/25.
//


/// Protocol for logging within XPCService
public protocol XPCLoggingProtocol {
    func info(_ value: String)
    func debug(_ value: String)
    func error(_ value: String)
    func warn(_ value: String)
}

public class XPCServiceLogger: XPCLoggingProtocol {
    public init() {}
    public func info(_ value: String) { print("INFO: \(value)") }
    public func debug(_ value: String) { print("DEBUG: \(value)") }
    public func error(_ value: String) { print("ERROR: \(value)") }
    public func warn(_ value: String) { print("WARN: \(value)") }
}

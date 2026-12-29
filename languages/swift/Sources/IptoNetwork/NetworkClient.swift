import Foundation
import Dispatch

public enum CLIError: LocalizedError {
    case exit(String, Int32, String)
    case invalidJSON(String)

    public var errorDescription: String? {
        switch self {
        case let .exit(action, status, message):
            return "\(action) exited \(status): \(message)"
        case let .invalidJSON(action):
            return "\(action): invalid JSON on stdout"
        }
    }
}

/// Blocking CLI client. Each method returns validated JSON for JSONDecoder.
public struct NetworkClient {
    private let executable: String

    public init(executable: String = "ipto-network") {
        self.executable = executable
    }

    private func run(_ action: String, _ args: [String] = [], confirm: Bool = false) throws -> Data {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/env")
        process.arguments = [executable, action] + args + (confirm ? ["--confirm"] : [])
        let output = Pipe()
        let errors = Pipe()
        process.standardOutput = output
        process.standardError = errors
        process.standardInput = FileHandle.nullDevice
        try process.run()

        // Drain both pipes concurrently, even when one exceeds the OS pipe buffer.
        let queue = DispatchQueue(label: "ai.ipto.stderr")
        final class Buffer: @unchecked Sendable {
            var data = Data()
        }
        let stderr = Buffer()
        queue.async { stderr.data = errors.fileHandleForReading.readDataToEndOfFile() }
        let data = output.fileHandleForReading.readDataToEndOfFile()
        process.waitUntilExit()
        let diagnostic = queue.sync { stderr.data }
        guard process.terminationReason == .exit, process.terminationStatus == 0 else {
            let text = String(decoding: diagnostic, as: UTF8.self)
            throw CLIError.exit(action, process.terminationStatus, text.trimmingCharacters(in: .whitespacesAndNewlines))
        }
        do {
            _ = try JSONSerialization.jsonObject(with: data, options: .fragmentsAllowed)
        } catch {
            throw CLIError.invalidJSON(action)
        }
        return data
    }

    public func me() throws -> Data { try run("me") }
    public func profile() throws -> Data { try run("profile") }
    public func listings() throws -> Data { try run("listings") }
    public func requests() throws -> Data { try run("requests") }
    public func request(_ id: String) throws -> Data { try run("request", [id]) }
    public func responses() throws -> Data { try run("responses") }
    public func drives() throws -> Data { try run("drives") }
    public func offers() throws -> Data { try run("offers") }
    public func orders() throws -> Data { try run("orders") }
    public func logout() throws -> Data { try run("logout") }

    public func draft(_ file: String, confirm: Bool = false) throws -> Data {
        try run("draft", [file], confirm: confirm)
    }

    public func submit(_ id: String, updatedAt: String, confirm: Bool = false) throws -> Data {
        try run("submit", [id, "--updated-at", updatedAt], confirm: confirm)
    }

    public func respond(_ id: String, file: String, confirm: Bool = false) throws -> Data {
        try run("respond", [id, file], confirm: confirm)
    }
}

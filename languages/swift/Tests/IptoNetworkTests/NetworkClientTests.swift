import Foundation
import XCTest
import IptoNetwork

final class NetworkClientTests: XCTestCase {
    func testCLI() throws {
        let fake = FileManager.default.temporaryDirectory.appendingPathComponent("fake cli \(UUID())")
        let script = """
        #!/usr/bin/env python3
        import sys, json, os
        if sys.argv[1:] == ['request', 'fail']:
            sys.exit('offline')
        if sys.argv[1:] == ['request', 'invalid']:
            print('oops')
        else:
            print(json.dumps([os.getenv('IPTO_NETWORK_ENV', ''), *sys.argv[1:]]))
        """
        try script.write(to: fake, atomically: true, encoding: .utf8)
        defer { try? FileManager.default.removeItem(at: fake) }
        try FileManager.default.setAttributes([.posixPermissions: 0o700], ofItemAtPath: fake.path)
        let client = NetworkClient(executable: fake.path)
        let file = "my $data; 1.json"
        func check(_ data: Data, _ args: String...) throws {
            let env = ProcessInfo.processInfo.environment["IPTO_NETWORK_ENV"] ?? ""
            XCTAssertEqual(try JSONDecoder().decode([String].self, from: data), [env] + args)
        }
        try check(client.me(), "me")
        try check(client.profile(), "profile")
        try check(client.listings(), "listings")
        try check(client.requests(), "requests")
        try check(client.request("id"), "request", "id")
        try check(client.responses(), "responses")
        try check(client.drives(), "drives")
        try check(client.offers(), "offers")
        try check(client.orders(), "orders")
        try check(client.logout(), "logout")
        try check(client.draft(file), "draft", file)
        try check(client.draft(file, confirm: true), "draft", file, "--confirm")
        try check(client.submit("id", updatedAt: "a b"), "submit", "id", "--updated-at", "a b")
        try check(client.submit("id", updatedAt: "a b", confirm: true), "submit", "id", "--updated-at", "a b", "--confirm")
        try check(client.respond("id", file: file, confirm: false), "respond", "id", file)
        try check(client.respond("id", file: file, confirm: true), "respond", "id", file, "--confirm")
        XCTAssertThrowsError(try client.request("fail")) {
            XCTAssertTrue($0.localizedDescription.contains("offline"))
        }
        XCTAssertThrowsError(try client.request("invalid")) {
            XCTAssertTrue($0.localizedDescription.contains("JSON"))
        }
    }
}

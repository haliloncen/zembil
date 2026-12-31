import AccountKit
import CompanionKit
import Darwin
import Foundation

// Both sides of CompanionKit as programs of their own, with made-up accounts: no keychain, no network, no real login.
// The tests sign copies of this program and let them talk to each other (docs/v2/accounts.md, "Asked by another app").
//
//   companion-demo zembil <name> <requirement>   a Zembil with the accounts "work" (in use) and "home"; ends with its input
//   companion-demo state  <name> <requirement>
//   companion-demo switch <name> <requirement> <account> [request] [seconds since the press]
//   companion-demo late   <name> <program> [argument …]    asks, then becomes another program at once ("stay": stays until its input ends)
// l10n-scan: off

func say(_ line: String) { FileHandle.standardOutput.write(Data((line + "\n").utf8)) }

func login(_ name: String) -> Data {
    let ends = Int64((Date().timeIntervalSince1970 + 8 * 3600) * 1000)
    return Data(#"{"claudeAiOauth":{"accessToken":"at-\#(name)","refreshToken":"rt-\#(name)","expiresAt":\#(ends),"scopes":["user:inference","user:profile"],"subscriptionType":"max"}}"#.utf8)
}

func config(_ name: String) -> Data {
    Data(#"{"oauthAccount":{"emailAddress":"\#(name)@example.com","accountUuid":"uuid-\#(name)","organizationUuid":"org-\#(name)"}}"#.utf8)
}

@MainActor
func zembil(name: String, trusts: ProgramSignature, root: URL) async throws -> (AccountService, CompanionDoor) {
    try FileManager.default.createDirectory(at: root.appendingPathComponent(".claude"), withIntermediateDirectories: true)
    let home = ClaudeHome(home: root, userName: "demo"), keychain = MemoryKeychain(), transport = FakeTransport()
    transport.answer { request in
        switch request.url?.path {
        case "/v1/oauth/token": .init(json: #"{"access_token":"at-new","refresh_token":"rt-new","expires_in":28800}"#)
        case "/api/oauth/usage": .init(json: #"{"five_hour":{"utilization":10,"resets_at":null},"seven_day":null}"#)
        default: nil
        }
    }
    let service = AccountService(environment: AccountEnvironment(home: home, claudeKeychain: keychain, vaultKeychain: MemoryKeychain(), vaultService: "works.halil.zembil.demo",
                                                                 transport: transport, stateFile: AccountStateFile(url: nil), swapTool: FixedSwapTool(running: false),
                                                                 signInDirectory: root.appendingPathComponent("sign-in")))
    service.setEnabled(true)
    service.stop()
    for who in ["home", "work"] {
        try keychain.write(login(who), service: ClaudeHome.keychainService, account: "demo")
        try config(who).write(to: home.globalConfig)
        guard let id = await service.addCurrentLogin() else { say("no account"); exit(3) }
        say("\(who) \(id.raw)")
    }
    let door = CompanionDoor(accounts: service, name: name, trusts: trusts)
    door.onTrace = { say($0) }
    door.setOpen(true)
    say(door.isOpen ? "open" : "closed")
    return (service, door)
}

let arguments = Array(CommandLine.arguments.dropFirst())
guard arguments.count >= 3 else { say("see main.swift"); exit(64) }
let (command, name) = (arguments[0], arguments[1])

if command == "late" {
    let question = AccountQuestion(ask: .switch, request: UUID().uuidString, account: "any", pressedAt: Date().timeIntervalSince1970)
    guard ZembilAccounts(name: name).sendOnly(question) else { say("not sent"); exit(3) }
    if arguments[2] == "stay" { while readLine() != nil {}; exit(0) }
    var argv = arguments.dropFirst(2).map { strdup($0) as UnsafeMutablePointer<CChar>? } + [nil]
    execv(arguments[2], &argv)
    exit(4)
}

guard let trusts = ProgramSignature(arguments[2]) else { say("not a requirement"); exit(64) }
switch command {
case "zembil":
    let root = FileManager.default.temporaryDirectory.appendingPathComponent("companion-demo-\(UUID().uuidString)", isDirectory: true)
    defer { try? FileManager.default.removeItem(at: root) }
    let kept = try await zembil(name: name, trusts: trusts, root: root)
    while await Task.detached(operation: { readLine() }).value != nil {}
    withExtendedLifetime(kept) {}
case "state", "switch":
    let zembil = ZembilAccounts(name: name, trusts: trusts)
    do {
        let answer = if command == "state" { try await zembil.state() } else {
            try await zembil.switchTo(arguments.count > 3 ? arguments[3] : "", request: arguments.count > 4 ? UUID(uuidString: arguments[4]) ?? UUID() : UUID(),
                                      pressedAt: Date().addingTimeInterval(-(arguments.count > 5 ? Double(arguments[5]) ?? 0 : 0)))
        }
        let encoder = JSONEncoder()
        encoder.outputFormatting = .sortedKeys
        say(String(decoding: try encoder.encode(answer), as: UTF8.self))
    } catch { say("\(error)") }
default: say("see main.swift"); exit(64)
}
// l10n-scan: on

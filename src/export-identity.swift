// Exports one signing identity (certificate + private key) from the keychain
// as a PKCS#12 file. `security export` can only dump every identity at once.
//
//   masg-export-identity <sha1> <out.p12>
//
// The passphrase comes from $MASG_P12_PASSWORD so it never appears in argv.
// macOS asks once for permission to export the private key.
import CryptoKit
import Foundation
import Security

func fail(_ message: String) -> Never {
    FileHandle.standardError.write(Data("masg-export-identity: \(message)\n".utf8))
    exit(1)
}

let args = CommandLine.arguments
guard args.count == 3 else { fail("usage: masg-export-identity <sha1> <out.p12>") }
let wanted = args[1].uppercased()
let output = URL(fileURLWithPath: args[2])
guard let passphrase = ProcessInfo.processInfo.environment["MASG_P12_PASSWORD"], !passphrase.isEmpty else {
    fail("MASG_P12_PASSWORD is not set")
}

let query: [String: Any] = [
    kSecClass as String: kSecClassIdentity,
    kSecReturnRef as String: true,
    kSecMatchLimit as String: kSecMatchLimitAll,
]
var result: CFTypeRef?
guard SecItemCopyMatching(query as CFDictionary, &result) == errSecSuccess,
      let identities = result as? [SecIdentity] else {
    fail("no identities found in the keychain")
}

func sha1(of identity: SecIdentity) -> String? {
    var cert: SecCertificate?
    guard SecIdentityCopyCertificate(identity, &cert) == errSecSuccess, let cert else { return nil }
    let der = SecCertificateCopyData(cert) as Data
    return Insecure.SHA1.hash(data: der).map { String(format: "%02X", $0) }.joined()
}

guard let identity = identities.first(where: { sha1(of: $0) == wanted }) else {
    fail("no identity with SHA-1 \(wanted)")
}

// Kept in a variable so the bridged string outlives the export call.
let cfPassphrase = passphrase as CFString
var params = SecItemImportExportKeyParameters(
    version: UInt32(SEC_KEY_IMPORT_EXPORT_PARAMS_VERSION),
    flags: [],
    passphrase: Unmanaged.passUnretained(cfPassphrase),
    alertTitle: nil,
    alertPrompt: nil,
    accessRef: nil,
    keyUsage: nil,
    keyAttributes: nil)
var exported: CFData?
let status = withExtendedLifetime(cfPassphrase) {
    SecItemExport(identity, .formatPKCS12, [], &params, &exported)
}
guard status == errSecSuccess, let exported else {
    let reason = SecCopyErrorMessageString(status, nil) as String? ?? "OSStatus \(status)"
    fail("export failed: \(reason)")
}
do {
    try (exported as Data).write(to: output, options: [.atomic])
    try FileManager.default.setAttributes([.posixPermissions: 0o600], ofItemAtPath: output.path)
} catch {
    fail("cannot write \(output.path): \(error.localizedDescription)")
}

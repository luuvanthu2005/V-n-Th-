import CryptoKit
import Foundation

struct CapabilityClaims: Codable {
    let aud: String
    let exp: TimeInterval
    let iat: TimeInterval
    let nonce: String
    let scope: [String]
    let sub: String
}

struct VerifiedCapability {
    let payload: Data
    let signatureDER: Data
    let claims: CapabilityClaims
}

enum CapabilityVerificationError: LocalizedError {
    case malformedBase64
    case invalidPublicKey
    case invalidSignature
    case malformedClaims
    case wrongAudience
    case expired
    case issuedInFuture
    case missingScope

    var errorDescription: String? {
        switch self {
        case .malformedBase64:
            return "Payload hoặc chữ ký không phải Base64 hợp lệ."
        case .invalidPublicKey:
            return "Public key nhúng trong ứng dụng không hợp lệ."
        case .invalidSignature:
            return "Chữ ký capability không hợp lệ."
        case .malformedClaims:
            return "Không giải mã được claims."
        case .wrongAudience:
            return "Capability được cấp cho ứng dụng khác."
        case .expired:
            return "Capability đã hết hạn."
        case .issuedInFuture:
            return "Thời điểm phát hành capability không hợp lệ."
        case .missingScope:
            return "Capability không có quyền diagnostics.read."
        }
    }
}

enum CapabilityVerifier {
    // Public key P-256. Private key tương ứng không nằm trong project.
    private static let publicKeyDERBase64 =
        "MFkwEwYHKoZIzj0CAQYIKoZIzj0DAQcDQgAEp/RQ4R1VoNHyFyz0VygAZlFg0ddIR/3GOC3qnHWdZvLE93kvM60363a9yZhvEW0q/k871xYEuoLgZNVFz+24gQ=="

    static func verify(
        payloadBase64: String,
        signatureDERBase64: String,
        expectedAudience: String
    ) throws -> VerifiedCapability {
        guard
            let payload = Data(base64Encoded: payloadBase64),
            let signatureData = Data(base64Encoded: signatureDERBase64)
        else {
            throw CapabilityVerificationError.malformedBase64
        }

        guard let publicKeyData = Data(base64Encoded: publicKeyDERBase64) else {
            throw CapabilityVerificationError.invalidPublicKey
        }

        let publicKey: P256.Signing.PublicKey
        let signature: P256.Signing.ECDSASignature
        do {
            publicKey = try P256.Signing.PublicKey(derRepresentation: publicKeyData)
            signature = try P256.Signing.ECDSASignature(derRepresentation: signatureData)
        } catch {
            throw CapabilityVerificationError.invalidPublicKey
        }

        guard publicKey.isValidSignature(signature, for: payload) else {
            throw CapabilityVerificationError.invalidSignature
        }

        let claims: CapabilityClaims
        do {
            claims = try JSONDecoder().decode(CapabilityClaims.self, from: payload)
        } catch {
            throw CapabilityVerificationError.malformedClaims
        }

        guard claims.aud == expectedAudience else {
            throw CapabilityVerificationError.wrongAudience
        }

        let now = Date().timeIntervalSince1970
        guard claims.exp > now else {
            throw CapabilityVerificationError.expired
        }
        guard claims.iat <= now + 300 else {
            throw CapabilityVerificationError.issuedInFuture
        }
        guard claims.scope.contains("diagnostics.read") else {
            throw CapabilityVerificationError.missingScope
        }

        return VerifiedCapability(
            payload: payload,
            signatureDER: signatureData,
            claims: claims
        )
    }
}


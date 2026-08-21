import CryptoKit
import DeviceCheck
import Foundation

struct AppAttestProof {
    let keyID: String
    let challenge: Data
    let attestationObject: Data
}

enum AppAttestClientError: LocalizedError {
    case unsupported
    case missingResult

    var errorDescription: String? {
        switch self {
        case .unsupported:
            return "App Attest không được hỗ trợ trên thiết bị/môi trường này."
        case .missingResult:
            return "App Attest không trả về dữ liệu."
        }
    }
}

enum AppAttestClient {
    static func createProof(for challenge: Data) async throws -> AppAttestProof {
        let service = DCAppAttestService.shared
        guard service.isSupported else {
            throw AppAttestClientError.unsupported
        }

        let keyID: String = try await withCheckedThrowingContinuation { continuation in
            service.generateKey { keyID, error in
                if let error {
                    continuation.resume(throwing: error)
                } else if let keyID {
                    continuation.resume(returning: keyID)
                } else {
                    continuation.resume(throwing: AppAttestClientError.missingResult)
                }
            }
        }

        let clientDataHash = Data(SHA256.hash(data: challenge))
        let attestation: Data = try await withCheckedThrowingContinuation { continuation in
            service.attestKey(keyID, clientDataHash: clientDataHash) { object, error in
                if let error {
                    continuation.resume(throwing: error)
                } else if let object {
                    continuation.resume(returning: object)
                } else {
                    continuation.resume(throwing: AppAttestClientError.missingResult)
                }
            }
        }

        return AppAttestProof(
            keyID: keyID,
            challenge: challenge,
            attestationObject: attestation
        )
    }
}



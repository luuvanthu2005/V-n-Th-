import Combine
import Foundation

@MainActor
final class HardenedAuthModel: ObservableObject {
    enum State {
        case idle
        case verified(VerifiedCapability)
        case rejected(String)
    }

    static let demoPayloadBase64 =
        "eyJhdWQiOiJjb20uZXhhbXBsZS5LZXlTZWN1cml0eUxhYiIsImV4cCI6NDEwMjQ0NDgwMCwiaWF0IjoxNzAwMDAwMDAwLCJub25jZSI6Im9mZmxpbmUtZGVtby1vbmx5Iiwic2NvcGUiOlsiZGlhZ25vc3RpY3MucmVhZCJdLCJzdWIiOiJkZW1vLWFwcC1pbnN0YW5jZSJ9"
    static let demoSignatureDERBase64 =
        "MEQCIC7cTKezCsfMT6ynFp+dovb5ZCWQJDYanuFjXjSnj9e9AiAZS3mVGG4a6dcy7kCX/QPQZ/zWhdZNl7I9eDxs0489rQ=="

    @Published var payloadBase64 = ""
    @Published var signatureBase64 = ""
    @Published private(set) var state: State = .idle
    @Published private(set) var protectedActionResult = "Chưa gọi thao tác bảo vệ"
    @Published private(set) var appAttestStatus = "Chưa tạo proof"

    var isAuthorized: Bool {
        if case .verified = state {
            return true
        }
        return false
    }

    func loadDemoCapability() {
        payloadBase64 = Self.demoPayloadBase64
        signatureBase64 = Self.demoSignatureDERBase64
        state = .idle
        protectedActionResult = "Đã nạp mẫu; chưa xác minh"
    }

    func verify() {
        let audience = Bundle.main.bundleIdentifier ?? "com.example.KeySecurityLab"
        do {
            let capability = try CapabilityVerifier.verify(
                payloadBase64: payloadBase64,
                signatureDERBase64: signatureBase64,
                expectedAudience: audience
            )
            state = .verified(capability)
            protectedActionResult = "Capability hợp lệ; chưa gọi thao tác bảo vệ"
        } catch {
            state = .rejected(error.localizedDescription)
            protectedActionResult = "Bị từ chối"
        }
    }

    func performProtectedAction() {
        // Demo kiểm tra lại capability tại điểm sử dụng. Trong sản phẩm thật,
        // server phải tự xác minh token và App Attest assertion trước khi xử lý.
        verify()
        guard case let .verified(capability) = state else {
            protectedActionResult = "Server giả lập từ chối: capability không hợp lệ"
            return
        }

        protectedActionResult =
            "Server giả lập chấp nhận scope: \(capability.claims.scope.joined(separator: ", "))"
    }

    func reset() {
        payloadBase64 = ""
        signatureBase64 = ""
        state = .idle
        protectedActionResult = "Chưa gọi thao tác bảo vệ"
        appAttestStatus = "Chưa tạo proof"
    }

    func createAppAttestProof() async {
        appAttestStatus = "Đang tạo key và attestation…"
        do {
            // Trong hệ thống thật, challenge này phải do server phát và chỉ dùng một lần.
            let challenge = Data(UUID().uuidString.utf8)
            let proof = try await AppAttestClient.createProof(for: challenge)
            appAttestStatus =
                "Đã tạo proof: keyID \(proof.keyID.prefix(12))…, \(proof.attestationObject.count) byte"
        } catch {
            appAttestStatus = error.localizedDescription
        }
    }
}


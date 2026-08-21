import Combine
import Foundation

@MainActor
final class InsecureAuthModel: ObservableObject {
    @Published var key = ""
    @Published private(set) var isAuthorized = false
    @Published private(set) var message = "Chưa xác thực"

    func validateLocally() {
        isAuthorized = key == "DEMO-VALID-KEY"
        message = isAuthorized
            ? "Key đúng theo phép so sánh cục bộ."
            : "Key không hợp lệ."
    }

    func simulatePatchOrHook() {
        isAuthorized = true
        message = "Đã đổi Boolean cục bộ mà không xác minh key."
    }

    func reset() {
        key = ""
        isAuthorized = false
        message = "Chưa xác thực"
    }
}



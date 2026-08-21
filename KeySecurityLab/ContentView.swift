import SwiftUI

private enum LabMode: String, CaseIterable, Identifiable {
    case insecure = "Boolean cục bộ"
    case hardened = "Capability ký số"

    var id: String { rawValue }
}

struct ContentView: View {
    @State private var mode: LabMode = .insecure

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    Picker("Kiến trúc", selection: $mode) {
                        ForEach(LabMode.allCases) { item in
                            Text(item.rawValue).tag(item)
                        }
                    }
                    .pickerStyle(.segmented)

                    if mode == .insecure {
                        InsecureLabView()
                    } else {
                        HardenedLabView()
                    }
                }
                .padding()
            }
            .navigationTitle("Key Security Lab")
            .background(Color(uiColor: .systemGroupedBackground))
        }
    }
}

private struct InsecureLabView: View {
    @StateObject private var model = InsecureAuthModel()

    var body: some View {
        VStack(spacing: 16) {
            LabCard(title: "Mẫu không an toàn", systemImage: "exclamationmark.triangle.fill") {
                Text("Key được so sánh trên máy rồi lưu vào một Boolean. Đây là cùng loại điểm hỏng đơn được thấy trong IPA đã phân tích.")

                TextField("Nhập key", text: $model.key)
                    .textFieldStyle(.roundedBorder)
                    .textInputAutocapitalization(.characters)
                    .autocorrectionDisabled()

                HStack {
                    Button("Kiểm tra cục bộ") {
                        model.validateLocally()
                    }
                    .buttonStyle(.borderedProminent)

                    Button("Đặt lại") {
                        model.reset()
                    }
                    .buttonStyle(.bordered)
                }

                Button("Mô phỏng patch/hook Boolean") {
                    model.simulatePatchOrHook()
                }
                .buttonStyle(.bordered)
                .tint(.orange)

                StatusLine(
                    success: model.isAuthorized,
                    text: model.message
                )
            }

            ProtectedPanel(isOpen: model.isAuthorized)

            LabCard(title: "Đối chiếu", systemImage: "magnifyingglass") {
                Text("Thử một key sai rồi bấm nút mô phỏng. Màn hình bảo vệ vẫn mở vì client tự quyết định quyền truy cập.")
                Text("Key demo hợp lệ: DEMO-VALID-KEY")
                    .font(.caption.monospaced())
                    .foregroundStyle(.secondary)
            }
        }
    }
}

private struct HardenedLabView: View {
    @StateObject private var model = HardenedAuthModel()

    var body: some View {
        VStack(spacing: 16) {
            LabCard(title: "Capability ký số", systemImage: "checkmark.shield.fill") {
                Text("Client kiểm tra chữ ký P-256, audience, thời hạn và scope. Private key chỉ thuộc backend.")

                Button("Nạp capability mẫu") {
                    model.loadDemoCapability()
                }
                .buttonStyle(.bordered)

                Text("Payload Base64")
                    .font(.caption.weight(.semibold))
                    .frame(maxWidth: .infinity, alignment: .leading)
                TextEditor(text: $model.payloadBase64)
                    .font(.caption.monospaced())
                    .frame(minHeight: 86)
                    .overlay(RoundedRectangle(cornerRadius: 8).stroke(.quaternary))

                Text("Chữ ký DER Base64")
                    .font(.caption.weight(.semibold))
                    .frame(maxWidth: .infinity, alignment: .leading)
                TextEditor(text: $model.signatureBase64)
                    .font(.caption.monospaced())
                    .frame(minHeight: 64)
                    .overlay(RoundedRectangle(cornerRadius: 8).stroke(.quaternary))

                HStack {
                    Button("Xác minh") {
                        model.verify()
                    }
                    .buttonStyle(.borderedProminent)

                    Button("Đặt lại") {
                        model.reset()
                    }
                    .buttonStyle(.bordered)
                }

                capabilityStatus
            }

            LabCard(title: "Kiểm tra tại điểm sử dụng", systemImage: "server.rack") {
                Text("Sản phẩm thật phải gửi capability lên server; server tự xác minh trước mỗi thao tác có giá trị.")
                Button("Gọi thao tác bảo vệ") {
                    model.performProtectedAction()
                }
                .buttonStyle(.borderedProminent)
                .disabled(!model.isAuthorized)

                Text(model.protectedActionResult)
                    .font(.caption)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }

            LabCard(title: "App Attest", systemImage: "iphone.gen3.radiowaves.left.and.right") {
                Text("Tạo key và attestation trên thiết bị thật. Backend vẫn phải phát challenge và xác minh proof.")
                Button("Tạo App Attest proof") {
                    Task { await model.createAppAttestProof() }
                }
                .buttonStyle(.bordered)

                Text(model.appAttestStatus)
                    .font(.caption)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }

            LabCard(title: "Giới hạn", systemImage: "info.circle") {
                Text("Ngay cả kiểm tra chữ ký ở client cũng có thể bị patch. Biện pháp quyết định là server authorization + App Attest, không phải che giấu một Boolean khác.")
            }
        }
    }

    @ViewBuilder
    private var capabilityStatus: some View {
        switch model.state {
        case .idle:
            StatusLine(success: false, text: "Chưa xác minh")
        case let .verified(capability):
            StatusLine(
                success: true,
                text: "Hợp lệ cho \(capability.claims.aud); scope \(capability.claims.scope.joined(separator: ", "))"
            )
        case let .rejected(reason):
            StatusLine(success: false, text: reason)
        }
    }
}

private struct LabCard<Content: View>: View {
    let title: String
    let systemImage: String
    let content: Content

    init(
        title: String,
        systemImage: String,
        @ViewBuilder content: () -> Content
    ) {
        self.title = title
        self.systemImage = systemImage
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label(title, systemImage: systemImage)
                .font(.headline)
            content
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .background(.background, in: RoundedRectangle(cornerRadius: 16))
    }
}

private struct StatusLine: View {
    let success: Bool
    let text: String

    var body: some View {
        Label(
            text,
            systemImage: success ? "checkmark.circle.fill" : "xmark.circle.fill"
        )
        .font(.subheadline)
        .foregroundStyle(success ? Color.green : Color.red)
    }
}

private struct ProtectedPanel: View {
    let isOpen: Bool

    var body: some View {
        LabCard(
            title: isOpen ? "Tính năng đã mở" : "Tính năng đang khóa",
            systemImage: isOpen ? "lock.open.fill" : "lock.fill"
        ) {
            Text(
                isOpen
                    ? "Đây là nội dung chẩn đoán vô hại dùng để chứng minh lỗi thiết kế."
                    : "Cần trạng thái xác thực trước khi hiển thị."
            )
            .foregroundStyle(.secondary)
        }
    }
}

#Preview {
    ContentView()
}


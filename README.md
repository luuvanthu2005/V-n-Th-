# KeySecurityLab

Project iOS SwiftUI dùng để đối chiếu hai kiến trúc xác thực:

1. **Local Boolean — không an toàn:** key được so sánh trên máy và một biến `isAuthorized` mở tính năng. Nút “Mô phỏng patch/hook” cho thấy trạng thái này có thể bị đổi mà không cần key.
2. **Signed capability — cải tiến:** client chỉ chấp nhận capability có chữ ký P-256, đúng audience, còn hạn và có scope phù hợp. Project cũng có mẫu gọi App Attest.

Project không chứa mã, tài nguyên hoặc binary từ DSGames và không có chức năng can thiệp trò chơi.

## Chạy bằng Xcode

Yêu cầu: macOS, Xcode 15 trở lên.

1. Mở `KeySecurityLab.xcodeproj`.
2. Chọn target **KeySecurityLab** → **Signing & Capabilities**.
3. Chọn Apple Developer Team của bạn và đổi Bundle Identifier nếu cần.
4. Để thử App Attest trên thiết bị thật, bật capability **App Attest** cho App ID tương ứng. Simulator thường báo không hỗ trợ.
5. Chạy app hoặc chọn **Product → Archive** để tạo archive.
6. Trong Organizer chọn **Distribute App → Development/Ad Hoc** để xuất IPA thử nghiệm.

Capability mẫu có audience `com.example.KeySecurityLab`. Nếu đổi Bundle Identifier,
việc xác minh mẫu sẽ thất bại với “Capability được cấp cho ứng dụng khác” — đây là
hành vi mong đợi. Khi tích hợp thật, backend phải phát capability mới cho Bundle ID
của bản đã ký.

## Tạo unsigned IPA để tự ký

Trên macOS có Xcode, mở Terminal tại thư mục project và chạy:

```zsh
zsh build-unsigned-ipa.sh
```

Kết quả là `KeySecurityLab-unsigned.ipa` ngay trong thư mục project. Script build
cho thiết bị iOS với `CODE_SIGNING_ALLOWED=NO`; không chèn certificate, private key
hoặc provisioning profile. Sau đó bạn có thể ký IPA bằng Apple Developer identity
và provisioning profile của mình.

Khi ký, Bundle Identifier, App ID và entitlement App Attest phải khớp. Nếu công cụ
ký của bạn không hỗ trợ App Attest, tạm bỏ entitlement đó để cài bản UI demo; phần
App Attest khi ấy sẽ báo không khả dụng.

## Không có máy Mac: build bằng GitHub Actions

Project đã có workflow `.github/workflows/build-unsigned-ipa.yml` dùng máy macOS
của GitHub để tạo IPA:

1. Tạo một repository GitHub mới.
2. Giải nén gói và đưa **toàn bộ nội dung bên trong thư mục `KeySecurityLab`** lên
   thư mục gốc của repository. Phải giữ nguyên thư mục ẩn `.github/workflows`.
3. Mở tab **Actions** → chọn **Build unsigned iOS IPA**.
4. Bấm **Run workflow** và chờ job hoàn tất.
5. Ở cuối trang workflow run, tải artifact **KeySecurityLab-unsigned-ipa**.
6. Giải nén artifact để lấy `KeySecurityLab-unsigned.ipa`, rồi tự ký.

Workflow không cần certificate, provisioning profile hoặc GitHub secret. Artifact
được giữ 7 ngày. Repository công khai làm lộ source project mẫu; repository riêng
tư giữ source kín nhưng sử dụng hạn mức/phí GitHub-hosted runner của tài khoản.

Workflow cũng tự chạy khi có commit mới trên bất kỳ nhánh nào, nên lần tải project
đầu tiên lên repository sẽ bắt đầu build mà không cần bấm **Run workflow**.

## Dữ liệu demo

Nút “Nạp capability mẫu” nạp một payload cùng chữ ký hợp lệ đã tạo offline. Public key nằm trong app; private key không được đưa vào project.

Capability demo có hạn dài để project tiếp tục chạy khi mở sau này. Trong hệ thống thật, server nên phát token chỉ có hiệu lực 2–5 phút, kèm nonce một lần, App Attest assertion, device/app-instance, audience và counter chống replay.

## Điều quan trọng cần đối chiếu

- Chữ ký ở client chỉ chống giả mạo dữ liệu; binary vẫn có thể bị patch.
- Hành động có giá trị phải được server kiểm tra lại capability. Không dựa vào việc UI đang hiển thị màn hình “đã mở khóa”.
- Không nhúng shared secret/private key trong IPA.
- App Attest cần challenge do server phát và server phải xác minh attestation/assertion.


# Product

<!-- impeccable:product-schema 1 -->

## Platform

adaptive

## Users

- **Người dùng chính:** Các cặp đôi trẻ tại Việt Nam (độ tuổi 18–26, Gen Z và Millennials trẻ), thường xuyên sử dụng điện thoại cả ban ngày (xem kỉ niệm, nhắc lịch hẹn, check-in) lẫn ban đêm (nhắn tin, gọi video trước khi ngủ).
- **Nhu cầu cốt lõi:** Muốn một không gian riêng tư tuyệt đối chỉ có 2 người — tách biệt khỏi mạng xã hội ồn ào — để lưu giữ hành trình yêu, trò chuyện an toàn, gọi điện liền mạch và cảm thấy gần gũi nhau mỗi ngày.

## Product Purpose

**LoveSync** là ứng dụng di động kết nối riêng tư dành riêng cho cặp đôi. Ứng dụng gom toàn bộ điểm chạm cảm xúc hằng ngày của hai người vào một nơi duy nhất: đếm ngày yêu, nhắn tin mã hóa đầu cuối (E2EE), gọi thoại/video độ trễ thấp (LiveKit), lưu trữ album kỉ niệm, nhắc lịch ngày quan trọng và chia sẻ vị trí trực tiếp.

Thành công của sản phẩm là khi người dùng trẻ mở app mỗi ngày một cách tự nhiên vì cảm giác ấm áp, gần gũi, mượt mà và muốn khoe giao diện đếm ngày yêu / kỉ niệm với nửa kia.

## Positioning

Khác với ứng dụng nhắn tin đại trà (Zalo, Messenger) vốn nhiều thông báo và công việc, hoặc các app đếm ngày yêu đơn thuần thiếu tính tương tác thời gian thực, **LoveSync** kết hợp **không gian cảm xúc đậm tính cá nhân hóa** với **hạ tầng giao tiếp riêng tư cấp độ cao** (E2EE messaging + LiveKit audio/video call + Live Location Map).

## Operating Context

- **Môi trường sử dụng:** Điện thoại Android và iOS (thao tác một tay là chủ yếu), chuyển đổi thường xuyên giữa ban ngày (ngoài trời, cần tương phản tốt) và ban đêm trong phòng tối (cần Dark Mode dịu mắt khi chat và gọi video).
- **Ngôn ngữ chính:** Tiếng Việt (`vi_VN`), có hỗ trợ tiếng Anh (`en`).
- **Trạng thái người dùng:** Hai trạng thái rõ rệt trong app shell:
  1. **Chưa ghép đôi (`isCouple == false`):** Chỉ hiển thị Trang Chủ (ghép đôi bằng mã/QR, xem lời mời) và Cá Nhân.
  2. **Đã ghép đôi (`isCouple == true`):** Mở khóa đầy đủ 4 tab chính (`Trang Chủ`, `Kỉ Niệm`, `Lịch`, `Cá Nhân`) + lối vào nhanh `Chat` (E2EE), `Call` (LiveKit overlay toàn cục) và `Vị trí trực tiếp`.

## Capabilities and Constraints

- **Tính năng đã có trong codebase:**
  - Xác thực: Email/Password, Google Sign-In, Quên mật khẩu qua OTP (`lib/features/auth`).
  - Ghép đôi: Tạo mã QR, quét QR, gửi/nhận lời mời, thông tin nửa kia (`lib/features/couple`).
  - Nhắn tin & E2EE: Chat thời gian thực qua Socket.IO, đính kèm ảnh/video, mã hóa đầu cuối (`lib/features/message`, `lib/features/e2ee`).
  - Cuộc gọi: Audio/Video call qua LiveKit với `CallOverlay` toàn cục (`lib/features/call`).
  - Kỉ niệm: Danh sách và tạo mới album/kỉ niệm kèm ảnh (`lib/features/memory`).
  - Lịch sự kiện: Quản lý lịch hẹn, ngày kỉ niệm (`lib/features/calendar`).
  - Chia sẻ vị trí: Bản đồ trực tiếp & gửi snapshot vị trí (`lib/features/location`).
  - Hồ sơ & Thông báo: Quản lý tài khoản, đăng ký FCM push (`lib/features/user`).
- **Ràng buộc kỹ thuật bắt buộc bảo toàn:**
  - Kiến trúc Flutter Clean Architecture theo feature + `go_router` + `provider` + `dio`.
  - Tái thiết kế UI không được làm hỏng luồng E2EE, token refresh interceptor, LiveKit call state hoặc FCM background handler.

## Brand Commitments

- **Tên thương hiệu:** `LoveSync` (hiển thị thống nhất `LoveSync`, thay thế tên mẫu `Flutter Demo` hiện có ở `main.dart`).
- **Tài sản hiện có:** Logo ứng dụng tại `assets/logo.png` (dùng làm nguồn cho launcher icon).
- **Giọng điệu (Voice & Tone):** Ấm áp, gần gũi, tự nhiên bằng tiếng Việt hiện đại cho người trẻ — không cứng nhắc kiểu hành chính, không sến súa hay quá trẻ con.

## Evidence on Hand

- Logo gốc: `assets/logo.png`.
- Toàn bộ mã nguồn màn hình hiện tại trong `lib/features/*/presentation/` và `lib/shared/widgets/couple_shell_scaffold.dart`.
- **Không bịa đặt:** Chưa có ảnh thật của cặp đôi mẫu hay số liệu người dùng thực tế — khi thiết kế trạng thái rỗng (empty state) hoặc demo, sử dụng placeholder trung tính rõ ràng hoặc gợi ý chụp/tải ảnh kỉ niệm đầu tiên.

## Product Principles

1. **Cảm xúc trước, công cụ sau:** Mỗi lần mở app phải mang lại cảm giác kết nối với nửa kia (đếm ngày yêu, trạng thái, kỉ niệm gần nhất), không giống một công cụ quản lý khô khan.
2. **Riêng tư nhưng không lạnh lẽo:** Bảo mật E2EE và chia sẻ vị trí phải tạo cảm giác an tâm, tinh tế, dễ hiểu mà không phô bày thuật ngữ kỹ thuật rườm rà.
3. **Thoải mái cả ngày lẫn đêm:** Mượt mà dưới ánh sáng ban ngày và dịu mắt cho các buổi chat/call khuya.
4. **Thao tác một tay tự nhiên:** Các hành động chính (nhắn tin, gọi nhanh, thêm kỉ niệm, chuyển tab) nằm trong tầm ngón cái và phản hồi tức thì.

## Accessibility & Inclusion

- Tương thích tốt với dấu tiếng Việt ở mọi kích thước chữ (không mất dấu mũ/dấu nặng ở `lineHeight` chặt).
- Độ tương phản chữ tối thiểu WCAG AA (`4.5:1` cho chữ thường, `3:1` cho chữ lớn/icon quan trọng) trên cả Light Mode và Dark Mode.
- Kích thước vùng chạm tối thiểu `48×48dp` (Android) / `44×44pt` (iOS) và tôn trọng chế độ giảm chuyển động (`MediaQuery.disableAnimationsOf(context)`).

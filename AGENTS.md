# AGENTS.md — LoveSync-Mobile (Flutter App)

Hướng dẫn làm việc dành cho AI coding agents trong repository `LoveSync-Mobile`.

---

## 1. Tổng quan Kiến trúc & Tech Stack

- **Framework:** Flutter (Dart SDK `^3.10.1`), hỗ trợ Android & iOS (ưu tiên cảm giác native `adaptive`), ngôn ngữ chính `vi_VN` (có hỗ trợ `en`).
- **Routing:** `go_router` (`lib/app_router.dart`, `lib/app_routes.dart`) với `StatefulShellRoute` tại `lib/shared/widgets/couple_shell_scaffold.dart`.
- **State Management & Networking:** `provider`, `dio` (`lib/core/network/dio_client.dart` có interceptor refresh token), `socket_io_client`.
- **Tính năng & SDK chính:**
  - `auth`: Đăng nhập Email/Password, Google Sign-In (`google_sign_in`), OTP quên mật khẩu.
  - `couple`: Ghép đôi qua mã/QR (`qr_flutter`, `mobile_scanner`), lời mời ghép đôi, đếm ngày yêu.
  - `message` & `e2ee`: Chat thời gian thực + mã hóa đầu cuối (`pointycastle`, `flutter_secure_storage`).
  - `call`: Cuộc gọi thoại & video (`livekit_client`) + `CallOverlay` toàn cục.
  - `memory`: Album kỉ niệm, ảnh/video (`image_picker`, `image_cropper`, `camera`, `video_player`).
  - `calendar`: Lịch sự kiện, ngày kỉ niệm (`intl`).
  - `location`: Chia sẻ vị trí trực tiếp & snapshot bản đồ (`flutter_map`, `geolocator`, `latlong2`).
  - `user`: Hồ sơ cá nhân, quản lý thiết bị FCM (`firebase_messaging`).

### Cấu trúc Thư mục (Feature-First Clean Architecture)
```text
lib/
├── core/               # constants, network (DioClient), storage, theme (khi triển khai DESIGN.md)
├── features/<domain>/  # data (datasources, models, repositories) / domain (entities, repositories, usecases) / presentation (pages, providers, widgets)
├── providers/          # Global providers (AuthProvider, ...)
├── shared/             # Shared upload & widgets (CoupleShellScaffold, ...)
├── app_router.dart
├── app_routes.dart
└── main.dart
```

---

## 2. Lệnh Kiểm tra & Phát triển

```powershell
flutter pub get      # Cài đặt packages theo pubspec.lock
flutter analyze      # Kiểm tra static analysis & lints (analysis_options.yaml)
flutter test         # Chạy unit & widget tests
flutter run          # Chạy ứng dụng trên thiết bị / emulator
```

---

## 3. Tài liệu Sản phẩm & Thiết kế Bắt buộc Đọc (UI/UX)

Trước bất kỳ tác vụ thiết kế, tái thiết kế hoặc chỉnh sửa giao diện nào, **bắt buộc đọc**:
1. **[PRODUCT.md](./PRODUCT.md)**: Ngữ cảnh sản phẩm, chân dung người dùng (cặp đôi trẻ Gen Z), mục tiêu và ràng buộc bất biến.
2. **[DESIGN.md](./DESIGN.md)**: Hệ thống thiết kế **Warm Romantic Bento** (Light Warm Cream + Dark Cozy Plum-Charcoal, typography `Be Vietnam Pro` + `Plus Jakarta Sans`, tokens, component rules và quy trình phối hợp 2 skill).

### Quy tắc Cứng về UI Flutter
- **Không hardcode màu & `TextStyle` thô** (`Colors.pink`, `Color(0xFF1A1C1D)`, `TextStyle(fontSize: 16)`) trong widget mới/được tái thiết kế — luôn đọc từ `Theme.of(context).colorScheme`, `Theme.of(context).textTheme` hoặc `ThemeExtension` tokens định nghĩa theo `DESIGN.md`.
- **Hỗ trợ cả Light & Dark Mode:** `MaterialApp.router` phải cung cấp `theme`, `darkTheme` và `themeMode`.
- **Hiển thị tiếng Việt chuẩn:** Đảm bảo không cắt dấu tiếng Việt (`lineHeight` đủ thoáng, test với chuỗi tiếng Việt dài trên màn hình nhỏ 360–390dp).
- **Touch Target & Accessibility:** Nút bấm tương tác tối thiểu `48×48dp` (Android) / `44×44pt` (iOS), độ tương phản chữ thường tối thiểu `4.5:1`, tôn trọng `MediaQuery.disableAnimationsOf(context)`.

---

## 4. Chiến lược Phối hợp 2 Skill UI/UX (`ui-ux-pro-max` + `impeccable`)

Thư mục `.agents/skills/` chứa 2 skill bổ trợ lẫn nhau — **không dùng chồng chéo mà phân vai rõ ràng theo 4 pha**:

| Pha | Skill phụ trách | Vai trò & Lệnh cụ thể |
| :--- | :--- | :--- |
| **Pha 1 — Nạp ngữ cảnh & Định hướng** | `impeccable` | Chạy `.agents/skills/impeccable/scripts/impeccable.cmd context --target <file>` (Windows) để đọc `PRODUCT.md`, `DESIGN.md` và hướng dẫn native iOS/Android. Nếu thiết kế màn hình mới hoặc redesign lớn, dùng lệnh `shape` / `new-work`. |
| **Pha 2 — Tra cứu kỹ thuật & Rào chắn UX** | `ui-ux-pro-max` | Tra cứu best practices cụ thể cho Flutter và UX patterns bằng `python .agents/skills/ui-ux-pro-max/scripts/search.py "<query>" --stack flutter` hoặc `--domain ux` (VD: touch target, dark mode contrast, bottom nav, animation, empty state). **Không** để output `--design-system` ghi đè bản sắc trong `DESIGN.md`. |
| **Pha 3 — Triển khai Code UI** | `impeccable` | Đọc `.agents/skills/impeccable/reference/craft-floor.md` ngay trước khi sửa code UI để tránh các anti-pattern thẩm mỹ. Triển khai bằng Flutter tokens từ `DESIGN.md`. |
| **Pha 4 — Đánh giá & Hoàn thiện** | `impeccable` + `ui-ux-pro-max` | Dùng `impeccable` (`critique`, `audit` bản native, `polish`, `animate`, `delight`, `harden`) để rà soát độ tinh xảo, trạng thái lỗi/rỗng và vi tương tác; đối chiếu checklist ưu tiên 1→10 của `ui-ux-pro-max` trước khi bàn giao. |

> **Nguyên tắc phân xử xung đột:** `PRODUCT.md` và `DESIGN.md` luôn là **nguồn sự thật cao nhất (Source of Truth)**. Nếu gợi ý tự động từ `ui-ux-pro-max` mâu thuẫn với phong cách **Warm Romantic Bento** (VD: gợi ý font đám cưới hoặc nền trắng lạnh), giữ nguyên quyết định trong `DESIGN.md`.

---

## 5. Quy tắc Kiến trúc Code Flutter

1. **Giữ đúng Clean Architecture:** Không gọi `Dio` trực tiếp từ `Widget` hoặc `Page`; đi qua `UseCase` → `Repository` → `Datasource`.
2. **Bảo toàn luồng nhạy cảm:** Không tự ý sửa logic mã hóa E2EE (`features/e2ee`), token refresh (`dio_client.dart`), LiveKit signaling (`features/call`) hoặc FCM background handler (`main.dart`) khi đang thực hiện tác vụ tái thiết kế giao diện.
3. **Kiểm chứng sau khi sửa:** Luôn chạy `flutter analyze` và `flutter test` liên quan trước khi kết thúc tác vụ.

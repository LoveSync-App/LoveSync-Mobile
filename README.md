# LoveSync Mobile (V2.0)

[![LoveSync-Mobile CI/CD](https://github.com/LoveSync-App/LoveSync-Mobile/actions/workflows/ci-cd.yml/badge.svg)](https://github.com/LoveSync-App/LoveSync-Mobile/actions/workflows/ci-cd.yml)
[![License: MIT](https://img.shields.io/badge/License-MIT-ec3b76.svg)](./LICENSE)
[![Flutter](https://img.shields.io/badge/Flutter-Dart%203.10+-02569B.svg)](https://flutter.dev/)

Ứng dụng di động Flutter cho **LoveSync V2** — thiết kế theo ngôn ngữ **Warm Romantic Bento** (*Blush Pink* Light Mode & *Berry Plum* Dark Mode), đồng hành từ bước **Tìm bạn hợp gu cùng AI** đến không gian riêng tư **Cặp đôi chính thức**.

---

## Tính năng chính

- **Giao diện V2 Warm Romantic Bento (`Light / Dark / System`):**
  - Bộ nhận diện logo Soft 3D Frosted Glass mới, phông chữ `Plus Jakarta Sans` + `Be Vietnam Pro`, thanh điều hướng nổi Floating Pill có hiệu ứng trượt & phản hồi rung nhẹ.
- **Đăng ký & Xác thực an toàn:**
  - Đăng ký 2 bước có **xác thực Email OTP** (`Pinput` 6 số + đếm ngược 60s), đăng nhập Google/Firebase, quên mật khẩu 3 bước OTP và lưu token bảo mật qua `FlutterSecureStorage`.
- **Tìm bạn hợp gu cùng AI (Single Discovery — 3-tab Shell):**
  - Khi chưa ghép đôi, thanh điều hướng có 3 tab cân đối: **Trang Chủ (QR)** | **Tìm Bạn** | **Cá Nhân** (tự động ẩn khi lên Couple chính thức).
  - **Lazy Onboarding 4 bước:** Thông tin + GPS/Tỉnh thành → Ảnh (MinIO) & Bio → Sở thích → 6 câu hỏi Quiz tính cách → hiện **AI Vibe Persona**.
  - **Swipe Card Stack:** Quẹt trái/phải mượt mà kèm badge **`% Hợp gu`**, lý do hợp nhau từ AI, bộ lọc Giới tính/Độ tuổi/Khoảng cách, mục **"Ai đã thích bạn"** và popup **"Hai bạn đã hợp gu!"**.
  - **Match Chat Realtime & Chính thức ghép đôi:** Nhắn tin Socket.IO, **3 chip AI Icebreakers** mở lời 1 chạm, gửi ảnh và nút **"Chính thức ghép đôi"** mở ngay không gian Couple Space.
- **Không gian Cặp đôi (Couple Space):**
  - Đếm ngày yêu & cột mốc, **Album Kỉ niệm** dạng Bento/Masonry Grid 2 cột + Feed + Fullscreen Lightbox, và **Lịch sự kiện** nhắc hẹn.
  - **Chat Realtime mã hóa đầu cuối (E2EE):** Giải mã RSA-2048 + AES-256-GCM trên `Isolate.run`, đồng thời **giải mã cục bộ ngay trên thiết bị** khi app ở nền để hiển thị nội dung tin nhắn trên Notification (`flutter_local_notifications`).
  - **Gọi thoại & Video Call (`LiveKit`):** Tích hợp **`flutter_callkit_incoming`** đổ chuông native Nghe/Từ chối kể cả khi tắt màn hình, kèm giao diện `CallOverlay` Frosted Glass.
  - **Chia sẻ vị trí trực tiếp & Chỉ đường:** Bản đồ `flutter_map` + vẽ lộ trình trực tiếp qua **OSRM** (xe máy/ô tô & đi bộ) + 1 chạm mở **Google Maps**.

---

## Kiến trúc & Luồng hoạt động

### 1. Kiến trúc tổng quan

```mermaid
flowchart LR
    App["LoveSync Mobile (Flutter)"] -->|"REST API & Socket.IO"| BE["LoveSync Backend (NestJS :8080)"]

    BE --> Mongo[("MongoDB 7 (Database)")]
    BE --> Redis[("Redis 7 (Cache & OTP)")]
    BE --> MinIO[("MinIO S3 (Media)")]
    BE --> AI["OpenAI-Compatible AI"]
    BE --> LiveKit["LiveKit Cloud (WebRTC)"]
    BE --> FCM["Firebase FCM & SMTP"]
```

### 2. Hành trình người dùng (Từ làm quen đến cặp đôi)

```mermaid
flowchart LR
    Reg["Đăng ký & Xác thực Email"] --> Quiz["Tạo hồ sơ & Trắc nghiệm tính cách"]
    Quiz --> Swipe["Lướt thẻ & Xem độ hợp gu từ AI"]
    Swipe --> Match["Trò chuyện cùng gợi ý mở lời AI"]
    Match -->|"Đồng ý hẹn hò"| Couple["Không gian Cặp đôi (Nhắn tin, Gọi video, Album, Bản đồ)"]
```

### 3. Cơ chế Nhắn tin bảo mật & Gọi điện khi tắt màn hình

```mermaid
sequenceDiagram
    participant A as Người gửi
    participant BE as Máy chủ LoveSync
    participant FCM as Dịch vụ thông báo
    participant B as Người nhận

    Note over A,B: Nhắn tin riêng tư (Mã hóa đầu cuối)
    A->>BE: Gửi tin nhắn đã được khóa bảo mật
    BE->>FCM: Gửi tín hiệu đánh thức khi người nhận tắt app
    FCM->>B: Mở khóa tin nhắn ngay trên máy & hiện thông báo

    Note over A,B: Gọi thoại & Video (Đổ chuông khi khóa máy)
    A->>BE: Bắt đầu cuộc gọi & tạo phòng gọi
    BE->>FCM: Gửi tín hiệu cuộc gọi đến
    FCM->>B: Hiện màn hình đổ chuông như cuộc gọi thường
    B-->>A: Bấm nghe & kết nối trực tiếp hai chiều
```

### 4. Quy trình kiểm tra & phát hành tự động (CI/CD)

```mermaid
flowchart LR
    Push["Đẩy mã nguồn mới"] --> CI["Tự động kiểm tra lỗi & chạy test"]
    CI -->|"Khi cập nhật bản mới"| APK["Tự động đóng gói file cài đặt Android (.apk)"]
    APK --> Release["Tự động đăng tải lên mục Releases"]
```

---

## Công nghệ sử dụng

- **Framework:** Flutter (Dart SDK `^3.10.1`), `go_router`, `provider`, `dio`, `flutter_dotenv`
- **Realtime & Media:** `socket_io_client`, `livekit_client`, `flutter_callkit_incoming`, `flutter_local_notifications`, `camera`, `image_picker`, `video_player`
- **Bảo mật & Bản đồ:** `pointycastle` (E2EE), `flutter_secure_storage`, `flutter_map`, `geolocator`, `url_launcher`
- **Firebase:** `firebase_core`, `firebase_auth`, `firebase_messaging`, `google_sign_in`

---

## Cài đặt & Chạy Local

### 1. Cấu hình biến môi trường (`.env`)

```bash
cp .env.example .env
```

Chỉnh `API_BASE_URL` trong `.env` (mặc định trên máy ảo Android là `http://10.0.2.2:8080/api`, hoặc IP LAN/domain server của bạn).

### 2. Chạy ứng dụng & Kiểm thử

```bash
flutter pub get
flutter run

# Phân tích mã nguồn & chạy unit tests
flutter analyze --no-pub
flutter test
```

### 3. Tải bản dựng APK tự động (GitHub Releases)

Mỗi khi merge vào `develop` (Pre-release) hoặc `master` (Official Release), workflow [.github/workflows/ci-cd.yml](.github/workflows/ci-cd.yml) sẽ tự động chạy `flutter analyze`, `flutter test`, build Universal APK (`LoveSync-<tag>.apk`) và đính kèm trực tiếp tại mục **Releases** của repository.

---

## Cấu trúc thư mục

```text
lib/
  core/       Cấu hình API (.env), DioClient, Theme V2, SecureStorage, Background FCM/CallKit
  features/   auth, couple, discovery, message, call, memory, calendar, location, e2ee, user
  providers/  AuthProvider, ThemeProvider
  shared/     CoupleShellScaffold (3-tab Single / 4-tab Couple) và widget dùng chung
.github/      GitHub Actions CI/CD (Analyze, Test, Build APK & GitHub Release)
```

---

## License

Dự án được phát hành theo giấy phép [MIT License](./LICENSE).

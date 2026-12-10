---
name: LoveSync Mobile
description: Warm Romantic Bento design system for young Vietnamese couples — Light Warm Cream & Dark Cozy Plum-Charcoal
colors:
  primary-rose: "#EC3B76"
  primary-rose-deep: "#C5225A"
  primary-rose-soft: "#FFDCE8"
  secondary-peach: "#FF75A6"
  secondary-peach-soft: "#FFE8F1"
  light-bg: "#FFF5F8"
  light-surface: "#FFFFFF"
  light-surface-warm: "#FFEBF1"
  light-border: "#F8D5E1"
  light-ink: "#24131B"
  light-ink-muted: "#7A5667"
  dark-bg: "#170F16"
  dark-surface: "#231722"
  dark-surface-elevated: "#2F1F2E"
  dark-border: "#452C42"
  dark-ink: "#FDF3F7"
  dark-ink-muted: "#C4A0B3"
  dark-primary-rose: "#FF6B9E"
  success-sage: "#2EAD74"
  warning-amber: "#F59E0B"
  danger-crimson: "#DC2626"
typography:
  display:
    fontFamily: "Plus Jakarta Sans, Be Vietnam Pro, sans-serif"
    fontSize: "2.25rem"
    fontWeight: 800
    lineHeight: 1.15
    letterSpacing: "-0.02em"
  headline:
    fontFamily: "Plus Jakarta Sans, Be Vietnam Pro, sans-serif"
    fontSize: "1.5rem"
    fontWeight: 700
    lineHeight: 1.25
    letterSpacing: "-0.015em"
  title:
    fontFamily: "Be Vietnam Pro, Plus Jakarta Sans, sans-serif"
    fontSize: "1.125rem"
    fontWeight: 600
    lineHeight: 1.35
    letterSpacing: "-0.01em"
  body:
    fontFamily: "Be Vietnam Pro, sans-serif"
    fontSize: "0.9375rem"
    fontWeight: 400
    lineHeight: 1.55
    letterSpacing: "0em"
  label:
    fontFamily: "Be Vietnam Pro, sans-serif"
    fontSize: "0.75rem"
    fontWeight: 600
    lineHeight: 1.3
    letterSpacing: "0.02em"
rounded:
  xs: "8px"
  sm: "12px"
  md: "16px"
  lg: "20px"
  xl: "24px"
  pill: "999px"
spacing:
  xs: "4px"
  sm: "8px"
  md: "16px"
  lg: "24px"
  xl: "32px"
  2xl: "48px"
components:
  button-primary:
    backgroundColor: "{colors.primary-rose}"
    textColor: "{colors.light-surface}"
    typography: "{typography.title}"
    rounded: "{rounded.pill}"
    padding: "14px 24px"
    height: "52px"
  button-secondary:
    backgroundColor: "{colors.primary-rose-soft}"
    textColor: "{colors.primary-rose-deep}"
    typography: "{typography.title}"
    rounded: "{rounded.pill}"
    padding: "14px 24px"
    height: "52px"
  card-bento:
    backgroundColor: "{colors.light-surface}"
    textColor: "{colors.light-ink}"
    rounded: "{rounded.xl}"
    padding: "20px"
  card-bento-dark:
    backgroundColor: "{colors.dark-surface}"
    textColor: "{colors.dark-ink}"
    rounded: "{rounded.xl}"
    padding: "20px"
  input-field:
    backgroundColor: "{colors.light-surface-warm}"
    textColor: "{colors.light-ink}"
    rounded: "{rounded.md}"
    padding: "14px 16px"
    height: "52px"
  nav-pill:
    backgroundColor: "{colors.light-surface}"
    textColor: "{colors.primary-rose}"
    rounded: "{rounded.pill}"
    height: "68px"
---

## Overview

**LoveSync Mobile** đang chuyển mình từ giao diện Material mặc định (`ThemeData(primarySwatch: Colors.blue)` + màu hồng hardcode rải rác) sang hệ thống thiết kế **Warm Romantic Bento** dành riêng cho các cặp đôi trẻ Việt Nam (Gen Z, 18–26 tuổi).

- **Cảm hứng thị giác:** Kết hợp sự gần gũi, giàu cảm xúc của **Locket** & **Apple Journal** với độ tinh tế, ấm áp của thẩm mỹ Hàn Quốc hiện đại (**Warm Romantic Bento**).
- **Mục tiêu cảm xúc:** Mở app ra thấy ấm áp, riêng tư, hiện đại và "có gu" — không bị sến kiểu thiệp cưới, cũng không bị lạnh lẽo như ứng dụng doanh nghiệp.
- **Chế độ bề mặt (Impeccable Mode):** Chủ yếu là **Operate** (tác vụ hằng ngày: chat, gọi, xem lịch, bản đồ) pha lẫn điểm nhấn **Experience** ở các bề mặt cảm xúc (Hero đếm ngày yêu, Album kỉ niệm Polaroid).

---

## Colors

Hệ màu sử dụng nền ấm có sắc độ tinh tế thay vì trắng tinh `#FFFFFF` hay đen tuyền `#000000` để tạo chiều sâu và cảm giác dễ chịu cho mắt.

### Light Mode — Warm Cream (Mặc định ban ngày)

| Token | Hex | Vai trò & Quy tắc sử dụng |
| :--- | :--- | :--- |
| `light-bg` | `#FFFBF7` | Nền scaffold chính (kem ấm nhẹ) |
| `light-surface` | `#FFFFFF` | Nền thẻ Bento nổi bật trên nền kem |
| `light-surface-warm` | `#FFF5F7` | Nền ô nhập liệu, thẻ phụ, bong bóng tin nhắn đối phương |
| `light-border` | `#F3E4E8` | Viền mảnh `1px` phân tách thẻ thay vì dùng đổ bóng nặng |
| `light-ink` | `#1E161A` | Chữ tiêu đề & nội dung chính (tương phản `> 15:1` trên `light-bg`) |
| `light-ink-muted` | `#6B5A62` | Chữ phụ, timestamp, placeholder (tương phản `> 6.2:1` trên `light-bg`) |
| `primary-rose` | `#E83E6B` | Màu nhấn chính (CTA, tab đang chọn, tim, badge; tương phản `4.6:1` với chữ trắng) |
| `primary-rose-deep` | `#C62856` | Trạng thái nhấn (pressed), chữ trên nền `primary-rose-soft` |
| `primary-rose-soft` | `#FFE5EC` | Nền nút phụ, chip trạng thái, indicator tab |
| `secondary-peach` | `#FF8C6B` | Điểm nhấn phụ (gradient hoàng hôn cùng `primary-rose`, kỷ niệm đặc biệt) |
| `secondary-peach-soft` | `#FFF0E6` | Nền thẻ Bento sự kiện sắp tới / thời tiết / tâm trạng |

### Dark Mode — Cozy Plum-Charcoal (Tối ưu cho chat & gọi đêm)

| Token | Hex | Vai trò & Quy tắc sử dụng |
| :--- | :--- | :--- |
| `dark-bg` | `#141016` | Nền scaffold tối ánh tím trầm ấm, không gắt mắt trong phòng tối |
| `dark-surface` | `#1E1822` | Nền thẻ Bento cấp 1 |
| `dark-surface-elevated` | `#29212E` | Nền modal, bottom sheet, bong bóng tin nhắn đối phương, ô input |
| `dark-border` | `#362B3D` | Viền sáng nhẹ `1px` tách lớp thẻ trong Dark Mode |
| `dark-ink` | `#FBF5F8` | Chữ chính (trắng ngà ánh hồng rất nhẹ) |
| `dark-ink-muted` | `#B4A3AE` | Chữ phụ, metadata (tương phản `> 6.5:1` trên `dark-surface`) |
| `dark-primary-rose` | `#FF658E` | Màu nhấn sáng hơn nhẹ trong Dark Mode để nổi bật mà không chói |

### Màu Ngữ nghĩa & Gradient
- **Semantic:** `success-sage` (`#2EAD74` — đã kết nối E2EE / đang online), `warning-amber` (`#F59E0B` — nhắc hẹn gần tới), `danger-crimson` (`#DC2626` — kết thúc cuộc gọi, hủy ghép đôi, báo lỗi).
- **Signature Love Gradient:** `LinearGradient(colors: [Color(0xFFE83E6B), Color(0xFFFF8C6B)])` — **chỉ dùng tiết chế** cho Hero Card đếm ngày yêu, nút CTA chính hoặc bong bóng chat của chính mình. Không phủ gradient toàn bộ màn hình.

---

## Typography

Thiết kế xoay quanh khả năng hiển thị **tiếng Việt sắc nét, không dính hay cắt dấu** kết hợp với số đếm đẹp mắt:

- **Display & Headline (`Plus Jakarta Sans`):** Nét hiện đại, hình học nhưng mềm mại; cực đẹp khi hiển thị **số ngày yêu**, đồng hồ đếm ngược kỉ niệm và tiêu đề màn hình. Bật `FontFeature.tabularFigures()` cho mọi bộ đếm thời gian/ngày yêu/thời lượng cuộc gọi.
- **Body, Title & Label (`Be Vietnam Pro`):** Thiết kế tối ưu riêng cho dấu tiếng Việt; giữ khoảng thở tốt ngay cả ở cỡ `12–15px` trong bong bóng chat và nhãn lịch.
- **Tích hợp Flutter:** Cài đặt `google_fonts` (hoặc đóng gói font `.ttf` vào `assets/fonts/` để hoạt động offline 100% không bị giật font khi mở app).

| Role | Font | Size | Weight | Line Height | Ứng dụng trong LoveSync |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `display` | Plus Jakarta Sans | `36px` | `800` | `1.15` | Số ngày yêu lớn trên Couple Home |
| `headline` | Plus Jakarta Sans | `24px` | `700` | `1.25` | Tên app, tiêu đề màn hình, tên sự kiện lớn |
| `title` | Be Vietnam Pro | `18px` | `600` | `1.35` | Tiêu đề thẻ Bento, tên nửa kia, nút CTA |
| `body` | Be Vietnam Pro | `15px` | `400` | `1.55` | Nội dung tin nhắn chat, ghi chú kỉ niệm |
| `label` | Be Vietnam Pro | `12px` | `600` | `1.30` | Nhãn bottom nav, chip đếm ngược, timestamp |

---

## Layout

- **Hệ lưới & Khoảng cách (8pt Grid):**
  - Lề ngang màn hình tiêu chuẩn: `16px` (hoặc `20px` ở màn hình onboarding/auth).
  - Khoảng cách giữa các thẻ Bento: `12px` (cùng nhóm) và `20px` (khác nhóm).
  - Padding bên trong thẻ Bento: `16px–20px`.
- **Cấu trúc Bento cho Trang Chủ (`CoupleHome`):**
  - **Hero Card (Full width):** Avatar đôi lồng nhẹ + Số ngày yêu (`display`) + ngày bắt đầu + lối tắt cảm xúc nhanh.
  - **Bento Row (2 cột 50/50):** Thẻ *Sự kiện sắp tới* (đếm ngược ngày) + Thẻ *Vị trí / Khoảng cách* hoặc *Kỉ niệm gần nhất*.
  - **Quick Strip:** Lối vào nhanh Chat E2EE & Gọi thoại/video (tầm ngón cái).
- **Điều hướng (`CoupleShellScaffold`):**
  - Chuyển từ `NavigationBar` phẳng cứng hiện tại sang **Floating Pill Bottom Navigation** bo tròn (`borderRadius: 999`, nổi cách đáy `12px` + `SafeArea`), tối đa 4 mục (`Trang Chủ`, `Kỉ Niệm`, `Lịch`, `Cá Nhân`), biểu tượng rõ trạng thái filled/outlined kèm chỉ báo pill màu `primary-rose-soft`.
  - Khi chưa ghép đôi (`isCouple == false`): hiển thị gọn 2 tab (`Trang Chủ`, `Cá Nhân`) với màn hình mời ghép đôi giàu cảm hứng (QR Card hiện đại).

---

## Elevation & Depth

Ưu tiên **phân tầng sắc độ (Tonal Layering)** và **viền mảnh (Hairline Border)** thay vì đổ bóng đen dày kiểu Material 2:

- **Light Mode:**
  - Cấp 0: `light-bg` (`#FFFBF7`).
  - Cấp 1 (Bento Card): `light-surface` (`#FFFFFF`) + viền `1px` `light-border` (`#F3E4E8`) + bóng rất dịu có sắc hồng ấm `BoxShadow(color: Color(0x0D9E2A4B), blurRadius: 20, offset: Offset(0, 8))`.
  - Cấp 2 (Floating Nav / FAB / Call Mini-pill): hiệu ứng **Frosted Glass** (`BackdropFilter` blur `16px` + nền `light-surface` 85% opacity).
- **Dark Mode:**
  - Không dùng bóng đen. Phân tách lớp bằng độ sáng bề mặt (`#141016` → `#1E1822` → `#29212E`) + viền mảnh `1px` `dark-border` (`#362B3D`).
  - Trên màn hình **Video Call (`CallOverlay`)** và **Live Map**: dùng glassmorphism tối (`#141016` 72% opacity + blur `16px`) để các nút điều khiển luôn đọc rõ trên nền video/bản đồ.

---

## Shapes

Ngôn ngữ hình khối mềm mại, hữu cơ, thân thiện với cảm giác chạm trên di động:

- **Thẻ Bento & Bottom Sheet:** `24px` (`rounded.xl`).
- **Thẻ ảnh Kỉ niệm (Polaroid Card):** Khung ngoài `20px`, ảnh bên trong `14px`, phần chân thẻ rộng hơn một chút (`16px`) để ghi caption + ngày chụp.
- **Ô nhập liệu & Thẻ nhỏ:** `16px` (`rounded.md`).
- **Nút bấm chính/phụ, Chip đếm ngược, Thanh điều hướng nổi:** `999px` (`rounded.pill`).
- **Bong bóng tin nhắn Chat:** Bo lớn `20px`, góc đuôi phía người gửi bo nhỏ `6px` để nhận diện luồng hội thoại tự nhiên.

---

## Components

Hướng dẫn tái thiết kế cụ thể cho từng thành phần cốt lõi của `LoveSync-Mobile`:

1. **App Theme (`lib/core/theme/app_theme.dart` — khuyến nghị tạo mới):**
   - Khai báo `AppTheme.light` và `AppTheme.dark` (Material 3 `useMaterial3: true`), đăng ký `ThemeExtension<LoveSyncColors>` cho các token đặc thù (`loveGradient`, `surfaceWarm`, `cardBorder`, `glassBg`).
   - Gắn vào `MaterialApp.router(title: 'LoveSync', theme: AppTheme.light, darkTheme: AppTheme.dark, themeMode: ThemeMode.system)`.
2. **Auth & Onboarding (`lib/features/auth/`):**
   - Nền kem ấm với mảng sáng *soft rose-peach aurora* rất nhẹ ở góc trên; logo `assets/logo.png` đặt trong huy hiệu kính mờ; nút Google Sign-In và nút Đăng nhập cao `52px`, bo pill; lỗi validate hiển thị ngay sát dưới ô input.
3. **Couple Pairing & QR (`lib/features/couple/`):**
   - Thẻ mã ghép đôi thiết kế như một tấm **Love Ticket / Boarding Pass** bo `24px`, mã QR đặt giữa trên nền sáng tương phản tuyệt đối để camera quét cực nhạy.
4. **Realtime E2EE Chat (`lib/features/message/`):**
   - Header hiển thị avatar + tên nửa kia + badge ổ khóa nhỏ tinh tế (E2EE) + 2 nút gọi thoại/video tối thiểu `44×44`.
   - Bong bóng của mình: `Signature Love Gradient` (hoặc `primary-rose`) chữ trắng; bong bóng đối phương: `light-surface-warm` / `dark-surface-elevated`.
   - Thanh nhập tin nhắn bo pill nổi nhẹ trên bàn phím, tích hợp nút đính kèm ảnh/video/vị trí gọn gàng.
5. **Memories Album (`lib/features/memory/`):**
   - Bố cục **Masonry / Staggered 2 cột** hoặc thẻ **Polaroid** có `Hero` animation khi mở xem chi tiết ảnh/video; hiển thị mốc thời gian mềm mại theo tháng.
6. **Calendar & Anniversaries (`lib/features/calendar/`):**
   - Thẻ đếm ngược sự kiện gần nhất nổi bật ở đầu trang (`Còn 12 ngày nữa`), lịch tháng bo tròn nhẹ, chấm màu phân loại ngày kỉ niệm vs. lịch hẹn.
7. **LiveKit Call & CallOverlay (`lib/features/call/`):**
   - Chế độ toàn màn hình tối giản với thanh điều khiển dạng kính mờ nổi dưới đáy (Mic, Camera, Đổi cam, Loa, Nút kết thúc đỏ nổi bật `56×56`). Khi thu nhỏ thành `CallOverlay` nổi: dạng pill bo tròn mượt, kéo thả được.
8. **Live Location Map (`lib/features/location/`):**
   - Avatar cặp đôi làm Custom Marker có vòng sáng nhịp nhẹ (pulse nhẹ, tắt khi `disableAnimations`), thông tin khoảng cách và nút cập nhật đặt trong Draggable Bottom Sheet bo `24px`.

---

## Do's and Don'ts

### Do's (Nên làm)
- **Luôn lấy màu & chữ từ `Theme.of(context)`** và `LoveSyncColors` extension.
- **Dùng `Hero` animation và micro-interactions có mục đích** (150–300ms, `Curves.easeOutCubic`) cho chuyển ảnh kỉ niệm, thả tim, chuyển tab; luôn kiểm tra `MediaQuery.disableAnimationsOf(context)`.
- **Dùng icon nhất quán** (Rounded Material Symbols / `Icons.*_rounded` hoặc SVG đồng bộ nét), không dùng emoji hệ thống thay cho UI icon điều hướng.
- **Thiết kế đầy đủ 4 trạng thái** cho mọi màn hình: `Loading` (Skeletonizer màu ấm đồng bộ), `Empty` (lời nhắn tiếng Việt ấm áp + CTA rõ ràng), `Error` (nút thử lại thân thiện), `Content`.

### Don'ts (Tránh tuyệt đối)
- **Không dùng lại `Colors.blue` mặc định** hay hardcode `Colors.pink`, `Color(0xFF1A1C1D)` rải rác trong widget.
- **Không dùng font thư pháp/đám cưới** (như `Great Vibes`, `Dancing Script`...) cho nội dung chính — rất khó đọc tiếng Việt và làm app bị "già" so với gu Gen Z.
- **Không lạm dụng Glassmorphism & Gradient** lên mọi thẻ nội dung (gây rối mắt, tụt tương phản và giảm FPS trên máy Android tầm trung).
- **Không để vùng chạm nhỏ hơn `44–48px`** hoặc đặt nút quan trọng sát mép trên khó với bằng một tay.

---

## Dual-Skill Workflow (ui-ux-pro-max + impeccable)

`LoveSync-Mobile/.agents/skills/` cài sẵn 2 skill mạnh nhưng khác triết lý:
- **`ui-ux-pro-max`** là **Thư viện Tra cứu Dữ liệu & Rào chắn Kỹ thuật** (CSDL 141 UX rules, stack Flutter, accessibility, touch targets, anti-patterns).
- **`impeccable`** là **Giám đốc Thiết kế & Kiểm định Craft** (nhận thức ngữ cảnh qua `PRODUCT.md` + `DESIGN.md`, điều phối sáng tạo, tinh chỉnh chi tiết, audit native, animation, delight).

### Quy trình 4 bước để đạt kết quả tốt nhất khi tái thiết kế từng màn hình

1. **Bước 1 — Khởi động ngữ cảnh (`impeccable`):**
   - Chạy `.\.agents\skills\impeccable\scripts\impeccable.cmd context --target <đường-dẫn-page>` (từ thư mục `LoveSync-Mobile`).
   - Nếu là màn hình làm lại bố cục lớn (VD: `couple_home`, `memory_list`, `chat`), áp dụng playbook `shape` / `new-work` của `impeccable` dựa trên `DESIGN.md` này.
2. **Bước 2 — Tra cứu chuẩn Flutter & UX (`ui-ux-pro-max`):**
   - Truy vấn các điểm kỹ thuật cụ thể trước khi code:
     ```powershell
     python .\.agents\skills\ui-ux-pro-max\scripts\search.py "<chủ đề màn hình>" --stack flutter
     python .\.agents\skills\ui-ux-pro-max\scripts\search.py "<vấn đề UX cụ thể>" --domain ux
     ```
   - Chỉ chọn lọc các quy tắc kỹ thuật & UX (dark mode, contrast, touch target, empty state, form validation, animation). **Không** để lệnh `--design-system` tự động ghi đè bảng màu hoặc font của `DESIGN.md`.
3. **Bước 3 — Code đúng chuẩn Craft (`impeccable`):**
   - Đọc `.agents/skills/impeccable/reference/craft-floor.md` ngay trước khi sửa code UI.
   - Triển khai màn hình bằng `AppTheme` + `LoveSyncColors` tokens, tách widget nhỏ sạch sẽ, đảm bảo không phá vỡ business logic (`UseCase`/`Provider`).
4. **Bước 4 — Đánh giá & Nâng tầm (`impeccable` + `ui-ux-pro-max`):**
   - Dùng lệnh `critique` và `audit` (bản `audit.native.md`) của `impeccable` để rà soát lỗi thị giác, độ tương phản, bố cục trên màn hình nhỏ.
   - Dùng các lệnh tinh chỉnh chuyên sâu theo nhu cầu từng màn hình:
     - `polish`: Chuốt khoảng cách, căn lề, trạng thái loading/empty.
     - `animate` / `delight`: Thêm vi tương tác tinh tế (nhịp tim đếm ngày yêu, mở ảnh Polaroid, hiệu ứng gửi tin nhắn).
     - `harden`: Kiểm tra chuỗi tiếng Việt dài, mất mạng, ảnh lỗi, quyền camera/location.
   - Chạy `flutter analyze` và `flutter test` để xác nhận sạch lỗi trước khi kết thúc.

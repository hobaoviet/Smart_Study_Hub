# APP-01 — Thiết kế Mobile App Flutter (UI/UX & Mock Contract)

- **Trạng thái:** `[R] CODE REVIEW` | **Ngày:** `2026-12-27` | **Contract:** `docs/designs/ARCH-01.md` (`v1`)

## 1. Mục tiêu & Phạm vi

- **Làm gì (Scope):**
  - Khởi tạo dự án `mobile_app/` tách 3 lớp `data/` — `state/` — `presentation/`.
  - Cài đặt toàn bộ Dart DTO khớp 100% REST & QR Contract trong `ARCH-01.md`.
  - Cài đặt interface `StudyRepository` và `MockStudyRepository` (hỗ trợ cờ giả lập offline, cache hit, PDF lỗi, trễ job).
  - Xây dựng 4 màn hình cốt lõi: Danh sách bài học & thanh Hub (`LessonsScreen`), Chi tiết bài học 3 bước (`LessonDetailScreen`), Upload PDF & polling job (`UploadPdfScreen`), Sinh mã QR cấu hình Wi-Fi (`WifiQrScreen`).
- **KHÔNG làm gì (Non-Goals):**
  - Không nối HTTP/MQTT thật (thuộc `BE-03`).
  - Không làm màn hình điều khiển Shadowing & bảng điểm phát âm (thuộc `APP-02`, chỉ đặt nút/route stub).
  - Không dùng codegen (`freezed`, `json_serializable`, `riverpod_generator`) để tránh bloat và tăng tốc build.

## 2. Stack & Dependencies tối giản (`pubspec.yaml`)

| Gói | Phiên bản dự kiến | Lý do sử dụng |
|---|---|---|
| `flutter_riverpod` | `^2.6.1` | Quản lý state gọn, dễ hoán đổi `MockStudyRepository` → `RemoteStudyRepository` qua `ProviderScope` |
| `qr_flutter` | `^4.1.0` | Sinh mã QR offline (`QrErrorCorrectLevel.M`, Version `<= 6`) |
| `file_picker` | `^8.1.4` | Chọn file `.pdf` cục bộ, kiểm tra đuôi và kích thước `<= 20 MB` |
| `device_preview` | matched SDK | Preview Web/Desktop debug trên VS Code Simple Browser (không ảnh hưởng `flutter test`) |
| `flutter_test` | built-in | Kiểm thử parser JSON, validator QR, notifier state và widget không thêm mock lib nặng |

- **Lưu ý kỹ thuật đã duyệt (`APP-01`):**
  1. Khởi tạo với `--platforms=android,linux,web`; **cấm dùng `dart:io`** trong `data/` và `state/`, truyền file qua `PickedPdfFile(name, sizeBytes, bytes, path)`.
  2. `getLessons` trả `LessonPage(items, total)` giữ nguyên trường `total`; `uploadPdf` nhận thêm tham số tùy chọn `sourceVideo` (mặc định `null`).
  3. `HubStatusBar` bấm được để đổi giữa các Hub mock (`>= 2` Hub: 1 online, 1 offline) và có công tắc Mock `simulateOffline` trên AppBar để test giao diện lỗi trực quan.

## 3. Kiến trúc & Cây thư mục (`mobile_app/`)

Quy chuẩn kích thước: mỗi file `<= 300 dòng`, mỗi hàm `<= 50 dòng`.

```text
mobile_app/
├── lib/
│   ├── main.dart                         # ProviderScope + MaterialApp (Material 3)
│   ├── data/
│   │   ├── models/
│   │   │   ├── api_error.dart            # ApiError, AppException (offline/timeout/validation/server)
│   │   │   ├── device_models.dart        # HubDevice
│   │   │   ├── lesson_models.dart        # MediaMode, JobPhase, UploadResponse, JobStatus, LessonSummary, LessonDetail...
│   │   │   └── wifi_qr_payload.dart      # WifiQrPayload + UTF-8 & < 200B validator
│   │   └── repositories/
│   │       ├── study_repository.dart     # Interface 5 method
│   │       └── mock_study_repository.dart# Dữ liệu mẫu 3 bước + cờ giả lập lỗi/cache
│   ├── state/
│   │   ├── providers.dart                # studyRepositoryProvider, devicesProvider, selectedDeviceIdProvider, lessonsProvider, lessonDetailProvider
│   │   ├── upload_notifier.dart          # UploadState + validate PDF + upload + polling job (ref.onDispose)
│   │   └── wifi_qr_notifier.dart         # WifiQrState + validate form + tạo JSON QR
│   └── presentation/
│       ├── screens/
│       │   ├── lessons_screen.dart       # Thanh Hub + danh sách bài học + nút Upload/QR
│       │   ├── lesson_detail_screen.dart # DefaultTabController 3 tab (Bước 1 / 2 / 3)
│       │   ├── upload_pdf_screen.dart    # Chọn PDF, chọn media_mode, tiến độ job
│       │   └── wifi_qr_screen.dart       # Form Wi-Fi/Server/Key + preview QR
│       └── widgets/
│           ├── error_retry_view.dart     # Widget lỗi chung kèm nút Retry
│           └── hub_status_bar.dart       # Hiển thị device_id, Online/Offline, fw, sd_free_mb
└── test/
    ├── data/models_parser_test.dart
    ├── data/wifi_qr_payload_test.dart
    ├── state/lessons_state_test.dart
    ├── state/upload_notifier_test.dart
    └── presentation/app_smoke_test.dart
```

## 4. Đối chiếu Contract (`ARCH-01.md` ↔ Dart DTO)

| Nguồn Contract (`ARCH-01.md`) | Method / Model Dart | Trường & Quy tắc parse chính |
|---|---|---|
| `GET /api/v1/devices` | `getDevices()` → `List<HubDevice>` | `device_id`, `online`, `fw`, `sd_free_mb`, `last_seen` (ISO-8601 UTC) |
| `POST /api/v1/lessons/upload` | `uploadPdf(...)` → `UploadResponse` | `job_id`, `lesson_id`, `content_hash`, `cache_hit`, `status` |
| `GET /api/v1/jobs/{job_id}` | `getJobStatus(id)` → `JobStatus` | `job_id`, `lesson_id`, `status` (`JobPhase`), `progress` (`0..100`), `error?`, `updated_at` |
| `GET /api/v1/lessons` | `getLessons({limit, offset})` → `List<LessonSummary>` | `lesson_id`, `title`, `media_mode`, `duration_ms`, `package_size_bytes`, `status`, `created_at` |
| `GET /api/v1/lessons/{id}` | `getLessonDetail(id)` → `LessonDetail` | `manifest_url`, `manifest_sha256` (64 hex), `step1_vocab`, `step2_dialogue`, `step3_practice` |
| Format lỗi REST | `ApiError.fromJson` | `error.code`, `error.message` → ánh xạ sang `AppException` |
| QR Wi-Fi JSON v1 | `WifiQrPayload.toJsonString()` | `v` (`1`), `s`, `p`, `b`, `m`, `k` (tổng UTF-8 `< 200 bytes`) |

- **Quy tắc parse an toàn:**
  - `MediaMode`: `audio_only`, `mjpeg_video`, `lipsync_video`; giá trị lạ ném `FormatException` tường minh (không nuốt lỗi im lặng).
  - `JobPhase`: `queued`, `rag_script`, `tts_audio`, `media_pack`, `completed`, `failed`.
  - Thời gian (`last_seen`, `created_at`, `updated_at`) dùng `DateTime.parse(...).toUtc()`.
  - `manifest_sha256` kiểm tra regex `^[0-9a-f]{64}$` trong test parser để khóa chặt Contract trước khi ghép `BE-03`.

- **Fixture JSON kiểm chứng mẫu `WifiQrPayload` (từ `ARCH-01.md`):**

```json
{"v":1,"s":"HomeWiFi","p":"Secret123","b":"192.168.1.10:8000","m":"192.168.1.10:1883","k":"ssh_dev_key"}
```

## 5. Luồng UI, Quản lý State & Xử lý lỗi

1. **Khám phá Hub & Danh sách bài học (`LessonsScreen`):**
   - Nạp song song `devicesProvider` + `lessonsProvider` khi mở app; tự chọn Hub đầu tiên có `online == true` (nếu không có thì chọn phần tử đầu).
   - `HubStatusBar` hiển thị `device_id`, chấm xanh/xám Online/Offline, `fw`, dung lượng trống `sd_free_mb`.
   - Hỗ trợ pull-to-refresh; app bar có 2 action mở `WifiQrScreen` và FAB mở `UploadPdfScreen`.
2. **Sinh QR cấu hình Wi-Fi (`WifiQrScreen`):**
   - Validate realtime bằng `utf8.encode`: `s` (`1..32 B`), `p` (`0..64 B`), `k` (`1..32` ký tự ASCII), `b` và `m` đúng định dạng `host:port` (port `1..65535`), tổng chuỗi JSON `< 200 bytes`.
   - Chỉ render `QrImageView` (`QrErrorCorrectLevel.M`) khi payload hợp lệ; nếu lỗi hiển thị lý do ngay dưới ô nhập.
3. **Upload PDF & Polling Job (`UploadPdfScreen`):**
   - Chặn client khi file không có đuôi `.pdf`, dung lượng `== 0` hoặc `> 20 * 1024 * 1024` bytes (`20 MB`).
   - Cho phép nhập `title` (tùy chọn) và chọn `media_mode` (`audio_only`, `mjpeg_video`, `lipsync_video`).
   - Nếu `cache_hit == true`: chuyển thẳng sang trạng thái hoàn tất, làm mới `lessonsProvider` và hiện nút mở `LessonDetailScreen`.
   - Nếu `cache_hit == false`: poll `getJobStatus` theo chu kỳ cho đến `completed` hoặc `failed`; gắn hủy sạch trong `ref.onDispose` khi rời màn hình.
4. **Chi tiết bài học 3 bước (`LessonDetailScreen`):**
   - `DefaultTabController(length: 3)`:
     - Tab 1 (`Từ vựng`): danh sách `word`, `ipa`, `meaning`, `example`.
     - Tab 2 (`Hội thoại`): `seg_id`, `speaker`, `text`, mốc thời gian `mm:ss`.
     - Tab 3 (`Luyện tập`): `prompt`, danh sách câu mục tiêu `target_seg_ids`, nút *"Luyện Shadowing"* (stub thông báo dành cho `APP-02`).
5. **Xử lý mất mạng / ngoại lệ:**
   - Mọi màn hình async bắt `AppException` (`offline`, `timeout`, `validation`, `server`) và render `ErrorRetryView` kèm nút **Thử lại**, giữ nguyên dữ liệu form, tuyệt đối không crash.

## 6. Rủi ro & Kế hoạch kiểm thử

| Rủi ro | Cách phòng ngừa / xử lý |
|---|---|
| SSID/Password tiếng Việt hoặc emoji vượt 32/64 byte | Đếm độ dài bằng `utf8.encode(value).length`, không dùng `.length` của Dart UTF-16 |
| Rò rỉ timer polling khi người dùng back khỏi `UploadPdfScreen` | Quản lý token hủy + `ref.onDispose`, kiểm tra `mounted`/disposed trước khi cập nhật state |
| Lệch field JSON khi đổi từ Mock sang Backend ở `BE-03` | `models_parser_test.dart` parse trực tiếp JSON fixture lấy nguyên bản từ `ARCH-01.md` |
| File widget phình quá 300 dòng | Tách `HubStatusBar`, `ErrorRetryView` và giữ mỗi màn hình chỉ 1 trách nhiệm rõ ràng |

- **Checklist nghiệm thu trước khi báo `[R] CODE REVIEW`:**
  1. `flutter analyze` đạt **0 error, 0 warning**.
  2. `flutter test` pass 100% cho:
     - `models_parser_test.dart`: parse đúng `devices`, `upload`, `job`, `lessons`, `lesson_detail` (`manifest_sha256` 64 hex), `ApiError`.
     - `wifi_qr_payload_test.dart`: hợp lệ ASCII/open Wi-Fi, chặn vượt byte UTF-8, chặn `host:port` sai, chặn payload `>= 200 B`.
     - `lessons_state_test.dart`: chọn Hub online mặc định, reload, kịch bản `simulateOffline` trả `AppException` không crash.
     - `upload_notifier_test.dart`: chặn PDF rỗng/sai đuôi/`> 20 MB`, luồng `cache_hit`, luồng polling tới `completed`/`failed`, hủy polling khi dispose.
     - `app_smoke_test.dart`: render đủ 4 màn hình chính và tab 3 bước không overflow/exception.
  3. Không vượt quá `300 dòng/file`, `50 dòng/hàm`; không có debug print hay code thừa.

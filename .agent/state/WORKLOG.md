# WORKLOG — Smart Study Hub

## [2026-12-27] ARCH-01 — `[D] DESIGN REVIEW`

- **File thiết kế:** `docs/designs/ARCH-01.md`
- **Tóm tắt phương án:**
  - Chốt **Scope & Non-Goals** (học offline từ MicroSD, không stream Cloud, không chạy LLM/TTS trên ESP32-P4, xác thực đơn giản `X-API-Key` + `device_id` LAN/VPN).
  - **REST API (`/api/v1`):** 6 endpoint cốt lõi gồm upload PDF (cache SHA-256, `200`/`202` `< 200 ms`), tra job, danh sách bài học, chi tiết bài học 3 bước, tải từng file gói bài học hỗ trợ **HTTP Range resume** (không nén `.zip` để tránh tốn RAM/SD x2), và lịch sử điểm phát âm.
  - **MQTT (`ssh/v1/{device_id}/...`):** 5 topic (`status` có LWT + Retain, `cmd/playback`, `cmd/sync`, `event/sync`, `event/score` kèm queue offline `/sdcard/pending_scores.jsonl`).
  - **QR Wi-Fi:** JSON tối giản `< 200 bytes` (`v, s, p, b, m, k`) tương thích QR Version `<= 6`, ECC `M`; fallback Serial/SoftAP khi chưa gắn camera.
  - **Gói MicroSD (`schema_version: 1`):** `audio.wav` (PCM 16-bit 16 kHz Mono dùng chung I2S & Edge AI), `video.mjpeg` + `video.idx` (8 B/frame seek `O(1)`), `subs.json` (timestamp từng từ cho karaoke LVGL), `thumb.jpg`; hỗ trợ `audio_only`, `mjpeg_video`, `lipsync_video`.
  - **ESP32-P4 + ESP32-C6 (SDIO ESP-Hosted):** Pinout chuẩn EV-Board (MIPI-DSI TFT, SDMMC0 4-bit, SDIO1 Wi-Fi, I2S full-duplex, RMT IR RX SmartRemote-V2, MIPI-CSI tùy chọn) và phân tách Core 0 (I/O & Net) / Core 1 (Audio-master, HW JPEG, LVGL, Edge AI).
- **Dự toán tài nguyên ESP32-P4:**
  - **Internal SRAM:** `~374 KB / 768 KB` (`~49%`).
  - **PSRAM:** `~5.5 MB / 16 MB` (`~34%`), bao gồm double FB `800×480`, ring MJPEG `4×64 KB`, HW JPEG output x2, LVGL fonts, Edge AI model int8/arena/MFCC; dùng chung buffer video cho frame QR lúc pairing.
  - **Băng thông MicroSD:** `~0.43 MB/s` tb (max `~0.99 MB/s`) << `10–18 MB/s` SDMMC 4-bit.
- **Rủi ro chính & giải pháp:** Rút nóng thẻ SD (dừng pipeline sạch, không panic); đứt mạng khi tải (`*.part` + Range resume + SHA-256 trước `rename`); lệch A/V (Audio-master + `video.idx` `O(1)` + drop frame `> 40 ms`); nghẽn SDMMC (pause `task_http_dl` khi `playing`/`recording`); vọng loa vào mic (luân phiên Listen → Beep → Record, mute `PA_EN`); quá tải Backend (Redis `concurrency=1`, cache SHA-256, giới hạn PDF).
- **Trạng thái:** Đã cập nhật `TASKS.md` (`[D]`) và `CURRENT_FOCUS.md`. Chưa khởi tạo bất kỳ mã nguồn Flutter, Backend hay Firmware nào. **DỪNG LẠI chờ Reviewer duyệt.**

## [2026-12-27] ARCH-01 — `[x] DONE` (Chốt Review)

- **File đã cập nhật:** `docs/designs/ARCH-01.md`
- **4 điểm chỉnh sửa đã hoàn tất theo yêu cầu Reviewer:**
  1. Thêm endpoint `GET /api/v1/devices` trả danh sách Hub (`device_id`, `online`, `fw`, `sd_free_mb`, `last_seen`) để App khám phá `device_id` từ dữ liệu MQTT của Backend.
  2. Chuẩn hóa tên trường `package_sha256` (REST) và `sha256` (MQTT `cmd/sync`) thành `manifest_sha256` (hex SHA-256 đầy đủ 64 ký tự của `manifest.json`).
  3. Bổ sung yêu cầu bắt buộc ở Mục 6 & Mục 7: tốc độ phát `0.75 / 1.25` trên ESP32-P4 phải dùng thuật toán time-stretch giữ nguyên cao độ (`sonic` C lib trong `task_audio_io`), không thay đổi trực tiếp I2S sample rate.
  4. Cập nhật `cmd/playback`: thêm trường tùy chọn `end_seg_id` cho `repeat_ab` (mặc định bằng `seg_id`) và ghi rõ `set_mode` chỉ chuyển đổi trong `available_modes` của gói bài học.
- **Trạng thái:** Đóng Task `ARCH-01` (`[x] DONE`) trong `TASKS.md`.

## [2026-12-27] APP-01 — `[D] DESIGN REVIEW`

- **File thiết kế:** `docs/designs/APP-01.md`
- **Tóm tắt phương án:**
  - Kiến trúc Flutter 3 lớp rõ ràng: `data/` (`models/` + `StudyRepository` + `MockStudyRepository`), `state/` (Riverpod providers & notifiers), `presentation/` (`screens/` + `widgets/`).
  - Bám sát 100% Contract `ARCH-01.md` bản `[x] DONE` (`GET /api/v1/devices`, `manifest_sha256` 64-hex, QR JSON v1 `< 200 B`).
  - 4 màn hình cốt lõi: `LessonsScreen` (kèm `HubStatusBar`), `LessonDetailScreen` (3 tab Bước 1/2/3 + stub nút Shadowing cho `APP-02`), `UploadPdfScreen` (chọn PDF `<= 20 MB`, xử lý `cache_hit`, polling job tự hủy khi dispose), `WifiQrScreen` (validate UTF-8 byte & `host:port`, preview QR ECC `M`).
  - Dependencies tối giản: `flutter_riverpod`, `qr_flutter`, `file_picker` (không codegen).
- **Dự toán tài nguyên & quy mô:** 15 file Dart nguồn + 5 file test; cam kết mọi file `<= 300 dòng`, hàm `<= 50 dòng`.
- **Rủi ro chính & giải pháp:** SSID/Password tiếng Việt vượt byte UTF-8 (validate bằng `utf8.encode`); leak timer polling (dùng `ref.onDispose` + token hủy); lệch Contract khi nối Backend (`models_parser_test.dart` test thẳng fixture JSON từ `ARCH-01.md`); mất mạng (`ErrorRetryView` + retry, giữ nguyên input).
- **Trạng thái:** Đã cập nhật `TASKS.md` (`[D]`) và `CURRENT_FOCUS.md`. Chưa chạy `flutter create` và chưa viết code. **DỪNG LẠI chờ Reviewer duyệt.**

## [2026-12-27] APP-01 — `[R] CODE REVIEW`

- **Môi trường & Dependencies:** Flutter `3.27.4` / Dart `3.6.2` (`--platforms=android,linux,web`). Gói đã thêm: `flutter_riverpod 2.6.1`, `qr_flutter 4.1.0`, `file_picker 11.0.3` (dùng API static `FilePicker.pickFiles`), `device_preview 1.2.0` (chỉ bật khi `!kReleaseMode && (kIsWeb || desktop)`).
- **File thay đổi / tạo mới (18 file `lib/` + 5 file `test/`, tổng `2518` dòng Dart, file dài nhất `252` dòng `<= 300`, không `dart:io`, không `print`/`debugPrint`):**
  - `docs/designs/APP-01.md` (cập nhật 3 lưu ý kỹ thuật & trạng thái `[R]`)
  - `mobile_app/lib/main.dart` (44)
  - `mobile_app/lib/data/models/`: `api_error.dart` (74), `device_models.dart` (50), `lesson_models.dart` (252), `picked_pdf_file.dart` (21), `wifi_qr_payload.dart` (92)
  - `mobile_app/lib/data/repositories/`: `study_repository.dart` (20), `mock_seed_data.dart` (145), `mock_study_repository.dart` (196)
  - `mobile_app/lib/state/`: `providers.dart` (53), `upload_notifier.dart` (244), `wifi_qr_notifier.dart` (108)
  - `mobile_app/lib/presentation/widgets/`: `error_retry_view.dart` (50), `hub_status_bar.dart` (131)
  - `mobile_app/lib/presentation/screens/`: `lessons_screen.dart` (158), `lesson_detail_screen.dart` (180), `upload_pdf_screen.dart` (176), `wifi_qr_screen.dart` (154)
  - `mobile_app/test/`: `data/models_parser_test.dart` (77), `data/wifi_qr_payload_test.dart` (68), `state/lessons_state_test.dart` (59), `state/upload_notifier_test.dart` (108), `presentation/app_smoke_test.dart` (60)
- **Kết quả kiểm thử bắt buộc:**
  - `flutter analyze`: **PASS** (`No issues found!`, 1.0s — 0 error, 0 warning)
  - `flutter test`: **PASS 19/19** (4s — 100% pass)
  - `flutter build web`: **PASS** (`✓ Built build/web`, 29.3s)
- **Ghi nhận xử lý trong quá trình test:**
  - Tách `mock_seed_data.dart` khỏi `mock_study_repository.dart` để giữ dưới ngưỡng `300 dòng/file`.
  - Cập nhật `FilePicker.pickFiles(...)` cho đúng API `file_picker 11.0.3` (không có `.platform`).
  - Gắn `container.listen` trong unit test `upload_notifier_test.dart` để giữ `AutoDisposeNotifierProvider` sống đúng vòng đời widget khi polling async.
- **Kịch bản lỗi đã test:** Mất mạng (`mockOfflineProvider` → `ErrorRetryView` & recovery), đổi Hub online/offline (`hub_01` ↔ `hub_02`), PDF sai đuôi / rỗng / `> 20 MB`, `cache_hit == true` kèm tham số tùy chọn `sourceVideo`, polling đủ phase & hủy sạch khi dispose, QR UTF-8 tiếng Việt `> 32 B`, `host:port` sai, tổng QR `>= 200 B`, enum lạ ném `FormatException`.
- **Preview Web trên VS Code Simple Browser:** `cd mobile_app && flutter run -d web-server --web-port=8080`
- **Trạng thái:** Đã đổi `APP-01` sang `[R]` trong `TASKS.md`. **DỪNG LẠI chờ Reviewer nghiệm thu `[R] CODE REVIEW`.**

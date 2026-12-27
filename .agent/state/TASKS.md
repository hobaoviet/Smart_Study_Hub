# Roadmap & Task Tracker — Smart Study Hub (12 tuần)

Trạng thái: `[ ] TODO` | `[D] DESIGN REVIEW` | `[~] IN PROGRESS` | `[R] CODE REVIEW` | `[x] DONE`

## Giai đoạn 1: Chốt Kiến trúc & Giao thức chung (Tuần 1)

- [ ] **ARCH-01** | Thiết kế kiến trúc tổng thể, Contract REST API & MQTT Topic, định dạng QR Wi-Fi, chuẩn `manifest.json` trên MicroSD và bản đồ Pinout/Memory (SRAM/PSRAM) cho ESP32-P4 | Skill: `backend-ai-media` + `flutter-app`

## Giai đoạn 2: Mobile App Flutter — UI/UX & Mock Contract (Tuần 2–3)

- [ ] **APP-01** | Khởi tạo dự án Flutter (tách rõ UI / State / Repository), luồng cấu hình Wi-Fi qua mã QR, upload tài liệu PDF & màn hình danh sách bài học 3 bước (dùng Mock Repository theo `ARCH-01`) | Skill: `flutter-app`
- [ ] **APP-02** | Màn hình điều khiển chế độ Shadowing (lặp câu, tốc độ, chọn chế độ Audio/Video), bảng tiến độ học & trạng thái Online/Offline của Hub (Mock MQTT) | Skill: `flutter-app`

## Giai đoạn 3: Backend AI & Media Pipeline + Ghép App thật (Tuần 4–6)

- [ ] **BE-01** | FastAPI + Redis Worker Queue: API nhận PDF, chunking RAG, sinh kịch bản bài học 3 bước, lưu DB + cơ chế cache theo hash nội dung | Skill: `backend-ai-media`
- [ ] **BE-02** | Worker sinh giọng nói Qwen3-TTS đa nhân vật + đóng gói video MJPEG (cắt video thật / AI Lip-sync) kèm `manifest.json` chuẩn MicroSD | Skill: `backend-ai-media`
- [ ] **BE-03** | Tích hợp EMQX (MQTT) + HTTP Download hỗ trợ resume; nối **Mobile App Flutter** từ Mock sang Backend thật và test luồng App ↔ Backend | Skill: `backend-ai-media` + `flutter-app`

## Giai đoạn 4: Firmware ESP32-P4 & Lõi Đa phương tiện Offline (Tuần 7–9)

- [ ] **FW-01** | Khởi tạo dự án ESP-IDF cho ESP32-P4: MIPI-DSI/RGB TFT + LVGL cơ bản + SDMMC 4-bit + log đo tài nguyên (SRAM/PSRAM/CPU) | Skill: `esp32-p4-firmware`
- [ ] **FW-02** | Tích hợp IR RX (RMT) nhận mã phím từ SmartRemote-V2 + State Machine điều hướng 5 màn hình + đọc QR Wi-Fi / kết nối MQTT & tải gói bài học về MicroSD | Skill: `esp32-p4-firmware`
- [ ] **FW-03** | Bộ phát Video MJPEG (HW JPEG Decoder) đồng bộ Audio I2S (Audio-master sync) từ MicroSD + tua/lặp A-B không giật | Skill: `esp32-p4-firmware`
- [ ] **FW-04** | Lớp phụ đề đồng bộ thời gian thực (karaoke highlight) trên LVGL + xử lý ngoại lệ rút nóng thẻ SD / file hỏng / mất mạng | Skill: `esp32-p4-firmware`

## Giai đoạn 5: Edge AI Chấm điểm phát âm & Tích hợp hoàn thiện (Tuần 10–12)

- [ ] **AI-01** | Pipeline thu âm I2S Mic + VAD + trích xuất MFCC bằng zero-copy ring buffer trên ESP32-P4 | Skill: `edge-ai-audio`
- [ ] **AI-02** | Tích hợp mô hình Edge AI (int8 / ESP-NN) chấm điểm phát âm cục bộ + hiển thị kết quả lên màn hình TFT & đồng bộ điểm về App | Skill: `edge-ai-audio`
- [ ] **INT-01** | Kiểm thử tích hợp End-to-End (App -> Backend -> MicroSD Hub -> Remote IR -> Edge AI), soak test 24h & đóng gói demo khóa luận | Skill: `qa-verification`

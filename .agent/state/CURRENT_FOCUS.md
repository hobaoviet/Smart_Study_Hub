# CURRENT FOCUS

- **Active Task:** ARCH-01
- **Status:** [ ] TODO (Bắt đầu bước Thiết kế -> cần đạt [D] DESIGN REVIEW)
- **Skill to Load:** `.agent/skills/flutter-app.md` và `.agent/skills/backend-ai-media.md`
- **Next Action:**
  1. Thiết kế tài liệu kiến trúc & Contract chung tại `docs/designs/ARCH-01.md` gồm:
     - OpenAPI/REST Contract cho App ↔ Backend (upload PDF, lấy danh sách bài học 3 bước, theo dõi trạng thái job, tải gói bài học).
     - MQTT Topic & Payload Contract giữa App ↔ Broker ↔ Hub (trạng thái Online/Offline, lệnh shadowing, đồng bộ điểm số).
     - Định dạng chuỗi JSON cho mã QR cấu hình Wi-Fi.
     - Chuẩn cấu trúc thư mục & `manifest.json` (`schema_version: 1`) lưu trên thẻ MicroSD (hỗ trợ audio thuần, video MJPEG thật, video Lip-sync).
     - Phác thảo nhanh sơ đồ khối & Pinout/Memory Map dự kiến của ESP32-P4 để đảm bảo Contract không vượt quá năng lực phần cứng.
  2. Cập nhật trạng thái `ARCH-01` sang `[D]` và ghi tóm tắt vào `.agent/state/WORKLOG.md`.
  3. DỪNG LẠI chờ Gemini duyệt thiết kế trước khi khởi tạo dự án Flutter (`APP-01`).
- **Blockers:** Chưa có.

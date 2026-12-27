# AGENTS.md — Luật vận hành dự án Smart Study Hub

## 1. Vai trò & Cơ chế 2 cổng duyệt (BẮT BUỘC)

- **Antigravity (Bạn):** Đảm nhiệm Thiết kế chi tiết, Lập trình và Tự kiểm thử.
- **Gemini (Reviewer):** Kiểm duyệt tính hợp lý của Thiết kế và Nghiệm thu Code qua file nhật ký.
- **Luồng trạng thái mỗi Task:**
  `[ ] TODO` -> `[D] DESIGN REVIEW` -> `[~] IN PROGRESS` -> `[R] CODE REVIEW` -> `[x] DONE`
- **QUY TẮC CỨNG:**
  1. Mỗi phiên làm việc chỉ xử lý **đúng 1 Task ID** trong `.agent/state/CURRENT_FOCUS.md`.
  2. Với mọi Task mới, **CẤM viết code ngay**. Phải tạo bản thiết kế ngắn tại `docs/designs/<TASK-ID>.md`, đổi trạng thái sang `[D]`, cập nhật `WORKLOG.md` và **DỪNG LẠI** chờ Reviewer duyệt.
  3. Chỉ chuyển sang code khi người dùng xác nhận thiết kế đã được duyệt (hoặc kèm các điểm cần chỉnh sửa).

## 2. Bộ nhớ liên phiên (Tiết kiệm Context & Quota)

- Khi bắt đầu phiên mới, CHỈ đọc:
  1. `AGENTS.md`
  2. `.agent/state/CURRENT_FOCUS.md`
  3. Đúng **1 file skill** trong `.agent/skills/` tương ứng với Task hiện tại.
- Không đọc toàn bộ repo khi chưa cần thiết. Khi xong bước (Design hoặc Code), cập nhật ngay `CURRENT_FOCUS.md` (< 40 dòng) và ghi log vào `.agent/state/WORKLOG.md`.

## 3. Quy chuẩn thiết kế & Code (Zero Bloat)

- **Ngắn gọn, thực dụng:** 1 file <= 300 dòng, 1 hàm <= 50 dòng. Không tạo wrapper/factory/interface thừa khi chỉ có 1 hiện thực duy nhất. Xóa sạch code chết và debug log trước khi báo `[R]`.
- **Tối ưu phần cứng ESP32-P4:**
  - Framebuffer TFT, buffer HW JPEG, tensor Edge AI bắt buộc đặt ở **PSRAM**.
  - DMA descriptor, ISR và cấu trúc dữ liệu nóng đặt ở **Internal SRAM**.
  - Cấm `malloc/free` trong vòng lặp thời gian thực; dùng static ring buffer.
  - Core 0: Wi-Fi/MQTT/HTTP/SDMMC I/O. Core 1: LVGL UI, HW JPEG Decode, Edge AI.
- **Mở rộng & Cân bằng tải (Backend):**
  - Tách API nhẹ (FastAPI < 200ms) khỏi tác vụ nặng (RAG, Qwen3-TTS, FFmpeg MJPEG/Lip-sync) qua Worker Queue (Redis).
  - Bắt buộc có cache theo hash nội dung để tránh render lại.
  - Mọi gói bài học lưu xuống MicroSD tuân thủ `manifest.json` có đánh `schema_version`.

## 4. Chuẩn báo cáo bàn giao (`WORKLOG.md`)

- Khi gửi `[D] DESIGN REVIEW`: Tóm tắt phương án, dự toán tài nguyên, rủi ro và đường dẫn `docs/designs/<TASK-ID>.md`.
- Khi gửi `[R] CODE REVIEW`: Liệt kê file thay đổi, kết quả build (0 error, 0 warning ở code mới), số liệu benchmark (FPS, RAM/Heap delta, Latency) và kết quả test kịch bản lỗi.

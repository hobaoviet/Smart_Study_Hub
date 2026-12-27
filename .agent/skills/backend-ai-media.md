
# Skill: Backend AI & Media Pipeline (`backend/`)

- Stack: FastAPI (API nhẹ, phản hồi < 200ms) + Redis Worker Queue (xử lý nặng: RAG PDF, Qwen3-TTS, FFmpeg MJPEG/Lip-sync) + EMQX (MQTT).
- Tối ưu & Chống quá tải: Bắt buộc cache theo SHA-256 hash của file PDF/nội dung kịch bản; giới hạn concurrency của worker để không tràn RAM/VRAM.
- Đầu ra chuẩn MicroSD: Đóng gói bài học kèm `manifest.json` (`schema_version: 1`) hỗ trợ mở rộng `media_type` (`audio_only`, `mjpeg_video`, `lipsync_video`).
- Chuẩn test bắt buộc trước `[R]`: `pytest` pass 100% endpoint và edge-case (PDF lỗi/rỗng), xác nhận API không bị block khi worker đang render.
-

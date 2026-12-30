# Smart Study Hub — Content & Audio Pipeline

Pipeline chỉ đọc (`spreadsheets.readonly`) kéo dữ liệu bài học từ Google Sheets, tự động kiểm định QA, xuất bộ JSON chuẩn UTF-8 và sinh audio MP3 chuẩn hóa dùng chung cho Mobile App (Flutter) và thẻ nhớ MicroSD (ESP32).

## 1. Cài đặt môi trường

```bash
cd backend/content_pipeline
python3 -m venv .venv
source .venv/bin/activate
pip install -r requirements.txt
```

Đảm bảo file service account nằm ngoài repo tại `~/.config/lingokit-sa.json` (hoặc đặt biến môi trường `GOOGLE_APPLICATION_CREDENTIALS` / truyền `--credentials`). Khuyến nghị cài sẵn `ffmpeg` (`ffprobe`) để chuẩn hóa MP3 về mono 24 kHz / 48 kbps.

## 2. Xuất dữ liệu JSON (`export_data.py`)

Xuất Chương 1–2 (mặc định):

```bash
python export_data.py --chapters 1,2
```

Xuất toàn bộ Chương 1–10 (Giai đoạn 1):

```bash
python export_data.py --chapters 1-10
```

Tùy chọn:
- `--chapters 1-3,5`: chọn chương linh hoạt trong phạm vi `1..10`.
- `--spreadsheet-id <ID>`: ghi đè Spreadsheet ID mặc định.
- `--credentials <path>`: ghi đè đường dẫn service account JSON.
- `--out <dir>`: ghi đè thư mục xuất (mặc định `backend/content_pipeline/output`).
- `--strict`: trả mã thoát khác 0 nếu phát hiện lỗi nghiêm trọng.

Mỗi flashcard có 2 trường audio:
- `audio_file`: `<card_id>.mp3` (đọc `word_en`)
- `example_audio_file`: `<card_id>_ex.mp3` (đọc `example_en`)

## 3. Sinh audio MP3 (`generate_audio.py`)

Chạy thử 2 bài đầu (kèm audio câu ví dụ flashcard — 27 file/bài):

```bash
python generate_audio.py --lessons C01_T01_L01,C01_T01_L02 --include-examples
```

Chạy cho toàn bộ Chương 1–2:

```bash
python generate_audio.py --chapters 1,2 --include-examples
```

Tùy chọn chính:
- `--lessons` / `--chapters`: lọc theo danh sách `Lesson_ID` hoặc chương.
- `--voice-a` (`en-US-AndrewNeural`), `--voice-b` (`en-US-AvaNeural`), `--voice-ex` (mặc định dùng `--voice-a`).
- `--rate-fc` (`-8%`), `--rate-ex` (`-3%`), `--rate-sh` (`-5%`), `--rate-pa` (`-8%`).
- `--include-examples`: bật sinh thêm `<card_id>_ex.mp3` (mặc định tắt).
- `--force`: ghi đè file đã có (mặc định tự bỏ qua để resume).
- `--concurrency` (mặc định `3`, tự retry 3 lần với backoff).

## 4. Cấu trúc thư mục `output/`

```text
output/
├── manifest.json             # Mục lục bài học (schema_version, totals, lessons[])
├── validation_report.json    # Báo cáo QA tự động (errors, warnings, duplicates)
├── lessons/
│   └── C01_T01_L01.json      # Chi tiết từng bài: metadata + flashcards + shadowing + paragraph
└── audio/
    ├── audio_manifest.json   # Metadata cộng dồn (voices, rates, encoding, items[])
    ├── C01/                  # MP3 mono 24kHz 48kbps cho Chương 1
    └── C02/                  # MP3 mono 24kHz 48kbps cho Chương 2
```

Thư mục `output/` và `.venv/` được bỏ qua trong `.gitignore`.

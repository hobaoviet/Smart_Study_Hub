# Smart Study Hub — Content & Audio Data Contract

> **Single Source of Truth** cho cấu trúc dữ liệu bài học (JSON) và tài nguyên âm thanh (MP3) dùng chung giữa Pipeline (`backend/content_pipeline/`), Backend (`backend/`), App Flutter (`mobile_app/`) và Firmware ESP32-P4/C6 (`firmware/`).

---

## 1. Tổng quan & Phiên bản (`schema_version`)

- **Phiên bản schema hiện tại:** `"1.0"` (khai báo tại `manifest.json` và `validation_report.json`).
- **Phạm vi dữ liệu sẵn sàng (Chương 1–2):** `72` bài học (`36` bài/chương × `6` chủ đề con), `720` flashcards, `432` câu shadowing, `72` đoạn văn và `1.944` file MP3 (`35.68 MiB` / `37.42 MB` dữ liệu thô, tổng thời lượng `102.66 phút`, cộng `1.01 MiB` metadata JSON).
- **Quy mô dự kiến Giai đoạn 1 (10 chương / 360 bài / 9.720 MP3):** ngoại suy 5× từ số liệu thực tế Chương 1–2:
  - Audio MP3 thô: **~178.4 MiB** (`~187.1 MB`), tổng thời lượng **~8 giờ 33 phút**.
  - Metadata JSON (`manifest.json`, 360 `lessons/*.json`, `audio_manifest.json`): **~5.1 MiB**.
  - Tổng gói dữ liệu thô: **~183.5 MiB** (chưa tính slack space của FAT32).
- **Quy tắc tương thích ngược (`MAJOR.MINOR`):**
  - Thêm trường tùy chọn mới (như `example_audio_file`) **không** phá vỡ parser cũ — parser trên Flutter/ESP32 phải bỏ qua khóa chưa nhận biết và tăng `MINOR` khi cần đánh dấu mở rộng.
  - Đổi tên, đổi kiểu dữ liệu hoặc xóa trường bắt buộc phải tăng `MAJOR` (`2.0`) và cập nhật đồng bộ 3 phía.

---

## 2. Cấu trúc thư mục & Quy ước đặt tên ID

### 2.1. Cây thư mục chuẩn (Flutter Assets & MicroSD ESP32-P4)

```text
<content_root>/
├── manifest.json              # Mục lục tổng (tra cứu nhanh toàn bộ bài học)
├── validation_report.json     # Báo cáo QA tự động (chỉ dùng cho QA/CI, không bắt buộc nạp lên ESP32)
├── lessons/
│   ├── C01_T01_L01.json       # Chi tiết từng bài học (metadata + flashcards + shadowing + paragraph)
│   └── ...                    # 72 file (Ch01–Ch02) -> 360 file (Ch01–Ch10)
└── audio/
    ├── audio_manifest.json    # Metadata cộng dồn (voices, rates, encoding, duration_ms, size_bytes)
    ├── C01/                   # 972 file MP3 Chương 1 (36 bài × 27 file/bài)
    ├── C02/                   # 972 file MP3 Chương 2
    └── ...                    # C03/ .. C10/
```

- **Lý do chia thư mục theo chương (`C01/`…`C10/`):** Trên hệ thống tệp **FAT32** của thẻ nhớ MicroSD, mở file trong thư mục phẳng chứa gần `10.000` tệp sẽ tốn nhiều thời gian duyệt bảng thư mục (linear directory scan). Chia theo chương giữ mỗi thư mục tối đa `972` file, giảm độ trễ mở file trên ESP32-P4 và thuận tiện tải/xóa gói theo từng chương trên App Flutter.

### 2.2. Quy ước mã định danh (ID)

| Đối tượng | Mẫu ID | Ví dụ thực tế | File audio tương ứng |
| :--- | :--- | :--- | :--- |
| Bài học (`lesson_id`) | `C<02d>_T<02d>_L<02d>` | `C01_T01_L01` | — |
| Từ vựng Flashcard (`card_id`) | `<Lesson_ID>_FC<02d>` (`01..10`) | `C01_T01_L01_FC01` | `C01_T01_L01_FC01.mp3` |
| Câu ví dụ Flashcard | `<Card_ID>_ex` | `C01_T01_L01_FC01_ex` | `C01_T01_L01_FC01_ex.mp3` |
| Câu Shadowing (`sentence_id`) | `<Lesson_ID>_SH<02d>` (`01..06`) | `C01_T01_L01_SH01` | `C01_T01_L01_SH01.mp3` |
| Đoạn văn (`para_id`) | `<Lesson_ID>_PA01` | `C01_T01_L01_PA01` | `C01_T01_L01_PA01.mp3` |

---

## 3. Đặc tả Schema JSON

> **Bắt buộc Encoding:** Mọi file JSON xuất chuẩn **UTF-8** (`ensure_ascii=False`), giữ nguyên dấu tiếng Việt và ký tự phiên âm **IPA** (ví dụ `/ˈmɔːr.nɪŋ/`, `/ˌæf.tərˈnuːn/`). Kiểm chứng trên toàn bộ 72 file `lessons/*.json` cho thấy tập khóa đồng nhất 100%, không có trường nào `null` hoặc chuỗi rỗng.

### 3.1. `manifest.json`

| Trường | Kiểu | Bắt buộc | Mô tả & Ràng buộc |
| :--- | :--- | :---: | :--- |
| `schema_version` | `string` | Có | Phiên bản schema (`"1.0"`). |
| `exported_at` | `string` | Có | Thời điểm xuất chuẩn ISO 8601 UTC. |
| `audio_dir` | `string` | Có | Thư mục gốc chứa audio tương đối (`"audio"`). |
| `chapters_exported` | `int[]` | Có | Danh sách số chương đã xuất, tăng dần (VD: `[1, 2]`). |
| `totals` | `object` | Có | Tổng số `lessons`, `flashcards`, `shadowing`, `paragraphs` (đều `int`). |
| `lessons` | `object[]` | Có | Mục lục từng bài: `lesson_id`, `chapter` (`int`), `lesson_no` (`int`), `subtopic` (`{no, en, vi}`), `title_en`, `title_vi`, `status`, `file` (`"lessons/<Lesson_ID>.json"`), `counts` (`{flashcards, shadowing, paragraphs}`). |

```json
{
  "schema_version": "1.0",
  "exported_at": "2026-12-29T13:32:03.102865+00:00",
  "audio_dir": "audio",
  "chapters_exported": [1, 2],
  "totals": { "lessons": 72, "flashcards": 720, "shadowing": 432, "paragraphs": 72 },
  "lessons": [
    {
      "lesson_id": "C01_T01_L01",
      "chapter": 1,
      "lesson_no": 1,
      "subtopic": { "no": 1, "en": "Everyday Greetings & Politeness", "vi": "Chào hỏi hằng ngày & Phép lịch sự" },
      "title_en": "Morning, Afternoon & Evening Greetings",
      "title_vi": "Chào buổi sáng, chiều và tối",
      "status": "Review",
      "file": "lessons/C01_T01_L01.json",
      "counts": { "flashcards": 10, "shadowing": 6, "paragraphs": 1 }
    }
  ]
}
```

### 3.2. `lessons/<Lesson_ID>.json`

| Nhóm / Trường | Kiểu | Bắt buộc | Mô tả & Ràng buộc |
| :--- | :--- | :---: | :--- |
| `lesson_id`, `title_en`, `title_vi`, `status` | `string` | Có | Định danh, tiêu đề song ngữ, trạng thái (hiện tại `"Review"`). |
| `chapter`, `lesson_no` | `int` | Có | Số chương (`1..10`) và số thứ tự bài trong chủ đề con (`1..6`). |
| `subtopic` | `object` | Có | `{ "no": int, "en": string, "vi": string }`. |
| `flashcards[]` (đúng `10` mục) | `object[]` | Có | `card_id`, `word_en`, `ipa`, `pos` (`noun`, `verb`, `adj`, `adv`, `phrase`, `idiom`, `number`, `prep`, `pron`, `phrasal verb`, `det`), `meaning_vi`, `example_en`, `example_vi`, `audio_file` (`<card_id>.mp3`), `example_audio_file` (`<card_id>_ex.mp3`). |
| `shadowing[]` (đúng `6` mục) | `object[]` | Có | Sắp xếp theo `order` liền mạch `1..6`: `sentence_id`, `order` (`int`), `speaker` (`"A"` \| `"B"`), `text_en`, `text_vi`, `pronunciation_tip`, `audio_file` (`<sentence_id>.mp3`). |
| `paragraph` (`1` đối tượng) | `object` | Có | `para_id`, `title_en`, `content_en`, `content_vi`, `key_note`, `word_count` (`int`, thực tế `35..43`, chuẩn QA `35..45`), `audio_file` (`<para_id>.mp3`). |

```json
{
  "lesson_id": "C01_T01_L01",
  "chapter": 1,
  "lesson_no": 1,
  "subtopic": { "no": 1, "en": "Everyday Greetings & Politeness", "vi": "Chào hỏi hằng ngày & Phép lịch sự" },
  "title_en": "Morning, Afternoon & Evening Greetings",
  "title_vi": "Chào buổi sáng, chiều và tối",
  "status": "Review",
  "flashcards": [
    {
      "card_id": "C01_T01_L01_FC01",
      "word_en": "morning",
      "ipa": "/ˈmɔːr.nɪŋ/",
      "pos": "noun",
      "meaning_vi": "Buổi sáng",
      "example_en": "I drink hot coffee every morning before class.",
      "example_vi": "Tôi uống cà phê nóng mỗi buổi sáng trước khi vào lớp.",
      "audio_file": "C01_T01_L01_FC01.mp3",
      "example_audio_file": "C01_T01_L01_FC01_ex.mp3"
    }
  ],
  "shadowing": [
    {
      "sentence_id": "C01_T01_L01_SH01",
      "order": 1,
      "speaker": "A",
      "text_en": "Good morning, Nam! You are at school very early today.",
      "text_vi": "Chào buổi sáng Nam! Hôm nay cậu tới trường sớm thế.",
      "pronunciation_tip": "Trọng âm rơi vào \"MOR-ning\" và \"EAR-ly\"; nối \"you are\" nhẹ thành /jʊr/ hoặc /juː ɑːr/.",
      "audio_file": "C01_T01_L01_SH01.mp3"
    }
  ],
  "paragraph": {
    "para_id": "C01_T01_L01_PA01",
    "title_en": "Greetings Around the Clock",
    "content_en": "Every day, I wake up early and greet people with a smile. In the morning, I say \"Good morning!\" to my roommate. At school, I say \"Good afternoon\" to my teacher. In the evening, I greet friends, then say \"Good night\" before bed.",
    "content_vi": "Mỗi ngày, tôi dậy sớm và chào mọi người bằng một nụ cười. Buổi sáng, tôi nói \"Good morning!\" với bạn cùng phòng. Ở trường, tôi chào \"Good afternoon\" với thầy cô. Buổi tối, tôi chào bạn bè rồi chúc \"Good night\" trước khi ngủ.",
    "key_note": "\"Good evening\" dùng để chào khi mới gặp buổi tối, còn \"Good night\" chỉ dùng khi tạm biệt đi ngủ.",
    "word_count": 43,
    "audio_file": "C01_T01_L01_PA01.mp3"
  }
}
```

### 3.3. `audio/audio_manifest.json`

| Trường | Kiểu | Bắt buộc | Mô tả & Ràng buộc |
| :--- | :--- | :---: | :--- |
| `generated_at` | `string` | Có | Thời điểm cập nhật manifest (ISO 8601 UTC). |
| `voices` | `object` | Có | `{ "voice_a", "voice_b", "voice_ex" }` (tên giọng `edge-tts`). |
| `rates` | `object` | Có | Tốc độ TTS gốc theo 4 nhóm: `flashcard`, `flashcard_example`, `shadowing`, `paragraph`. |
| `encoding` | `object` | Có | `{ "normalized_with_ffmpeg": bool, "codec": "mp3", "channels": 1, "sample_rate_hz": 24000, "bitrate_kbps": 48 }`. |
| `totals` | `object` | Có | `{ "files": int, "size_bytes": int, "duration_ms": int }`. |
| `items.<filename>` | `object` | Có | `path` (`"Cxx/<filename>"`), `type` (`"flashcard"` \| `"flashcard_example"` \| `"shadowing"` \| `"paragraph"`), `lesson_id`, `speaker` (`"A"` \| `"B"`), `duration_ms` (`int`), `size_bytes` (`int`). |

```json
{
  "generated_at": "2026-12-30T14:27:17.041175+00:00",
  "voices": { "voice_a": "en-US-AndrewNeural", "voice_b": "en-US-AvaNeural", "voice_ex": "en-US-AndrewNeural" },
  "rates": { "flashcard": "-8%", "flashcard_example": "-3%", "shadowing": "-5%", "paragraph": "-8%" },
  "encoding": { "normalized_with_ffmpeg": true, "codec": "mp3", "channels": 1, "sample_rate_hz": 24000, "bitrate_kbps": 48 },
  "totals": { "files": 1944, "size_bytes": 37417896, "duration_ms": 6159528 },
  "items": {
    "C01_T01_L01_FC01.mp3": { "path": "C01/C01_T01_L01_FC01.mp3", "type": "flashcard", "lesson_id": "C01_T01_L01", "speaker": "A", "duration_ms": 1920, "size_bytes": 11757 },
    "C01_T01_L01_FC01_ex.mp3": { "path": "C01/C01_T01_L01_FC01_ex.mp3", "type": "flashcard_example", "lesson_id": "C01_T01_L01", "speaker": "A", "duration_ms": 3192, "size_bytes": 19389 },
    "C01_T01_L01_SH01.mp3": { "path": "C01/C01_T01_L01_SH01.mp3", "type": "shadowing", "lesson_id": "C01_T01_L01", "speaker": "A", "duration_ms": 4032, "size_bytes": 24429 },
    "C01_T01_L01_PA01.mp3": { "path": "C01/C01_T01_L01_PA01.mp3", "type": "paragraph", "lesson_id": "C01_T01_L01", "speaker": "A", "duration_ms": 15936, "size_bytes": 95853 }
  }
}
```

### 3.4. `validation_report.json` (QA / CI)

Chứa `schema_version`, `validated_at`, `chapters_exported`, `totals`, `summary` (`error_count`, `warning_count`, `duplicate_word_count`, `orphan_count`, `passed: bool`) và 3 mảng chi tiết `errors[]`, `warnings[]`, `duplicates[]`. Pipeline chỉ đạt chuẩn phát hành (và pass `--strict`) khi `summary.passed == true` (`error_count == 0`).

---

## 4. Chuẩn âm thanh & Quy ước tốc độ phát (`1.0x`)

- **Định dạng chuẩn hóa:** MP3 **mono (`1` kênh), `24000 Hz`, `48 kbps`** (chuyển mã qua `ffmpeg` + `libmp3lame`).
- **Bộ giọng đọc offline cố định (xác nhận từ `audio_manifest.json`):**
  - `voice_a`: `en-US-AndrewNeural` (`flashcard`, `Speaker A` của `shadowing`, `paragraph`)
  - `voice_b`: `en-US-AvaNeural` (`Speaker B` của `shadowing`)
  - `voice_ex`: `en-US-AndrewNeural` (`flashcard_example`)
- **Tốc độ TTS gốc (`1.0x`) theo nhóm:** `flashcard: -8%` | `flashcard_example: -3%` | `shadowing: -5%` | `paragraph: -8%`.
- **Chính sách tốc độ phát trên thiết bị đầu cuối:**
  - Chỉ lưu trữ **1 bộ MP3 gốc duy nhất** (không nhân bản nhiều file theo tốc độ).
  - App Flutter và Kit ESP32 kéo tốc độ thời gian thực khi phát theo dải chuẩn: **`0.85x | 1.0x | 1.25x`** (tùy chọn mở rộng thêm `1.5x`).
  - **Không dùng mức `0.75x`:** vì bản thu gốc đã giảm nhẹ `-3%` đến `-8%` sẵn; nhân `0.75x` sẽ kéo tốc độ thực xuống khoảng `0.69x` (với nhóm `-8%`), gây kéo âm/méo tiếng rõ rệt.

---

## 5. Hướng dẫn tích hợp nhanh cho 3 nền tảng

### 5.1. App Flutter (`mobile_app/`)
- **Phát & đổi tốc độ:** dùng `just_audio` (`player.setSpeed(playbackSpeed)`); tính lại thời lượng hiển thị và thanh tiến trình theo `effective_ms = duration_ms / playback_speed`.
- **UX Flashcard:** mặt trước gắn nút phát `audio_file` (`word_en`); mặt sau tách **2 nút phát độc lập** cho `audio_file` (từ vựng) và `example_audio_file` (câu ví dụ `example_en`).
- **Lưu cấu hình & phân phối gói:** lưu `playback_speed` cục bộ (`SharedPreferences`/local storage). Giai đoạn test Chương 1–2 nhúng trực tiếp qua Flutter assets (`~36.7 MiB`); khi mở rộng đủ 10 chương (`~183.5 MiB`) chuyển sang tải gói theo từng chương về bộ nhớ cục bộ.

### 5.2. Firmware ESP32-P4/C6 (`firmware/`)
- **Truy xuất MicroSD:** mở trực tiếp theo đường dẫn ghép sẵn `<root>/audio/C<02d>/<filename>` dựa vào `chapter` và `audio_file`/`example_audio_file`; tuyệt đối không quét liệt kê toàn bộ thư mục khi đang phát.
- **Parse JSON (`cJSON`):** đọc từng bài từ `lessons/<Lesson_ID>.json` (~8–9 KB/file); giải phóng cây `cJSON` ngay sau khi chép sang struct cố định để tránh phân mảnh Internal SRAM, ưu tiên đặt buffer giải mã/framebuffer ở PSRAM.
- **Chuỗi xử lý âm thanh:** `MP3 (mono 24 kHz 48 kbps)` → giải mã sang `PCM 16-bit 24 kHz mono` → qua thư viện `Sonic` time-stretch (bỏ qua khi `playback_speed == 1.0`) → nhân bản sang 2 kênh L/R (stereo interleaved) xuất I2S tới DAC `PCM5102A`.
- **Hiển thị LVGL & FAT32:** font LVGL phải đóng gói đủ tập glyph **tiếng Việt có dấu** và ký tự **IPA** (Unicode Latin Extended + IPA Extensions `U+0250–U+02AF` + ký hiệu trọng âm `ˈ`, `ˌ`, `ː`). Khi dự toán dung lượng thẻ MicroSD, lưu ý FAT32 với cluster `16–32 KB` sẽ tạo phần dư cluster (slack space) lớn cho các file nhỏ (`flashcard` trung bình `11.6 KiB`, `flashcard_example` `16.6 KiB`): bộ Ch01–Ch02 (`35.7 MiB` thô) có thể chiếm ~`50–65 MiB` trên thẻ; bộ 10 chương (`~184 MiB` thô) nên dự phòng tối thiểu `~350–400 MiB`.

### 5.3. Backend mở rộng (`backend/`)
- **Tách kênh điều khiển & tải dữ liệu:**
  - **MQTT:** chỉ truyền bản tin JSON nhẹ (chọn `lesson_id`, cập nhật `playback_speed`, đổi `voice`, báo cáo tiến độ học/điểm shadowing).
  - **HTTP REST:** phục vụ tải nhị phân `.mp3` và gói JSON theo chương (hỗ trợ `Range` / resume cho ESP32).
- **Cache-aside đổi giọng online trên MicroSD:** giữ nguyên thư mục offline mặc định `/audio/Cxx/<file>` không ghi đè; khi người dùng đổi giọng online, cache file mới tải về vào `/audio/<voice>/Cxx/<file>` (ví dụ `/audio/en-US-JennyNeural/C01/C01_T01_L01_FC01.mp3`) để tra cứu cache-first và dễ dọn dẹp theo chính sách LRU.

---

## 6. Kiểm tra chất lượng (QA) & Tái tạo dữ liệu

### 6.1. Lệnh tái tạo dữ liệu

```bash
# 1. Xuất JSON chỉ đọc từ Google Sheets + chạy QA tự động (--strict trả exit != 0 nếu có lỗi)
backend/content_pipeline/.venv/bin/python backend/content_pipeline/export_data.py \
  --chapters 1,2 --credentials <path-to-service-account.json> --strict

# 2. Sinh MP3 chuẩn hóa mono 24kHz/48kbps (tự bỏ qua file đã tồn tại để resume)
backend/content_pipeline/.venv/bin/python backend/content_pipeline/generate_audio.py \
  --chapters 1,2 --include-examples
```

### 6.2. Bảng kết quả kiểm chứng thực tế (Chương 1–2)

| Hạng mục | Số lượng | Dung lượng thô | Thời lượng | Trạng thái QA |
| :--- | :---: | :---: | :---: | :--- |
| Bài học (`lessons/*.json`) | 72 (Ch01: 36, Ch02: 36) | 578.89 KiB | — | `errors = 0`, `warnings = 0`, `duplicates = 0`, 0 trường rỗng |
| Metadata (`manifest` + `validation` + `audio_manifest`) | 3 file | 455.90 KiB | — | Khớp 100% giữa JSON, `audio_manifest.json` và đĩa |
| Audio `flashcard` (`word_en`) | 720 file | 8.18 MiB | 23.35 phút | `1,200–3,768 ms`, avg `11.63 KiB`, 0 file 0 byte |
| Audio `flashcard_example` (`_ex.mp3`) | 720 file | 11.68 MiB | 33.54 phút | `1,920–3,840 ms`, avg `16.61 KiB`, 0 file 0 byte |
| Audio `shadowing` (`A`: 215, `B`: 217) | 432 file | 10.01 MiB | 28.88 phút | `2,736–5,496 ms`, avg `23.74 KiB`, 0 file 0 byte |
| Audio `paragraph` | 72 file | 5.82 MiB | 16.89 phút | `11,808–17,208 ms`, avg `82.72 KiB`, 0 file 0 byte |
| **Tổng Audio (`C01`: 972 / `17.83 MiB`, `C02`: 972 / `17.85 MiB`)** | **1.944 file** | **35.68 MiB (`37.42 MB`)** | **102.66 phút** | **0 thiếu, 0 lệch size, 0 file 0 byte** |

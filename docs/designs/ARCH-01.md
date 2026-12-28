# ARCH-01 — Kiến trúc tổng thể & Contract chung (Smart Study Hub)

- **Trạng thái:** `[x] DONE` (Đã duyệt có điều kiện & cập nhật) | **Ngày:** `2026-12-27` | **Schema:** `v1`

## 1. Mục tiêu & Phạm vi

- **Làm gì (Scope):**
  - **Mobile App (Flutter):** Sinh QR cấu hình Wi-Fi cho Hub, upload PDF, xem bài học 3 bước (1. Từ vựng & Ngữ cảnh → 2. Hội thoại Shadowing → 3. Luyện tập & Đánh giá), điều khiển shadowing và xem trạng thái Online/Offline + điểm phát âm của Hub.
  - **Backend AI & Media (FastAPI + Redis Worker + EMQX):** API nhẹ (`< 200 ms`) nhận upload/tra job/phục vụ gói bài học; Worker bất đồng bộ chạy RAG PDF → kịch bản 3 bước → Qwen3-TTS → FFmpeg đóng gói Audio/MJPEG/Lip-sync + `manifest.json`, cache theo SHA-256.
  - **Smart Study Hub (ESP32-P4 + ESP32-C6 Wi-Fi):** Cấu hình Wi-Fi qua QR, tải gói bài học về MicroSD (HTTP Range resume), phát **offline** Video MJPEG (HW JPEG Decoder) đồng bộ Audio I2S + phụ đề karaoke (LVGL), nhận phím IR (SmartRemote-V2 qua RMT) & lệnh MQTT, thu âm I2S + chấm phát âm Edge AI cục bộ (int8/ESP-NN) và đồng bộ điểm.
- **KHÔNG làm gì (Non-Goals):**
  - Không stream audio/video trực tiếp từ Cloud khi học (mọi gói phải tải về MicroSD để phát offline).
  - Không chạy LLM/TTS/Lip-sync trên ESP32-P4.
  - Không làm Auth đa tenant/OAuth2/thanh toán/mạng xã hội (chỉ dùng `X-API-Key` + `device_id` trong LAN/VPN).
  - Không dùng gRPC/GraphQL/Kafka/K8s; không nhận DOCX/EPUB/OCR ảnh scan ở v1 (chỉ PDF có text layer, `<= 20 MB`, `<= 30 trang`).

## 2. REST API Contract (App ↔ Backend & Hub ↔ Backend)

- Base URL: `/api/v1` | Header: `X-API-Key: <token>` | Mã lỗi: `400`, `404`, `413`, `422`, `500`.
- Format lỗi thống nhất:

```json
{"error":{"code":"INVALID_PDF","message":"PDF rỗng hoặc không có text layer"}}
```

1. **`POST /api/v1/lessons/upload`** (`multipart/form-data`: `file` PDF `<= 20 MB`, `title?`, `media_mode` = `audio_only|mjpeg_video|lipsync_video`, `source_video?`):
   - Băm SHA-256(`file` + `media_mode`). Cache hit → `200 OK` (`cache_hit: true, status: "completed"`); miss → đẩy Redis Worker, trả `202 Accepted` (`< 200 ms`):

```json
{"job_id":"job_9f2a","lesson_id":"les_a1b2c3","content_hash":"e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855","cache_hit":false,"status":"queued"}
```

2. **`GET /api/v1/jobs/{job_id}`** — Trạng thái: `queued|rag_script|tts_audio|media_pack|completed|failed`:

```json
{"job_id":"job_9f2a","lesson_id":"les_a1b2c3","status":"tts_audio","progress":55,"error":null,"updated_at":"2026-12-27T09:15:00Z"}
```

3. **`GET /api/v1/lessons?limit=20&offset=0`** — Danh sách bài học:

```json
{"items":[{"lesson_id":"les_a1b2c3","title":"Daily Standup","media_mode":"mjpeg_video","duration_ms":185000,"package_size_bytes":14205000,"status":"ready","created_at":"2026-12-27T09:10:00Z"}],"total":1}
```

4. **`GET /api/v1/lessons/{lesson_id}`** — Chi tiết bài học 3 bước cho App:

```json
{"lesson_id":"les_a1b2c3","title":"Daily Standup","media_mode":"mjpeg_video","duration_ms":185000,"manifest_url":"/api/v1/lessons/les_a1b2c3/package/manifest.json","manifest_sha256":"7d8f9c2a4b6e1d0f3a5c7e9b1d3f5a7c9e0b2d4f6a8c0e2a4b6d8f0c2e4a6b8d","step1_vocab":[{"word":"standup","ipa":"/ˈstænd.ʌp/","meaning":"họp nhanh đầu ngày","example":"We have a daily standup."}],"step2_dialogue":[{"seg_id":1,"speaker":"Alice","text":"Good morning everyone.","start_ms":1200,"end_ms":3850}],"step3_practice":[{"prompt":"Lặp lại câu chào và nêu tiến độ","target_seg_ids":[1,2]}]}
```

5. **`GET /api/v1/lessons/{lesson_id}/package/{filepath}`** — Hub tải từng file theo `manifest.json` (`manifest.json`, `audio.wav`, `video.mjpeg`, `video.idx`, `subs.json`, `thumb.jpg`). Hỗ trợ `Range: bytes=<offset>-` → trả `206 Partial Content` (hoặc `200 OK`) kèm `Accept-Ranges: bytes`, `Content-Length`, `Content-Range`, `ETag`, `X-File-SHA256`.
   - *Lý do:* ESP32-P4 ghi thẳng ra MicroSD qua buffer `4 KB`, không tốn RAM giải nén `.zip`, không tốn x2 dung lượng thẻ và resume chính xác từng byte bị đứt.

6. **`GET /api/v1/devices/{device_id}/scores?lesson_id=&limit=50`** — Lịch sử điểm phát âm (Backend subscribe MQTT `event/score` và lưu DB):

```json
{"device_id":"hub_01","items":[{"score_id":"sc_991","lesson_id":"les_a1b2c3","seg_id":4,"overall":86,"fluency":84,"accuracy":88,"duration_ms":2450,"ts":1766827120}],"total":1}
```

7. **`GET /api/v1/devices`** — Mobile App khám phá danh sách Hub từ trạng thái MQTT mà Backend thu thập (`online`, `fw`, `sd_free_mb`, `last_seen`):

```json
{"items":[{"device_id":"hub_01","online":true,"fw":"1.0.0","sd_free_mb":12400,"last_seen":"2026-12-27T09:20:00Z"}],"total":1}
```

## 3. MQTT Contract (App ↔ EMQX ↔ Hub)

- Broker: EMQX (`1883` LAN / `8883` TLS) | Prefix: `ssh/v1/{device_id}/...`.
- | Topic | Hướng | QoS | Retain | Mục đích |
  |---|---|---|---|---|
  | `ssh/v1/{device_id}/status` | Hub → App/BE | 1 | `true` | Trạng thái Online/Offline (LWT) & playback hiện tại |
  | `ssh/v1/{device_id}/cmd/playback` | App → Hub | 1 | `false` | Lệnh shadowing (`play/pause/stop/select_lesson/seek_seg/repeat_ab/set_speed/set_mode`) |
  | `ssh/v1/{device_id}/cmd/sync` | App/BE → Hub | 1 | `false` | Lệnh tải/xóa gói bài học (`download_lesson`, `delete_lesson`) |
  | `ssh/v1/{device_id}/event/sync` | Hub → App/BE | 0/1 | `false` | Tiến độ tải mỗi 10% (`downloading/verifying/ready/failed`) |
  | `ssh/v1/{device_id}/event/score` | Hub → App/BE | 1 | `false` | Đồng bộ điểm phát âm Edge AI (queue `/sdcard/pending_scores.jsonl` nếu offline) |

- **`status` (LWT đăng ký khi connect):**

```json
{"online":false,"ts":0,"reason":"lwt"}
```

- **`status` (Online/State):**

```json
{"online":true,"fw":"1.0.0","state":"playing","lesson_id":"les_a1b2c3","media_mode":"mjpeg_video","seg_id":4,"speed":1.0,"sd_free_mb":12400,"rssi":-58,"ts":1766827000}
```

- **`cmd/playback`** (`speed` chỉ nhận `0.75 | 1.0 | 1.25`; `end_seg_id` tùy chọn cho `repeat_ab`, mặc định bằng `seg_id`; `set_mode` chỉ chuyển đổi trong `available_modes` của gói bài học):

```json
{"cmd_id":"c_01","action":"repeat_ab","lesson_id":"les_a1b2c3","seg_id":4,"end_seg_id":5,"loop":true,"speed":1.0,"media_mode":"mjpeg_video"}
```

- **`cmd/sync`** (`manifest_sha256` là chuỗi hex SHA-256 đầy đủ 64 ký tự của `manifest.json`):

```json
{"cmd_id":"s_01","action":"download_lesson","lesson_id":"les_a1b2c3","manifest_url":"http://192.168.1.10:8000/api/v1/lessons/les_a1b2c3/package/manifest.json","manifest_sha256":"7d8f9c2a4b6e1d0f3a5c7e9b1d3f5a7c9e0b2d4f6a8c0e2a4b6d8f0c2e4a6b8d"}
```

- **`event/sync`:**

```json
{"cmd_id":"s_01","lesson_id":"les_a1b2c3","status":"downloading","progress":60,"error":null}
```

- **`event/score`:**

```json
{"score_id":"sc_991","lesson_id":"les_a1b2c3","seg_id":4,"overall":86,"fluency":84,"accuracy":88,"duration_ms":2450,"ts":1766827120}
```

## 4. Định dạng mã QR cấu hình Wi-Fi (App → Hub)

- JSON tối giản (`< 200 bytes` → QR Version `<= 6`, ECC `M`) để giải mã nhanh bằng `quirc` trên ESP32-P4:

```json
{"v":1,"s":"HomeWiFi","p":"Secret123","b":"192.168.1.10:8000","m":"192.168.1.10:1883","k":"ssh_dev_key"}
```

- Key: `v` (schema `1`), `s` (SSID `<= 32 B`), `p` (mật khẩu `<= 64 B`, rỗng nếu open), `b` (Backend `host:port`), `m` (EMQX `host:port`), `k` (API/MQTT key `<= 32` ký tự).
- Hub lưu NVS, kết nối Wi-Fi (ESP32-C6) + MQTT rồi báo kết quả trên TFT. Fallback khi chưa gắn camera: nhận đúng chuỗi JSON này qua Serial/SoftAP.

## 5. Chuẩn gói bài học trên MicroSD (`manifest.json`, `schema_version: 1`)

- Thẻ MicroSD FAT32 (cluster `32 KB`), mount tại `/sdcard`:

```text
/sdcard/
├── index.json                  # Danh mục bài học đã sẵn sàng cục bộ
├── pending_scores.jsonl        # Hàng đợi điểm Edge AI chưa gửi MQTT
└── lessons/{lesson_id}/
    ├── manifest.json           # Metadata + SHA-256 từng file
    ├── audio.wav               # Bắt buộc: PCM 16-bit, 16 kHz, Mono (32 KB/s)
    ├── video.mjpeg             # Tùy chọn: Baseline JPEG 4:2:0 (480x272@15 hoặc 320x320@15)
    ├── video.idx               # Tùy chọn: nhị phân 8 B/frame (uint32 offset, uint32 len)
    ├── subs.json               # Phụ đề + timestamp từng từ (karaoke)
    └── thumb.jpg               # Ảnh bìa <= 320x180
```

- *Ghi chú:* `audio.wav` `16 kHz` phát thẳng I2S và khớp trực tiếp tần số đầu vào Edge AI (không cần resample). `video.idx` giúp tua / lặp A-B đạt `O(1)`.
- **`manifest.json`** (`video` đặt `null` khi `audio_only`; `max_frame_bytes <= 65536`):

```json
{"schema_version":1,"lesson_id":"les_a1b2c3","title":"Daily Standup","media_mode":"mjpeg_video","available_modes":["audio_only","mjpeg_video"],"duration_ms":185000,"audio":{"file":"audio.wav","sample_rate":16000,"channels":1,"bits":16,"bytes":5920044,"sha256":"aa11..."},"video":{"file":"video.mjpeg","index_file":"video.idx","width":480,"height":272,"fps":15,"frame_count":2775,"max_frame_bytes":58432,"bytes":8150000,"sha256":"bb22..."},"subtitles":{"file":"subs.json","bytes":18420,"sha256":"cc33..."},"thumbnail":{"file":"thumb.jpg","bytes":14200,"sha256":"dd44..."}}
```

- **`subs.json`** (karaoke highlight từng từ trên LVGL):

```json
{"schema_version":1,"lesson_id":"les_a1b2c3","segments":[{"seg_id":1,"speaker":"Alice","start_ms":1200,"end_ms":3850,"text":"Good morning everyone.","words":[{"w":"Good","s":1200,"e":1550},{"w":"morning","s":1560,"e":2100},{"w":"everyone.","s":2120,"e":3850}]}]}
```

## 6. Phác thảo Phần cứng & Tài nguyên ESP32-P4

- Đặc thù: Dual RISC-V `400 MHz` + PIE SIMD, **768 KB Internal SRAM**, **16/32 MB PSRAM**, HW JPEG Codec, MIPI-DSI/CSI, SDMMC 4-bit; **không tích hợp Wi-Fi** → ghép **ESP32-C6 qua ESP-Hosted SDIO**.

```text
[SmartRemote-V2]--(IR 38kHz)--> [RMT]
[Mobile App] <--MQTT/HTTP--> [Backend+EMQX] <--Wi-Fi--> [ESP32-C6] <--SDIO1--> [ESP32-P4]
                                                                                 |-- MIPI-DSI -> TFT 800x480 + Touch
                                                                                 |-- SDMMC0 4b -> MicroSD
                                                                                 |-- I2S + PA  -> Loa / Mic
                                                                                 |-- MIPI-CSI  -> Camera QR (tùy chọn)
```

- **Pinout dự kiến** (tham chiếu ESP32-P4-Function-EV-Board, gom vào `board_pins.h` ở `FW-01`):

| Khối | Giao tiếp | Chân GPIO dự kiến |
|---|---|---|
| TFT LCD + Touch | MIPI-DSI (hoặc RGB565) | DSI dedicated; `LCD_RST`=27, `BL`=26; I2C Touch `SDA`=7, `SCL`=8 |
| MicroSD | SDMMC Slot 0 (4-bit) | `CLK`=43, `CMD`=44, `D0..D3`=39..42, `CD`=45 |
| Wi-Fi ESP32-C6 | SDIO Slot 1 (ESP-Hosted) | `CLK`=18, `CMD`=19, `D0..D3`=14..17, `RST`=54 |
| Audio Codec/Amp+Mic | I2S Full-duplex | `MCLK`=13, `BCLK`=12, `WS`=10, `DOUT`=9, `DIN`=11, `PA_EN`=53 |
| IR RX (SmartRemote-V2) | RMT 38 kHz (NEC) | `IR_RX`=32 |
| Camera QR (tùy chọn) | MIPI-CSI | CSI dedicated; dùng chung I2C `SDA`=7, `SCL`=8 |

- **Dự toán bộ nhớ** (tổng SRAM `< 60%`, PSRAM `< 40%`; cấm `malloc/free` trong vòng lặp nóng):

| Vùng nhớ | Thành phần | Dự toán | Tỷ lệ |
|---|---|---|---|
| **Internal SRAM (768 KB)** | FreeRTOS/Stacks (96) + ESP-Hosted/LwIP/MQTT/HTTP (110) + DMA desc & FATFS (48) + I2S DMA TX/RX (8) + Static Ring Buf Audio/Mic (48) + RMT/LVGL hot (64) | **~374 KB** | **~49%** |
| **PSRAM (16 MB min)** | Double FB 800×480 RGB565 (1.50 MB) + MJPEG Ring 4×64 KB (0.25 MB) + HW JPEG Out x2 480×272 RGB565 (0.50 MB) + LVGL Fonts/Subs (0.50 MB) + Edge AI Model int8/Arena/MFCC (2.63 MB) | **~5.5 MB** | **~34%** |

*(Buffer camera QR khi pairing dùng chung vùng nhớ video decode vì không chạy đồng thời.)*

- **Băng thông Media ước tính:** Audio `32 KB/s` + Video MJPEG 15 fps (`~400 KB/s` tb, max `960 KB/s`) = `~0.43 MB/s` << `10–18 MB/s` (SDMMC 4-bit).
- **Phân chia Core 0 / Core 1 & Task Priority:**

| Core | Task (Priority) | Nhiệm vụ |
|---|---|---|
| Core 0 (I/O & Net) | `task_ir_input` (P7), `task_sd_reader` (P6), `task_net_mqtt` (P5), `task_http_dl` (P4) | Giải mã IR, đọc Audio/MJPEG/idx, MQTT/LWT, tải Range resume |
| Core 1 (Media & AI) | `task_audio_io` (P8), `task_video_dec` (P6), `task_lvgl_ui` (P5), `task_edge_ai` (P4) | Audio-master clock + time-stretch `sonic`, HW JPEG, UI/karaoke, chấm điểm theo lượt |

## 7. Rủi ro, Xử lý lỗi & Kế hoạch kiểm thử

| Rủi ro | Cơ chế phòng ngừa / xử lý |
|---|---|
| Rút nóng MicroSD khi đang phát | Kiểm tra `CD` + lỗi I/O FATFS → dừng pipeline sạch, giải phóng handle, hiện thông báo LVGL, không panic |
| Đứt mạng khi tải gói bài học | Ghi file tạm `*.part`, resume bằng `Range: bytes=<size>-`, verify `manifest_sha256` (64 hex) & SHA-256 từng file trước khi `rename` nguyên tử |
| Méo giọng khi phát tốc độ `0.75 / 1.25` | Bắt buộc dùng time-stretch giữ nguyên cao độ (thư viện C `sonic` trong `task_audio_io`), **không** đổi trực tiếp I2S sample rate |
| Lệch A/V khi tua hoặc lặp A-B | Audio-master clock (`task_audio_io`), seek `video.idx` `O(1)`, drop frame nếu video trễ `> 40 ms` |
| Nghẽn SDMMC khi vừa tải vừa phát | Tự tạm dừng `task_http_dl` khi trạng thái Hub là `playing` hoặc `recording` |
| Loa vọng vào Mic khi chấm điểm | Chạy luân phiên Listen → Beep → Record; mute I2S TX & hạ `PA_EN` khi thu âm |
| Quá tải Backend (TTS/Lip-sync) | Redis Worker `concurrency=1`, cache SHA-256, giới hạn PDF `<= 20 MB` / `<= 30 trang` |

- **Tiêu chí nghiệm thu cổng `[D]` cho `ARCH-01`:**
  1. Contract REST, MQTT, QR và `manifest.json` khớp 100% với `APP-01/02`, `BE-01/02/03`, `FW-01..04`, `AI-01/02`.
  2. Mọi JSON mẫu parse hợp lệ; tài nguyên ESP32-P4 giữ SRAM `< 60%`, PSRAM `< 40%`, băng thông `< 1 MB/s`.
  3. Độ dài tài liệu gọn (`<= 300 dòng`), không over-engineering; chỉ khởi tạo code sau khi Reviewer duyệt.


# Skill: ESP32-P4 Firmware (`firmware/hub_esp32p4/`)

- Môi trường: ESP-IDF v5.x, FreeRTOS, LVGL, Hardware JPEG Codec, SDMMC 4-bit, I2S, RMT (IR RX đồng bộ SmartRemote-V2).
- Phân bổ tài nguyên cứng:
  - PSRAM: Framebuffer MIPI-DSI/RGB TFT, buffer giải mã MJPEG, tensor Edge AI.
  - Internal SRAM: DMA descriptor, ISR, cấu trúc dữ liệu nóng.
  - Core 0: Wi-Fi/MQTT/HTTP/SDMMC I/O. Core 1: LVGL UI, HW JPEG Decode, Edge AI.
- Kỷ luật code: Cấm `malloc/free` trong vòng lặp nóng; dùng static ring buffer; 1 file <= 300 dòng, 1 hàm <= 50 dòng.
- Chuẩn test bắt buộc trước `[R]`: `idf.py build` (0 warning ở code dự án), soak test >= 10 phút với heap delta = 0, không kích hoạt watchdog.

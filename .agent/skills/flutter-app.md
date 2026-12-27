
# Skill: Flutter Mobile App (`mobile_app/`)

- Kiến trúc bắt buộc: Tách 3 lớp `presentation/` (UI), `state/` (Riverpod/Bloc), `data/` (Repository Interface + Mock/Remote implementation).
- Contract-First: Mọi model dữ liệu phải khớp 100% với REST & MQTT Contract trong `docs/designs/ARCH-01.md`.
- Luồng cốt lõi: Sinh mã QR cấu hình Wi-Fi, upload PDF, xem bài học 3 bước, điều khiển Shadowing, hiển thị trạng thái Online/Offline của Hub.
- Chuẩn test bắt buộc trước `[R]`: `flutter analyze` (0 lỗi), `flutter test` pass cho tầng state/parser, test kịch bản mất mạng không crash.

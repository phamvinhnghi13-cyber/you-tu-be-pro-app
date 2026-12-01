# YouTube Pro VN v4.0 — Bản Build GitHub Hoàn Chỉnh

## Thành phần trong gói `YouTube-Pro-VN-GitHub-v4.zip`
- `.github/workflows/build-apk.yml`: Workflow GitHub Actions tự động biên dịch file `YouTube-Pro-VN.apk` (tích hợp `MediaBgService.java` chạy nền tắt màn hình, `AndroidYT` nguồn YouTube gốc 0 quảng cáo, `AndroidVoice` giọng nói tiếng Việt và `AndroidBG` cửa sổ nổi PiP ngoài app).
- `index.html`: Ứng dụng hoàn chỉnh v4.0 gồm giao diện chuẩn YouTube Premium Sáng/Tối, vuốt xuống thu nhỏ cửa sổ nổi **P Xem tiếp**, Đăng ký & Đăng nhập đa tài khoản (SHA-256), trang **Bạn** (*Video đã xem, Watch later, Video đã thích, Video Shorts đã lưu*), màn hình **Cài đặt** đầy đủ 18 mục chuẩn YouTube và kết nối CSDL Online.
- `icon.png`: Biểu tượng ứng dụng riêng (512×512 PNG).
- `supabase_schema.sql`: Script SQL đầy đủ tạo **12 bảng + 4 hàm RPC** chạy CSDL Online 24/7 trên Supabase.

## Cách đưa lên GitHub để build APK
1. Giải nén file `YouTube-Pro-VN-GitHub-v4.zip`.
2. Đẩy toàn bộ file (bao gồm thư mục `.github`) lên Repository GitHub của bạn.
3. Chờ tab **Actions** chạy xong (~2–3 phút) báo dấu tích xanh, sau đó tải `YouTube-Pro-VN.apk` trong mục **Releases**.

## Kích hoạt CSDL Online (Supabase)
1. Mở **SQL Editor** trên Supabase → dán toàn bộ nội dung file `supabase_schema.sql` → bấm **Run**.
2. Vào **Cài đặt → Quyền riêng tư & Dữ liệu → Kết nối CSDL Online** trong app để nhập Project URL và Anon Public Key.

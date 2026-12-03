# Giao diện theo vai trò — phiên bản 0.1.10

Ứng dụng vẫn dùng một project Flutter và project Supabase hiện có. Không cần
migration hoặc thay đổi Edge Function cho bản này.

## Điều hướng

- Khách chưa đăng nhập và khách hàng dùng giao diện cửa hàng hiện có.
- Admin đăng nhập hoặc khôi phục phiên sẽ vào `/admin`.
- Năm tab admin: Tổng quan, Sản phẩm, Danh mục, Đơn hàng, Người dùng.
- Các trang thêm/sửa và chi tiết giữ thanh điều hướng admin, chọn đúng tab cha.
- Đăng xuất ở góc trên phải; hủy đăng xuất trở lại khu vực của vai trò hiện tại.
- Admin không đi qua trang Tài khoản khách hàng. Màn admin không có nút vào shop.

## Xác định quyền

Router dùng `accountAccessProvider`, lấy quyền qua RPC `get_my_access` trên
Supabase. `/workspace` là màn chờ khi chưa xác định quyền của tài khoản hiện tại.
Lỗi mạng có nút kiểm tra lại; không giả định tài khoản là admin.
Danh mục công khai đã lưu vẫn có thể mở khi kiểm tra tài khoản bị lỗi mạng.

Khi đổi tài khoản, kết quả quyền phải khớp ID người đang đăng nhập. Một lần làm
mới quyền nền của cùng tài khoản không chuyển khỏi form hoặc xóa bản nháp.
Khách hàng mở đường dẫn `/admin/**` được chuyển về Tài khoản. Các guard,
RLS và kiểm tra RPC phía Supabase tiếp tục bảo vệ thao tác backend.

Tổng quan đọc danh sách sản phẩm không lọc, danh mục và tồn biến thể hiện có.
Khi chưa tải được dữ liệu, hiển thị trạng thái lỗi/chờ thay vì số liệu giả.

## Kiểm tra trên Android

1. Cài đè APK 0.1.10, đăng nhập tài khoản được cấp role `admin`.
2. Kiểm tra vào thẳng Tổng quan; bấm đủ năm tab, không có navigation khách hàng.
3. Sản phẩm: tìm, mở sửa, kiểm tra size/màu/tồn, quay lại danh sách.
4. Danh mục: mở sửa; trên web thử tải lại URL sửa để kiểm tra dữ liệu vẫn được tải.
5. Đơn hàng: mở chi tiết và cập nhật đơn thử theo trạng thái cho phép.
6. Người dùng: tìm một tài khoản khách thử và mở chi tiết.
7. Đóng/mở app: giữ đúng giao diện admin. Thử hủy rồi xác nhận đăng xuất.
8. Đăng nhập khách hàng: giao diện mua sắm cũ, không có menu quản trị.

## Kiểm thử tự động

`flutter analyze --no-pub`

`flutter test --no-pub`

Kiểm thử điều hướng nằm ở `test/features/admin/admin_integration_test.dart`:
đăng nhập, khôi phục phiên, năm tab, deep link, đổi tài khoản, lỗi quyền,
đăng xuất, bản nháp khi làm mới quyền và cỡ chữ lớn trên màn hình nhỏ.

Xuất ảnh fixture để kiểm tra bố cục (không phải bằng chứng đăng nhập cloud):

```powershell
flutter test --no-pub --dart-define=CAPTURE_ADMIN_UI=true test/features/admin/admin_integration_test.dart --plain-name 'Restored admin opens overview; all five tabs show management content'
```

Ảnh mặc định nằm trong `build/admin-preview/`; có thể đặt thư mục bằng
`--dart-define=ADMIN_UI_OUTPUT=<thu-muc>`.

# [S2-Q06/Q08] Yêu thích, đánh giá sau mua và admin người dùng

Nguồn: https://github.com/QuanLV2k5/smart-fashion-shopping-app/issues/18

Bản lưu trước khi chốt ngày 03/12/2026; trạng thái lúc lưu: open.

## Lịch và trách nhiệm

Quân triển khai UI theo Figma + repository/migration/backend; Hải review, Phúc kiểm thử điều kiện đơn hoàn tất. WBS 3.1, task Q06/Q08. Hạn bản đầu 21/11, retest 22–23/11; release đầy đủ 25/11. Forecast 8–10h, chưa có Actual/SP. Theo R4/PR #16.

## Phụ thuộc

Auth/Profile/catalog S1; schema trạng thái đơn COD do Phúc chốt 18/11. Làm favorite và admin users song song, nối điều kiện review sau khi đơn hoàn tất có dữ liệu. Không sửa contract đơn tùy ý.

## Tiêu chí chấp nhận

- [ ] Danh sách yêu thích thêm/xóa/empty/error, dữ liệu Supabase tách tài khoản; mở đúng sản phẩm và cập nhật khi ẩn/hết hàng.
- [ ] Danh sách đánh giá và form sau mua theo Figma; backend kiểm tra chính caller đã mua sản phẩm trong đơn hoàn tất; chặn người chưa mua/đơn chưa hoàn tất, chốt quy tắc chống đánh giá trùng.
- [ ] Admin xem danh sách/chi tiết người dùng và quản lý trạng thái truy cập trong phạm vi cơ bản, xác nhận thao tác; kiểm tra quyền server. Người thường không tự nâng quyền/đọc hồ sơ trái phép.
- [ ] UI loading/empty/validation/error/retry và guard route; logout/đổi tài khoản không lộ state người trước.
- [ ] Test RLS/role/ownership/điều kiện review trên backend, UI hành vi chính; evidence build/cloud và ca bị từ chối.

## Done

PR nhỏ Refs Issue, một người khác approve, CI tại HEAD đạt; migration review trước áp dụng, key đặc quyền chỉ server. Không nhúng service_role vào Flutter. Ghi actual và link test/ảnh; không gọi hoàn tất nếu chỉ có UI/mock.

# Giao diện cửa hàng và đánh giá có duyệt — 0.1.12

## Thay đổi giao diện

- Trang chủ: tìm kiếm, banner gọn, Mới về, bán chạy và các nhóm sản phẩm.
- Sáu sản phẩm demo được gắn Mới về: SF14, SF16, SF19, SF23, SF31, SF35.
  Nhãn có hạn 14 ngày; sản phẩm mới tạo được gắn tự động. Danh sách ưu tiên
  lượt nhập mới hơn, không thay ngày tạo hoặc giả lập doanh số.
- Navigation khách: Trang chủ / Khám phá / AI Stylist / Yêu thích / Tài khoản.
- Giỏ hàng dùng icon và badge số lượng.
- Đơn mua: ảnh snapshot, biến thể, tổng tiền, màu trạng thái và tiến trình.
  Đang xử lý gồm pending/confirmed; Đang giao là shipping; Đã giao là completed.
  Chỉ đổi tên hiển thị completed, không đổi dữ liệu trạng thái trong database.
- Tài khoản có lối tắt vào các nhóm đơn. Checkout và chi tiết dùng chung thẻ ảnh.

## Đánh giá

1. Chỉ tài khoản có sản phẩm trong đơn completed của chính mình mới gửi được.
2. Mỗi khách có một đánh giá cho mỗi sản phẩm; không sửa/gửi thêm khi mua lại.
   UNIQUE(user_id,product_id) và RPC thực thi điều kiện này phía server.
3. Gửi lần đầu tạo pending. Retry cùng nội dung không tạo thêm dòng; gửi nội
   dung khác bị từ chối. Không tự công khai đánh giá hoặc tạo điểm sao mẫu.
4. Người gửi xem được nội dung và trạng thái riêng; khách khác chỉ thấy approved.
   Điểm trung bình/số đánh giá cũng chỉ tính approved.
5. Admin: Quản lý → Đánh giá (hoặc Duyệt đánh giá từ Tổng quan). Có các mục
   Chờ duyệt / Đã công khai / Chưa duyệt / Tất cả, duyệt và phản hồi.
6. Khi đổi kết quả duyệt, backend kiểm tra moderation_version để tránh ghi đè
   thao tác của admin khác và ghi audit trong private.review_moderation_events.
7. Đánh giá cũ, nếu có trước migration, được đưa về pending để chờ duyệt.

## Mua lại

Mua lại từ đơn đã giao của chính người mua. RPC kiểm tra tồn và trạng thái
hiện tại, thêm tất cả biến thể trong một transaction. Bất kỳ món nào không
khả dụng thì toàn bộ giao dịch rollback. Giá hiển thị trong giỏ là giá hiện tại.
Receipt theo user/request ID ngăn retry sau lỗi mạng thêm trùng trong cùng
lượt thao tác. Không tự tạo đơn mới hoặc bỏ qua bước kiểm tra giỏ/thanh toán.

## Backend và kiểm thử

Migration `20261130000100_storefront_reviews.sql` đã áp dụng trên smart-fashion-dev.
Không chạy lại migration đã áp dụng. Một project Flutter và một Supabase được giữ nguyên.

`supabase/tests/storefront_reviews.sql` dùng fixture trong BEGIN/ROLLBACK:
điều kiện đã giao, quyền người mua/admin/anon, đánh giá bất biến, pending không
công khai, duyệt có kiểm tra phiên bản, lọc Đang giao, mua lại có idempotency
và không cập nhật giỏ một phần khi hết hàng. Fixture không được giữ trên cloud.

Widget tests mới: `test/features/personalization/commerce_polish_test.dart`.
Ảnh render dùng dữ liệu fixture để kiểm tra bố cục, không phải bằng chứng login cloud.

## Luồng demo

1. Cài đè APK 0.1.12; khách mở Trang chủ, Mới về, AI ở giữa, icon giỏ.
2. Dùng tài khoản khách đặt đơn; admin xác nhận → giao hàng → xác nhận đã giao.
3. Khách mở đơn → Đánh giá sản phẩm → gửi sao/nhận xét. Thử mở lại form:
   chỉ xem được nội dung đã gửi, không có nút gửi thêm.
4. Dùng tài khoản khác/khách chưa đăng nhập xem sản phẩm: chưa thấy đánh giá pending.
5. Admin vào Quản lý → Đánh giá → Duyệt. Khách tải lại đánh giá sản phẩm:
   nội dung và số sao mới được công khai. Có thể thử Chưa duyệt và phản hồi.
6. Khách mở đơn → Mua lại → kiểm tra giỏ và giá hiện tại trước khi đặt đơn mới.

Tham khảo cách tổ chức luồng, giữ thiết kế và quy định riêng của đồ án:
[Shopee — đánh giá sau khi đã giao](https://help.shopee.vn/portal/4/article/79584-),
[Shopee — kiểm tra trạng thái đơn](https://help.shopee.vn/portal/4/article/79472).

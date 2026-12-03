# Danh mục, ảnh và thống kê bán hàng — 0.1.11

## Chức năng

- Nút xóa trên thẻ sản phẩm/danh mục có hộp thoại xác nhận. Chỉ admin đang
  hoạt động được gọi RPC xóa. Khách hàng/khách chưa đăng nhập bị chặn.
- Xóa sản phẩm sử dụng `deleted_at` và tắt hiển thị: biến mất khỏi cửa hàng,
  AI, top bán chạy và danh sách quản trị. Bản ghi, ảnh và biến thể được giữ
  để bảo toàn đơn đã đặt, thao tác hoàn tồn và lịch sử doanh thu.
- Danh mục phải không còn sản phẩm chưa xóa. Có thể chuyển sản phẩm sang
  danh mục khác hoặc xóa sản phẩm trước. Trigger và khóa dòng bảo vệ cả
  trường hợp thêm/chuyển sản phẩm đồng thời với xóa danh mục.
- Danh sách ảnh admin dùng chung cách tạo URL Storage và fallback atlas
  SF01–SF12 của cửa hàng. Không còn giới hạn chỉ nhận URL tuyệt đối.
- Bộ lọc đơn là một hàng cuộn ngang. Admin có Tất cả, Chờ duyệt, Đã xác
  nhận, Đang giao, Hoàn tất, Đã hủy. Khách hàng giữ các nhóm trạng thái cũ.

## Quy tắc thống kê

- Chỉ đơn `completed`; thời điểm ghi nhận là `completed_at`, múi giờ Việt Nam.
- Doanh thu = tổng `subtotal_vnd`, không gồm phí vận chuyển.
- Số lượng bán = tổng `order_items.quantity`, cộng mọi size/màu của sản phẩm.
- Giá trị tiền hàng dùng snapshot giá lúc mua, không dùng giá hiện tại.
- Tổng quan admin có khoảng 7/30 ngày, biểu đồ doanh thu/số lượng theo ngày,
  chạm cột xem chi tiết, và xếp hạng sản phẩm trong cùng khoảng thời gian.
- Ngày không bán có số 0. Chưa có đơn hoàn tất có trạng thái rỗng rõ ràng.
- Trang chủ lấy tối đa 10 sản phẩm còn hiển thị, xếp theo số lượng bán
  toàn thời gian từ đơn hoàn tất. Không tự bổ sung hàng chưa bán cho đủ 10.
- API công khai chỉ trả ID sản phẩm và số lượng tổng hợp; không trả khách,
  địa chỉ, ID đơn hoặc doanh thu. Báo cáo chi tiết chỉ dành cho admin.

## Backend

Migration: `supabase/migrations/20261129000100_catalog_deletion_sales.sql`.
Đã áp dụng trên `smart-fashion-dev` trong tác vụ này; không chạy lại migration
đã áp dụng. Không thay đổi khóa Gemini hoặc Edge Function AI.

RPC: `delete_admin_product`, `delete_admin_category`, `get_admin_sales`,
`get_best_sellers`. RLS tiếp tục bảo vệ dữ liệu catalog đã xóa.

Kiểm thử cloud: `supabase/tests/catalog_sales.sql` có BEGIN/ROLLBACK,
không giữ tài khoản/đơn/sản phẩm fixture. Kiểm tra quyền, trạng thái đơn,
giá snapshot, cộng nhiều biến thể, tổng biểu đồ, giới hạn top 10 và xóa
không làm thay đổi doanh thu lịch sử.

## Demo Android

1. Cài đè `Smart-Fashion-0.1.11-admin-sales.apk`.
2. Admin: xem ảnh sản phẩm cũ và mới; tạo sản phẩm/danh mục demo với mã mới,
   xóa sản phẩm rồi xóa danh mục. Thử xóa danh mục đang có sản phẩm để thấy
   thông báo hướng dẫn.
3. Đơn hàng: vuốt bộ lọc ngang, thử Đang giao và các trạng thái khác.
4. Tổng quan: đổi 7/30 ngày, Doanh thu/Số lượng, chạm cột xem dữ liệu.
5. Hoàn tất thêm một đơn thử, tải lại Tổng quan và Trang chủ khách hàng.
   Đối chiếu tiền hàng và số lượng, không cộng đơn hủy/chờ xử lý.
6. Ảnh demo trong thư viện Android: `Pictures/SmartFashion-Demo/`, 24 ảnh
   quần áo, giày, mũ và phụ kiện có sẵn của catalog.

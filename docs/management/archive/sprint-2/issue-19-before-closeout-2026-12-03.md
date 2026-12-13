# [S2-H04/H05] Admin sản phẩm, danh mục, ảnh/biến thể và cache offline

Nguồn: https://github.com/QuanLV2k5/smart-fashion-shopping-app/issues/19

Bản lưu trước khi chốt ngày 03/12/2026; trạng thái lúc lưu: open.

## Lịch và trách nhiệm

Hải làm UI Figma + state/repository/backend; Quân review SQL/Storage, Phúc review UI/cache. WBS 4.1 và 2.2; H04/H05/H06. Bản CRUD 20/11, cache và tích hợp trước hết 21/11. Forecast 10–12h, actual/SP chưa có. R4: PR #16.

## Phạm vi và AC

- [ ] Khu admin cùng app mobile, admin vào/quay lại cửa hàng; customer bị chặn cả route lẫn backend.
- [ ] Danh sách/tìm/lọc sản phẩm; CRUD danh mục; thêm/sửa sản phẩm tên/giá/mô tả/chất liệu/danh mục/ảnh; validation, loading/error/retry theo Figma.
- [ ] Size/màu/SKU/tồn kho và ảnh Storage thao tác thật; chặn tồn âm/trùng variant/giá sai; chính sách Storage chống ghi trái phép.
- [ ] Ẩn/ngừng bán có xác nhận, bảo toàn lịch sử đơn; không xóa cứng sản phẩm đã tham chiếu. Thay đổi catalog đồng bộ khách/AI/checkout theo contract.
- [ ] Cache catalog lưu bền qua restart; offline có banner/thời điểm snapshot, chưa cache báo đúng, có mạng refresh; không giả checkout/AI thành công offline.
- [ ] Hoàn thiện trạng thái UI/điều hướng và avatar đúng thiết kế S1; preset không được mô tả thành upload cá nhân.
- [ ] Test backend quyền customer/admin/Storage và widget trạng thái; thử cache sau restart/offline trên thiết bị, gắn evidence build/ngày.

## Phụ thuộc và Done

Dùng model/repository catalog từ #3/#5, Auth/Profile #4. Quân điều phối migration, không chạy lại migration tạo bảng dev; chốt ảnh/DTO với Phúc để snapshot đơn không đổi theo sản phẩm mới sửa. PR nhỏ Refs Issue; 1 peer approval + CI HEAD đạt; actual/evidence đầy đủ. Không thêm dashboard web riêng.

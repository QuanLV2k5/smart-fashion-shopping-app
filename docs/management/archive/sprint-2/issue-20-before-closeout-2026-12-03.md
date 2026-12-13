# [S2-P04/P05/P06] COD transaction, đơn khách và admin trạng thái đơn

Nguồn: https://github.com/QuanLV2k5/smart-fashion-shopping-app/issues/20

Bản lưu trước khi chốt ngày 03/12/2026; trạng thái lúc lưu: open.

## Lịch và trách nhiệm

Phúc làm UI Figma + backend/test. Quân review transaction, Hải review contract/UI. WBS 5.2 và 6.1; P04/P05/P06. Contract 18/11, RPC chạy thật 19/11, hoàn thiện UI/flow trước hết 21/11. Forecast 11–13h; actual/SP chưa tổng hợp. Theo R4/PR #16.

## Phụ thuộc

Nền Auth/catalog/giỏ/địa chỉ #2/#3/#4/#5/#7. Chốt state machine, DTO và thứ tự migration ngày 18/11 với Quân/Hải; Quân cần trạng thái completed cho reviews. Không tin dữ liệu client để tính đơn.

## Tiêu chí chấp nhận

- [ ] Server transaction xác thực caller/địa chỉ, đọc lại giá và trạng thái catalog, khóa/kiểm tra tồn, tính ship/tổng, snapshot dòng hàng/địa chỉ; không bán quá tồn/không tạo đơn dở dang.
- [ ] Idempotency: mất response rồi retry cùng requestId không tạo đơn/trừ kho hai lần; cùng ID khác payload báo rõ.
- [ ] Checkout COD kiểm tra giỏ/địa chỉ/phí/tổng → đặt hàng → xác nhận → lịch sử/chi tiết/timeline, loading/error/retry. Demo áo 199000 + jeans 249000 + ship 25000 = 473000 theo rule server, không hardcode tổng.
- [ ] Customer chỉ xem đơn mình; admin danh sách/lọc/chi tiết/cập nhật trạng thái theo state machine, xác nhận thao tác; bảo toàn snapshot sau sửa/xóa địa chỉ hoặc đổi giá sản phẩm.
- [ ] Stock trả/giữ khi hủy theo quy tắc đã chốt; không chuyển trạng thái trái phép; không ghi đơn thành công khi offline.
- [ ] Test API/RLS thật và transaction: giá client bị sửa, thiếu hàng/cạnh tranh tồn, request lặp, rollback khi lỗi, truy cập đơn người khác/admin trái quyền. UI/widget không thay bằng chứng backend.

## Done

PR nhỏ Refs Issue, 1 peer approval và CI HEAD đạt, migration/deploy được ghi nhận; ảnh/flow và report expected/actual/build/ngày. Tiếp nhận commit nền đúng tác giả; không làm payment online/ship tích hợp. Ghi actual riêng; chưa đủ AC không đóng Issue.

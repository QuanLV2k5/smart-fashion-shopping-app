# Hồ sơ chốt Sprint 2 — 03/12/2026

Quân yêu cầu đẩy mã đang chạy trên máy và chốt các Issue Sprint 2 để báo cáo
môn Quản lý dự án phần mềm. Ngày 03/12 là ngày đối chiếu/chốt hồ sơ thực tế;
không ghi lùi ngày hoàn thành về hạn kế hoạch 21/11 hoặc 25/11.

## Kết quả chức năng đã tích hợp vào main

| Issue | Công việc | Bằng chứng review và tích hợp |
| --- | --- | --- |
| [#17](https://github.com/QuanLV2k5/smart-fashion-shopping-app/issues/17) | AI từ nhu cầu/ảnh, điều chỉnh bộ, chọn biến thể và thêm giỏ | [PR #26](https://github.com/QuanLV2k5/smart-fashion-shopping-app/pull/26), Hải approve đúng HEAD `282aac5`, merge 22/11; [smoke Gemini/giỏ thật](../testing/q04-ai-verification.md) |
| [#18](https://github.com/QuanLV2k5/smart-fashion-shopping-app/issues/18) | Yêu thích riêng tài khoản, đánh giá sau đơn hoàn tất, admin người dùng/quyền truy cập | [PR #31](https://github.com/QuanLV2k5/smart-fashion-shopping-app/pull/31), Hải approve đúng HEAD `f7b3ae1`, merge 23/11; SQL/RLS và REST JWT đã có CI đạt |
| [#19](https://github.com/QuanLV2k5/smart-fashion-shopping-app/issues/19) | Admin catalog/danh mục/ảnh/biến thể, tồn theo revision và cache catalog | [PR #29](https://github.com/QuanLV2k5/smart-fashion-shopping-app/pull/29), Phúc approve đúng HEAD `b13c1bc`, merge 25/11; CI đạt |
| [#20](https://github.com/QuanLV2k5/smart-fashion-shopping-app/issues/20) | Checkout COD/đơn, snapshot, chống tạo trùng, trừ/hoàn tồn và phân quyền | [PR #25](https://github.com/QuanLV2k5/smart-fashion-shopping-app/pull/25), [#27](https://github.com/QuanLV2k5/smart-fashion-shopping-app/pull/27), [#28](https://github.com/QuanLV2k5/smart-fashion-shopping-app/pull/28), [#30](https://github.com/QuanLV2k5/smart-fashion-shopping-app/pull/30); Quân approve HEAD #30 `cb96dc4`, merge 23/11; CI SQL/REST/Flutter đạt |

Ngày 03/12 đã đọc lại trạng thái merged, approval tại HEAD cuối và check runs
thành công của bốn PR chức năng, không chỉ dựa vào xác nhận trong chat.
Chi tiết có trong [bảng bằng chứng Sprint 2](../testing/sprint-2-evidence-index.md).

## Bản nâng cấp đang bàn giao qua PR riêng

Code 0.1.10–0.1.12 được Quân phát triển và thử tiếp sau phần tích hợp trên,
trên nhánh `feat/admin-workspace-navigation`. Đây là phần đóng góp bổ sung
của Quân; không chia lại hoặc gán cho Hải/Phúc.

- [Giao diện admin riêng trong cùng app](../admin-workspace.md).
- [Xóa mềm catalog, sửa ảnh và thống kê bán hàng](../catalog-sales-0.1.11.md).
- [Trang chủ, đơn Đang giao/Đã giao, đánh giá bất biến có duyệt, mua lại](../commerce-polish-0.1.12.md).

Quân đã xác nhận trong chat rằng đã test các luồng trên Android và thấy ổn.
Đó là xác nhận smoke test của chủ dự án, không phải UAT có đủ ba người dùng
hoặc peer review ở HEAD PR mới. Main tại lúc bắt đầu chốt là `321d23f`.
Mã bổ sung chỉ trở thành bản main sau khi PR mới có peer approval và CI đạt.
Các kết quả chốt #17–#20 ở bảng trên dựa vào phạm vi S2 đã merge trước đó;
không dùng việc đóng Issue để tuyên bố PR nâng cấp đã được duyệt.

Hai migration `20261129000100_catalog_deletion_sales.sql` và
`20261130000100_storefront_reviews.sql` có hồ sơ đã triển khai trên
`smart-fashion-dev` ở các tác vụ trước. Lần chốt này không chạy lại cloud
migration và không thay secret. CI dùng Supabase tạm để áp dụng từ đầu.

## Xử lý Issue #23 và việc còn lại

Theo yêu cầu Quân, [#23](https://github.com/QuanLV2k5/smart-fashion-shopping-app/issues/23)
không tiếp tục là một hạng mục Sprint 2. Đóng với lý do **not planned** để
giữ lịch sử, không ghi là đã được giảng viên phê duyệt. Charter đã gửi theo
xác nhận trước đây; phản hồi/chữ ký chưa được cung cấp trong lần chốt này.
Bản Issue trước khi điều chỉnh được lưu ở `archive/sprint-2/`.

[#21](https://github.com/QuanLV2k5/smart-fashion-shopping-app/issues/21) và
[#22](https://github.com/QuanLV2k5/smart-fashion-shopping-app/issues/22)
thuộc Sprint 3/4, tiếp tục theo dõi regression tích hợp, kiểm thử mạng/offline,
web trên iPhone thật, UAT, release và hồ sơ nghiệm thu. Không tự đánh dấu
những ca chưa có bằng chứng thành Passed. Native iOS chưa được build vì
nhóm chưa có Mac. Không dựng Planning Poker, SP hoặc số giờ S2; Actual S2
hiện chưa tổng hợp. Số 8h/người đã xác nhận chỉ áp dụng Sprint 1.

## Cách trình bày ngắn khi báo cáo

Sprint 2 đã bàn giao bốn nhóm chức năng: AI; yêu thích/đánh giá/người dùng;
quản trị catalog; checkout COD/đơn hàng. Mỗi phần có PR, tác giả, người
review và CI để truy vết. Quân tiếp tục hoàn thiện giao diện và nghiệp vụ
admin/đánh giá trong bản 0.1.12, đưa qua một PR bổ sung. Issue #23 dừng
theo quyết định của chủ dự án, không được tính là chức năng hoàn thành.
Việc chốt hồ sơ được thực hiện ngày 03/12; các mốc kế hoạch cũ vẫn được
giữ để giải thích độ trễ, không sửa lịch sử cho khớp kế hoạch.

# Bằng chứng chốt Sprint 2

Đối chiếu GitHub ngày 03/12/2026. Các đường dẫn Actions dưới đây là lần CI
thành công ở HEAD cuối của PR, không thay bằng kết quả nhánh cũ.

| Phần | Nguồn và phạm vi |
| --- | --- |
| AI #17 | [CI PR26](https://github.com/QuanLV2k5/smart-fashion-shopping-app/actions/runs/44987148519), [báo cáo smoke](q04-ai-verification.md), [Gemini từ ảnh](evidence/photo-ai-live-2026-11-21.json), [hội thoại thật](evidence/chat-ai-live-2026-11-21.json) |
| Cá nhân hóa #18 | [CI Flutter PR31](https://github.com/QuanLV2k5/smart-fashion-shopping-app/actions/runs/45189512772), [CI PostgreSQL/REST/Storage](https://github.com/QuanLV2k5/smart-fashion-shopping-app/actions/runs/45189513219), [kết quả local nền](evidence/q06-local-verification.json), [sửa theo review Hải](evidence/pr31-review-hai-2026-11-23.json) |
| Admin catalog/cache #19 | [CI PR29](https://github.com/QuanLV2k5/smart-fashion-shopping-app/actions/runs/45218893077), regression form lưu một phần/tồn CAS trong `test/features/admin/`, cache trong `test/features/catalog/` |
| COD/đơn #20 | [CI Flutter PR30](https://github.com/QuanLV2k5/smart-fashion-shopping-app/actions/runs/45025929639), [CI SQL/REST](https://github.com/QuanLV2k5/smart-fashion-shopping-app/actions/runs/45025935558), [đặc tả](checkout-cod-orders-test-spec.md), [hướng dẫn acceptance](orders-flutter-acceptance.md) |
| Bản nâng cấp 0.1.12 | [admin riêng](../admin-workspace.md), [catalog/doanh số](../catalog-sales-0.1.11.md), [cửa hàng/duyệt đánh giá](../commerce-polish-0.1.12.md), [kết quả local ngày chốt](evidence/sprint-2/local-checks-2026-12-03.json) |

## Phân biệt bằng chứng

- Unit/widget test dùng fake repository để kiểm tra hành vi Flutter; ảnh
  fixture chỉ chứng minh bố cục, không chứng minh Gemini/Supabase cloud.
- CI SQL chạy PostgreSQL/RLS với fixture; CI REST tạo Auth JWT thật trên
  Supabase local tạm, không phải chạy lại trên cloud dev ngày 03/12.
- Các smoke AI có ngày/môi trường riêng trong file evidence. Không đọc key
  Gemini hoặc lưu mật khẩu/session vào báo cáo.
- Quân đã xác nhận test Android ở các lượt phát triển trước. Lần 03/12 build
  lại không tự được coi là đã cài mới/test thiết bị hoặc thử Safari iPhone.
- Test Flutter acceptance Supabase cần instance local, bị skip khi không
  truyền bootstrap. Số Passed trong file kết quả không cộng test này.

## Phần kiểm tra bổ sung khi đẩy mã mới

Bộ test `personalization.sql` và `personalization_rest.py` đã được đổi theo
contract đánh giá mới: lần gửi đầu pending, retry cùng nội dung không tạo
trùng, nội dung khác bị từ chối, customer không được duyệt, admin duyệt
mới có sao/nội dung công khai. Không xóa assertion quyền để làm CI xanh.

Hai bộ SQL `catalog_sales.sql` và `storefront_reviews.sql` tự tạo tài khoản
fixture riêng và rollback, không phụ thuộc ID khách/admin thật trên dev.
Workflow `personalization-local.yml` chạy chúng sau các migration trên
Supabase tạm. Kết quả CI của PR mới xem ở GitHub, không đồng nhất với CI
của PR31 ở bảng trên. Cần peer review mới trước merge.

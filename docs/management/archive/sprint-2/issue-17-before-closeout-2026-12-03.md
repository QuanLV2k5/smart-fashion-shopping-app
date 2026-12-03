# [S2-Q04/Q05] Hoàn thiện tư vấn AI: Figma → Edge Function → giỏ

Nguồn: https://github.com/QuanLV2k5/smart-fashion-shopping-app/issues/17

Bản lưu trước khi chốt ngày 03/12/2026; trạng thái lúc lưu: open.

## Mục tiêu và lịch R4

Owner Quân; Hải review. WBS 4.2, task Q04/Q05/Q09. Thực hiện 18–20/11, tích hợp trước hết 21/11; ứng dụng đầy đủ 25/11. Kế hoạch: PR #16, docs/planning/Ke-hoach-hoan-thien-25-11-2026.md. Forecast 10–12h (không phải Actual/SP).

## Phạm vi

UI theo Figma và backend thật: nhu cầu phong cách/dịp/ngân sách/nội dung → Edge Function có Auth → Gemini → bộ đồ catalog → chi tiết/chọn size-màu → thêm từng món/cả bộ vào giỏ; đổi món/điều chỉnh nhu cầu. Phụ thuộc nền catalog/variant/auth của #2/#3/#4/#5/#7.

## Tiêu chí chấp nhận

- [ ] Edge Function xác thực session, giới hạn input, key Gemini chỉ server; không tin role/giá/ID tùy ý client.
- [ ] Output được kiểm chứng: ID catalog đang bán/còn hàng, tổng giá trang phục trong ngân sách; không tạo sản phẩm ảo hoặc lấy tiền ship vào ngân sách trang phục.
- [ ] UI loading/result/no-match/error/quota/timeout/retry; không giả AI trực tiếp lúc offline; fallback có nhãn đúng.
- [ ] Mỗi gợi ý mở đúng detail; chọn đủ variant mới thêm, bộ 448.000đ demo đi chung giỏ/checkout.
- [ ] Test rủi ro output sai ID/quá budget/stock/timeout/session; evidence cuộc gọi Gemini thật, secret đã che; mock không thay kết quả thật.

## Bàn giao

PR nhỏ từ main mới, Refs Issue; ít nhất một peer approval, CI HEAD đạt, ảnh/luồng và migration/deploy status rõ. Quân triển khai cloud sau review; không chạy lại migration cũ. Không thêm lịch sử chat/lưu outfit. Ghi actual riêng; không tick Done trước đủ AC.

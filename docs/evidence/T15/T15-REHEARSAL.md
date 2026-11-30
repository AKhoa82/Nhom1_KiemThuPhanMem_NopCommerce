# T15 — Biên bản tổng duyệt demo

Kịch bản và phân vai: [demo-runbook.md](../../demo-runbook.md). Tổng duyệt kỹ thuật được thực hiện ngày 29–30/11/2026 (giờ Việt Nam). SHA: `d0cb6d04ef6a7f93d97843cc8e37a772936953a9` (`develop`). Máy: máy local hiện có của nhóm (git user `Dlyn1705`, Windows 10, RAM 8 GB), dùng container `nopcommerce` / `nopcommerce_mssql_server` sẵn có, Node v22, PICT 3.7.4.

## 1. Kết quả từng bước trên máy tổng duyệt

| Bước | Lệnh / thao tác | Kết quả | Ghi chú |
| --- | --- | --- | --- |
| Khởi động store | `docker start` hai container | Pass | `/cart` trả 200 sau khoảng 1 phút |
| Nạp môi trường | `. ./scripts/demo-env.ps1` | Pass | `cart_http=200`, `sql_login=True`, không thiếu biến |
| Đăng nhập SQL | `sa` + `SA_PASSWORD` của container | Pass | Lỗi "SQL Server rejected QA_SQL_PASSWORD" ghi trong T14 **không còn tái hiện** trên máy này |
| Sinh pairwise | `install-pict`, `generate`, `validate`, `validate-invalid-combinations` (Windows PowerShell 5.1) | Pass | 14 ca, 420 tổ hợp khả thi, 253/253 cặp, 0 vi phạm. PS 5.1 thêm BOM và timestamp vào file sinh; nội dung ca không đổi; đã `git restore qa/pairwise` |
| Sinh N02 | `node qa/pairwise/n02-cart/generate.mjs` | Pass | 8 dòng, 30/30 cặp |
| Oracle offline | `npm run test:offline` | **Pass 8/8** | Lượt cuối ngày 30/11: 7,7 giây; JUnit: [t15-final-offline-junit.xml](t15-final-offline-junit.xml) |
| Một ca live | `npm run test:case -- 'PW-001\b'` | **Pass** | Run ID `AUTO-20261129151906653`, 2,9 phút, checkout multi-step, report `qa/automation/reports/t15-rehearsal-pw001/` (local, git-ignore) |
| 14 ca PW | `npm run test:pw` trong PowerShell | **Pass 14/14** | Run ID `AUTO-20261129171503428`, 18,4 phút, 0 Fail, 0 Skip; fixture `S2-ADV-CART-AUTO-v1`; [manifest](t15-final-pw-run-manifest.json), [JUnit](t15-final-pw-junit.xml), [summary](t15-final-pw-summary.md), [ảnh report](t15-final-report.png) |
| Mở report | `npx playwright show-report reports/t15-final-pw/html` | **Pass** | Report trả HTTP 200 và hiển thị Passed 14, Failed 0, Skipped 0; ảnh đã lưu trong evidence |
| Demo Cart/Checkout (bước 3–5) | `npm run demo:walkthrough` (đi đúng thao tác runbook, guest, USD) | **Pass** | Run ID `AUTO-20261130151934900`, 144 giây, SHA `fafd34aedf`, fixture `S2-ADV-CART-AUTO-v1`. Đơn **2117**: Order/Payment Pending, Sub-Total $200, Discount $20, Total $180 USD, khớp SQL. [11 ảnh từng bước](demo-walkthrough/), [JUnit](demo-walkthrough/t15-demo-junit.xml), [manifest](demo-walkthrough/t15-demo-run-manifest.json) |

## 2. Sự cố gặp khi tổng duyệt

1. **Chạy test từ Git Bash làm Fail các ca có sản phẩm biến thể.** Lượt đầu chạy 14 ca PW từ Git Bash: PW-001 Pass, PW-002 Fail với `page.goto: net::ERR_FILE_NOT_FOUND at c:/Program%20Files/Git/pw-shirt-variants`. Nguyên nhân: MSYS tự đổi giá trị env `/pw-shirt-variants` thành đường dẫn Windows. Đây là **lỗi môi trường chạy**, không phải defect. Lượt này đã bị hủy, report đã xóa. Runbook đã ghi cảnh báo chỉ chạy trong PowerShell.
2. **Lượt chạy lại trong PowerShell bị dừng vì máy hết RAM.** Khi chạy song song Docker (nopCommerce và SQL Server) với Chromium, máy 8 GB chỉ còn khoảng 300–400 MB trống, nên lượt bị dừng trước khi ghi kết quả. Phải chạy lại 14 ca PW sau khi đóng các ứng dụng khác (Word, trình duyệt, VS Code), hoặc chạy trên máy có ≥ 16 GB RAM.
3. `qa/automation/.env` local đặt `QA_FIXTURE_VERSION=SCRUM-87-N02-v1`, nên manifest của lượt PW-001 ghi version này thay cho `S2-ADV-CART-AUTO-v1`. Ca vẫn Pass vì preflight kiểm tra manifest fixture. Khi chạy suite PW để báo cáo, đặt `$env:QA_FIXTURE_VERSION='S2-ADV-CART-AUTO-v1'` trước khi chạy `demo-env.ps1`.

4. **Docker dừng container khi thiếu RAM (30/11).** Cả hai container thoát với mã 255 trong lúc tổng duyệt. Áp dụng dự phòng mức A (`docker start`), store trả 200 sau khoảng 1 phút, sau đó chạy tiếp bình thường.
5. **`demo-env.ps1` làm terminal dừng ở cảnh báo stderr của `npx`.** Bản đầu đặt `$ErrorActionPreference='Stop'` và giá trị này còn lại trong terminal sau khi dot-source. Đã sửa: script khôi phục giá trị cũ khi kết thúc.
6. **Form billing sau khi báo thiếu trường.** Bản đầu của walkthrough điền tiếp trên form vừa bị validation chặn, và Next không gửi request (trace không có POST). Tải lại `/checkout/billingaddress` rồi điền đủ thì qua. Đây là đặc điểm của luồng tự động, không phải defect; runbook bước 5 đã hướng dẫn tải lại trang.
7. **`--reporter=line` thay toàn bộ reporter.** Một lượt walkthrough Pass nhưng không ghi JUnit/manifest vì tham số dòng lệnh thay reporter trong config. Lượt đó không dùng làm bằng chứng; lượt `AUTO-20261130151934900` chạy bằng `npm run demo:walkthrough` có đủ report.

Các sự cố 1–3 đã được xử lý trong lượt cuối ngày 30/11: chạy bằng PowerShell, đóng bớt ứng dụng để đủ RAM và đặt `QA_FIXTURE_VERSION` trước khi nạp môi trường. Lượt 14 ca hoàn tất, không tái hiện lỗi đường dẫn Git Bash và không bị dừng vì thiếu bộ nhớ.

## 3. Thành viên tự chạy test (không bắt buộc)

Ngày 30/11/2026 nhóm quyết định **không yêu cầu** chạy lại trên máy riêng của từng thành viên. Tổng duyệt dùng một máy demo, có CI sạch làm đối chứng độc lập. Bảng dưới để trống trừ khi thành viên tự chạy `run-member-rehearsal.ps1`; chỉ ghi Pass khi có run ID và report.

| Thành viên | Máy / OS | SHA | `test:offline` | `PW-001` | Run ID | Giải thích được factor/value và kết quả | Ngày |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Lê Anh Khoa | | | | | | | |
| Trần Thị Phương Trang | | | | | | | |
| Đỗ Đặng Diệu Linh | | | | | | | |

Mỗi thành viên vẫn phải biết chạy test và giải thích kết quả trên máy demo theo runbook mục 1 và mục 4.

## 4. Đối chiếu acceptance criteria

| Tiêu chí | Trạng thái | Bằng chứng / ghi chú |
| --- | --- | --- |
| Demo chạy được từ đầu đến cuối | **Đạt** | Đủ 12 bước runbook trên máy demo: repo/SHA, khởi động store, bước 3–5 Cart/Checkout (`demo:walkthrough` Pass, đơn 2117), sinh pairwise 253/253, 14/14 PW Pass, mở report, ca Pass PW-007, ca Fail DEF-01, defect/RCA, câu hỏi phản biện |
| Cả ba thành viên đều chạy được test | **Đạt theo phạm vi đã điều chỉnh** | Nhóm quyết định không chạy trên máy riêng từng người (mục 3). Lệnh được script hóa (`demo-env.ps1`, `npm run test:case`, `npm run demo:walkthrough`) để ai cũng chạy được trên máy demo |
| Không phụ thuộc riêng vào máy Linh | **Đạt** | CI sạch trên GitHub runner: [run 46054553897](https://github.com/AKhoa82/Nhom1_KiemThuPhanMem_NopCommerce/actions/runs/46054553897), 14 PW + 11 ADV Pass. `demo-env.ps1` không chứa đường dẫn hay mật khẩu gắn với một máy |
| Có phương án dự phòng khi môi trường lỗi | **Đạt** | Runbook mục 6 (mức A–D). Mức A đã được dùng thật khi container dừng vì thiếu RAM |
| Báo cáo, README, source test và evidence hoàn thiện | **Đạt** | Báo cáo Word chính thức được trỏ từ README; runbook, script demo, walkthrough spec, 14/14 PW và ảnh bước 3–5 đã commit |

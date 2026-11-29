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
| Demo tay Cart/Checkout (bước 3–5) | Theo runbook | **Chưa chạy** | Cần người trình bày tự thao tác khi tổng duyệt có mặt cả nhóm |

## 2. Sự cố gặp khi tổng duyệt

1. **Chạy test từ Git Bash làm Fail các ca có sản phẩm biến thể.** Lượt đầu chạy 14 ca PW từ Git Bash: PW-001 Pass, PW-002 Fail với `page.goto: net::ERR_FILE_NOT_FOUND at c:/Program%20Files/Git/pw-shirt-variants`. Nguyên nhân: MSYS tự đổi giá trị env `/pw-shirt-variants` thành đường dẫn Windows. Đây là **lỗi môi trường chạy**, không phải defect. Lượt này đã bị hủy, report đã xóa. Runbook đã ghi cảnh báo chỉ chạy trong PowerShell.
2. **Lượt chạy lại trong PowerShell bị dừng vì máy hết RAM.** Khi chạy song song Docker (nopCommerce và SQL Server) với Chromium, máy 8 GB chỉ còn khoảng 300–400 MB trống, nên lượt bị dừng trước khi ghi kết quả. Phải chạy lại 14 ca PW sau khi đóng các ứng dụng khác (Word, trình duyệt, VS Code), hoặc chạy trên máy có ≥ 16 GB RAM.
3. `qa/automation/.env` local đặt `QA_FIXTURE_VERSION=SCRUM-87-N02-v1`, nên manifest của lượt PW-001 ghi version này thay cho `S2-ADV-CART-AUTO-v1`. Ca vẫn Pass vì preflight kiểm tra manifest fixture. Khi chạy suite PW để báo cáo, đặt `$env:QA_FIXTURE_VERSION='S2-ADV-CART-AUTO-v1'` trước khi chạy `demo-env.ps1`.

Các sự cố 1–3 đã được xử lý trong lượt cuối ngày 30/11: chạy bằng PowerShell, đóng bớt ứng dụng để đủ RAM và đặt `QA_FIXTURE_VERSION` trước khi nạp môi trường. Lượt 14 ca hoàn tất, không tái hiện lỗi đường dẫn Git Bash và không bị dừng vì thiếu bộ nhớ.

## 3. Mỗi thành viên tự chạy test (cần điền)

Mỗi người chạy các lệnh ở runbook mục 4 trên **máy của mình** và tự điền. Chỉ ghi Pass khi có run ID và report.

| Thành viên | Máy / OS | SHA | `test:offline` | `PW-001` | Run ID | Giải thích được factor/value và kết quả | Ngày |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Lê Anh Khoa | | | | | | | |
| Trần Thị Phương Trang | | | | | | | |
| Đỗ Đặng Diệu Linh | | | | | | | |

Lượt kỹ thuật ở mục 1 chạy trên một máy duy nhất. Nó **không** thay thế việc từng thành viên tự chạy trên máy riêng.

## 4. Đối chiếu acceptance criteria

| Tiêu chí | Trạng thái | Bằng chứng / việc còn lại |
| --- | --- | --- |
| Demo chạy được từ đầu đến cuối | Một phần | Store, SQL, pairwise, offline, 14/14 PW và mở report đã Pass. Automation đã đi qua Add/Update/Remove/Coupon/Checkout; còn thiếu lượt ba người tự trình bày thao tác tay bước 3–5 |
| Cả ba thành viên đều chạy được test | Chưa | Bảng mục 3 còn trống |
| Không phụ thuộc riêng vào máy Linh | Một phần | CI sạch: [run 46054553897](https://github.com/AKhoa82/Nhom1_KiemThuPhanMem_NopCommerce/actions/runs/46054553897), 14 PW + 11 ADV Pass; `demo-env.ps1` không gắn với máy nào. Lượt kỹ thuật mới xác nhận trên máy local hiện có; cần thêm ít nhất một máy thành viên khác ghi Pass ở mục 3 |
| Có phương án dự phòng khi môi trường lỗi | Đạt | Runbook mục 6 (mức A–D) |
| Báo cáo, README, source test, evidence hoàn thiện | Đạt về nội dung kỹ thuật | README có link runbook và chỉ rõ bản Word chính thức; source test, evidence T12 và evidence T15 đầy đủ. Bản Word chính thức, runbook, script thành viên và evidence T15 được chốt cùng đợt bàn giao này |

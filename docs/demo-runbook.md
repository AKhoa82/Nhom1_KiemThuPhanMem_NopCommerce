# T15–T16 — Runbook tổng duyệt và demo báo cáo cuối kỳ

Tài liệu này là kịch bản chạy demo trước hội đồng: thứ tự trình bày, người phụ trách, lệnh chạy, ca Pass và ca Fail sẽ trình bày, câu hỏi phản biện dự kiến và phương án dự phòng. Kết quả lượt tổng duyệt nằm trong [T15-REHEARSAL.md](evidence/T15/T15-REHEARSAL.md).

Điểm bắt đầu cho người chưa cài môi trường là [README chính](../README.md). Runbook này **không lặp lại** hướng dẫn cài đặt, chỉ chọn ra những lệnh dùng trong buổi demo.

## 1. Phân vai và thời lượng (khoảng 20–25 phút)

| # | Bước demo | Người trình bày | Thời lượng | Dự phòng nếu bước lỗi |
| --- | --- | --- | --- | --- |
| 1 | Giới thiệu repo, phạm vi, commit SHA | Khoa | 2' | Slide có sẵn SHA |
| 2 | Khởi động nopCommerce | Khoa | 1' (đã bật trước) | Mục 6, mức A/B |
| 3 | Thêm sản phẩm vào Cart | Khoa | 2' | `npm run demo:walkthrough` hoặc Ảnh [demo-walkthrough](evidence/T15/demo-walkthrough/) `03-*` |
| 4 | Cập nhật, xóa sản phẩm, coupon | Khoa | 2' | Ảnh [demo-walkthrough](evidence/T15/demo-walkthrough/) `04-*` |
| 5 | Checkout | Trang | 3' | Ảnh [demo-walkthrough](evidence/T15/demo-walkthrough/) `05-*` |
| 6 | Sinh pairwise data | Linh | 2' | Mở `qa/pairwise/test-data/generated-cases.csv`, `summary.md` |
| 7 | Chạy automation | Trang | 3' (một ca live) | Mở report đã lưu của lượt tổng duyệt |
| 8 | Mở report | Trang | 1' | Report đã lưu của lượt tổng duyệt hoặc CI artifact |
| 9 | Trình bày một ca Pass | Trang | 2' | [T12-PW-LOCAL-DETAIL](evidence/SCRUM-60/T12-PW-LOCAL-DETAIL.md) |
| 10 | Trình bày một ca Fail và coverage | Linh | 2' | [DEFECT-ANALYSIS-PAIRWISE](evidence/SCRUM-64/DEFECT-ANALYSIS-PAIRWISE.md) |
| 11 | Giải thích defect và RCA | Linh | 2' | Ảnh DEF-01/DEF-02 đã commit |
| 12 | Trả lời câu hỏi phản biện | Cả nhóm | còn lại | Mục 5 |

Phân vai theo bảng phân công trong báo cáo: Khoa demo Shopping Cart, Trang demo Checkout/Payment, Linh phụ trách phần kỹ thuật (model, coverage, defect) và điều phối tổng duyệt. **Nhóm cần xác nhận lại phân vai trên Jira trước buổi báo cáo.** Theo quyết định của nhóm ngày 30/11/2026, **không bắt buộc** chạy lại trên máy riêng của từng thành viên: buổi demo dùng một máy demo, có CI làm đối chứng độc lập. Mỗi người vẫn phải biết các lệnh ở bước 6–8 và mục 4 để thay người khác thao tác trên máy demo.

## 2. Checklist 30 phút trước demo

Chạy trên máy demo, trong **PowerShell** (5.1 hoặc 7) từ thư mục gốc repo:

```powershell
git switch develop; git pull --ff-only; git rev-parse HEAD   # ghi SHA lên slide/bảng
docker start nopcommerce_mssql_server; Start-Sleep 20; docker start nopcommerce
cd qa/automation
. ./scripts/demo-env.ps1            # phải in cart_http=200 và sql_login=True, missing= rỗng
npm run test:offline                # 8/8 Pass trong vài giây: Node/Playwright sẵn sàng
```

- [ ] `demo-env.ps1` in `DEMO_ENV|...|cart_http=200|sql_login=True|...|missing=`.
- [ ] Mở sẵn các tab trình duyệt: `http://localhost/`, `http://localhost/cart`, GitHub repo, tab Actions (CI run), report HTML của lượt tổng duyệt.
- [ ] Mở sẵn trong VS Code: `qa/pairwise/model.pict`, `qa/pairwise/test-data/generated-cases.csv`, `qa/pairwise/test-data/scenario-mapping.csv`, `docs/evidence/SCRUM-64/DEFECT-ANALYSIS-PAIRWISE.md`.
- [ ] Đã có bản sao report HTML của lượt tổng duyệt trên USB/Drive (mục 6, mức C).
- [ ] Tắt thông báo hệ điều hành, phóng to font terminal và trình duyệt.
- [ ] **Không** chạy `docker compose down`, `ci-bootstrap.cjs` hay reset password SQL trên store local.
- [ ] Chạy test trong **PowerShell**, không dùng Git Bash. Git Bash (MSYS) tự đổi `QA_CONFIGURABLE_PRODUCT_PATH=/pw-shirt-variants` thành `C:/Program Files/Git/pw-shirt-variants`, khiến các ca có sản phẩm biến thể Fail với `net::ERR_FILE_NOT_FOUND`. Lỗi này đã gặp trong lượt tổng duyệt và là lỗi môi trường, không phải defect.

`demo-env.ps1` nạp `qa/automation/.env` (git-ignore), điền mặc định cho store local và lấy `QA_SQL_PASSWORD` từ biến `SA_PASSWORD` của container SQL nếu chưa đặt. Script không in mật khẩu. Nếu `sql_login=False`, đặt `$env:QA_SQL_PASSWORD` bằng mật khẩu đang có hiệu lực của database đó rồi chạy lại script.

## 3. Kịch bản chi tiết

### Bước 1 — Repo và commit SHA (Khoa)

- Mở [repo GitHub](https://github.com/AKhoa82/Nhom1_KiemThuPhanMem_NopCommerce), nhánh `develop`, và chạy `git rev-parse HEAD`.
- Nói rõ ba mốc: baseline nopCommerce 5.00 dùng cho thiết kế (`674d0ceef6`), mốc mã ứng dụng và test của lượt T12 (`10d1757d28`), HEAD dùng cho buổi demo (SHA in ra lúc demo; lượt tổng duyệt là `d0cb6d04ef`). Giữa `10d1757d28` và HEAD chỉ đổi tài liệu và evidence, không đổi `src/` hay test.
- Chỉ nhanh cấu trúc: `src/` (ứng dụng), `qa/pairwise/` (model PICT), `qa/automation/` (Playwright), `docs/evidence/` (bằng chứng), `.github/workflows/dotnet.yml` (CI).

### Bước 2 — Khởi động nopCommerce (Khoa)

Container đã được bật trong checklist; trên sân khấu chỉ cần cho thấy:

```powershell
docker ps --format "{{.Names}}  {{.Status}}"
```

Mở `http://localhost/`: storefront không chuyển về `/install`. Nói thêm: máy sạch dùng `qa/ci/compose.yml` + `ci-bootstrap.cjs` (README §3), CI dựng lại môi trường này cho mỗi PR.

### Bước 3 — Thêm sản phẩm vào Cart (Khoa)

1. Ở header, chọn tiền tệ **US Dollar** (khách mới mặc định thấy VND tỷ giá 1, đây chính là finding DEF-03; nói ngắn rồi đi tiếp).
2. Mở `http://localhost/pw-simple-stock` → số lượng 2 → Add to cart.
3. Mở `http://localhost/pw-shirt-variants` → chọn Red / S → số lượng 1 → Add to cart.
4. Mở Cart: 2 dòng, Sub-Total $400.00 (2 × $100 + $200).

Liên hệ factor: `ProductType = SimplePhysical / ConfigurablePhysical`, `CartComposition = MultipleLines`, `CartAction = Add`.

### Bước 4 — Cập nhật, xóa sản phẩm và coupon (Khoa)

1. Đổi số lượng Red/S thành **6** → Update: cảnh báo *maximum quantity that can be added is 5*, số lượng giữ nguyên (CART-07, `QuantityClass = ExceedsAvailableStock`).
2. Đổi Red/S về **5** → Update: chấp nhận (`AtAvailableLimit`, biên đúng bằng tồn kho).
3. Nhập coupon `PW-NOT-EXIST` → *The coupon code cannot be found*, tổng không đổi (CART-12, `Coupon = Invalid`).
4. Nhập coupon `PW-CART-10PCT` → dòng Discount −10% (CART-11, `Coupon = Valid`).
5. Xóa dòng PW-Simple-Stock (CART-08 là xóa dòng cuối; ở đây còn một dòng để tiếp tục checkout). Đổi Red/S về 1 để đơn demo nhỏ.

### Bước 5 — Checkout (Trang)

1. Tick đồng ý điều khoản → Checkout → **Checkout as Guest**.
2. Billing address: thử bỏ trống một trường bắt buộc → Next → validation chặn ngay ở trình duyệt, không gửi request (ADDR-02, `Address = MissingRequired`). Tải lại trang (F5), điền đủ (dữ liệu giả, email `@example.test`) → Next. Khi tổng duyệt, nếu điền tiếp trên form vừa báo lỗi mà không tải lại thì Next không gửi được; tải lại là đủ.
3. Shipping method **Ground** (`LocalOption1`) → Payment **Check / Money Order** (`LocalSuccess`) → Confirm.
4. Trang hoàn tất hiện số đơn. Giải thích: Check/Money Order tạo đơn với Payment status **Pending**, không thu tiền; đây là expected result, không phải lỗi.

Dự phòng cho bước 3–5: từ `qa/automation`, sau `demo-env.ps1`, chạy `npm run demo:walkthrough`. Script đi đúng các thao tác trên với khách guest (USD), tự reset fixture như PW-007, chụp 11 ảnh vào `reports/demo-walkthrough/screenshots/` và mất khoảng 2,5 phút. Ảnh của lượt tổng duyệt nằm ở [evidence/T15/demo-walkthrough](evidence/T15/demo-walkthrough/).

> Đơn demo tiêu thụ tồn kho Red/S. Các ca automation tự reset fixture trước khi chạy nên không cần dọn tay. Không demo checkout bằng tài khoản QA đăng ký ngay trước khi chạy ca Registered: `MinimumOrderPlacementInterval = 1 phút`.

### Bước 6 — Sinh pairwise data (Linh)

Từ thư mục gốc repo (PowerShell 7 dùng `pwsh`, máy chỉ có 5.1 dùng `powershell.exe -ExecutionPolicy Bypass`):

```powershell
pwsh -NoProfile -File qa/pairwise/generate.ps1        # Pairwise cases: 14, feasible 420
pwsh -NoProfile -File qa/pairwise/validate.ps1        # Pair coverage: 253/253, PASS
node qa/pairwise/n02-cart/generate.mjs                # 8 rows, 30/30 feasible pairs
git restore qa/pairwise                               # trả file sinh về bản commit
```

Trình bày `model.pict`: 10 factor, 6.912 tổ hợp thô, sau ràng buộc còn 420 tổ hợp khả thi, PICT chọn **14 dòng** phủ **253/253 cặp khả thi**. Mở `generated-cases.csv` và `scenario-mapping.csv` để chỉ một dòng PW được ánh xạ về scenario nào. Lưu ý: chạy bằng Windows PowerShell 5.1 sẽ thêm BOM vào file sinh; nội dung ca không đổi, vì vậy luôn `git restore qa/pairwise` sau demo.

### Bước 7 — Chạy automation (Trang)

Trong terminal đã chạy `demo-env.ps1`:

```powershell
$env:QA_FIXTURE_VERSION = 'S2-ADV-CART-AUTO-v1'
$env:QA_REPORT_DIR = 'reports/demo-live'; $env:QA_ARTIFACT_DIR = 'artifacts/demo-live'
npm run test:case -- 'PW-007\b'
```

Một ca mất khoảng 2–3 phút (gồm reset fixture và đối chiếu SQL). Trong lúc chờ, giải thích: Chromium, một worker, retry 0; trước ca có reset fixture; sau ca kiểm tra cả UI lẫn SQL (Order, OrderItem, tồn kho, giỏ). **Không** chạy cả suite trên sân khấu (lượt T15 đủ 14 ca mất 18,4 phút). Không thêm `--reporter=...` vào lệnh: tham số này thay toàn bộ reporter trong config, khiến lượt chạy không ghi JUnit, HTML và run manifest.

### Bước 8 — Mở report (Trang)

```powershell
npx playwright show-report reports/demo-live/html
```

Chỉ các phần: trạng thái, annotation `caseId`/`expected`/`invariant`, attachment SQL. Mở thêm `reports/demo-live/run-manifest.json` (SHA, checkout mode, fixture version) và report đầy đủ 14 ca `reports/t15-final-pw/html`. Report này được tạo ngày 30/11/2026 bằng `npm run test:pw`: 14/14 Pass, 0 Fail, 0 Skip, 18,4 phút, run ID `AUTO-20261129171503428`. Bản evidence đã lọc nằm tại [T15-REHEARSAL](evidence/T15/T15-REHEARSAL.md); nếu report local mất thì dùng evidence T15 hoặc report T12 (mục 6, mức C).

### Bước 9 — Một ca Pass (Trang)

**PW-007** (Positive): Guest, ConfigurablePhysical, MultipleLines, ManyWithinStock, InStock, Coupon None, Address Complete, Ground, Check/Money Order, Add.
Input: giỏ guest rỗng; thêm PW-Shirt-Variants Red/S × 2 ($200) và PW-Simple-Stock × 1 ($100); checkout.
Expected: hai dòng đúng biến thể và đơn giá, không cảnh báo, Sub-Total $500, Discount 0, Total $500, outcome `OrderCreated`; các invariant `INV-CART-01/03/04/05/06/08` được kiểm tra bằng UI và SQL.
Actual: Pass ở T12 local, CI sạch và lượt tổng duyệt T15. Lượt T15 có trong [summary 14 ca](evidence/T15/t15-final-pw-summary.md); chi tiết lịch sử: [T12-PW-LOCAL-DETAIL](evidence/SCRUM-60/T12-PW-LOCAL-DETAIL.md).

Dự phòng: PW-006 (Registered, đúng biên tồn kho, coupon hợp lệ, checkout hoàn tất). Nếu chọn PW-006 phải nói thêm nó ghi "Pass có điều kiện" vì DEF-03 (ký hiệu tiền tệ).

### Bước 10 — Một ca Fail và coverage (Linh)

Lượt T12 và lượt tổng duyệt T15 ngày 30/11 **không có Fail sản phẩm** trong 14 ca PW. Trình bày ca Fail đã ghi nhận ở kịch bản rủi ro ngoài model:

- **CART-MERGE-01-OVERSTOCK (DEF-01 / SCRUM-96)**: account có 4 Red/S, guest có 2, tồn kho 5. Trước khi sửa, sau đăng nhập tổng từ 6 còn 4: 2 món của guest bị mất không báo. Ảnh: [trước](evidence/SCRUM-64/screenshots/DEF-01_02_guest-cart.png), [sau](evidence/SCRUM-64/screenshots/DEF-01_03_after-login.png). Sau sửa: guest giữ 2 món và thấy cảnh báo ([N06 sau](evidence/SCRUM-108/N06-merge-over-after.png)); T12 Pass.
- **Coverage**: 253/253 cặp chỉ là độ phủ input của model; nó không chứng minh hệ thống đúng. DEF-01 và DEF-02 nằm ở chuỗi thao tác và đồng thời, nằm ngoài các factor pairwise. Vì vậy nhóm bổ sung risk register 26 kịch bản (16/17 High có bằng chứng; `PAY-FAIL-01` Blocked vì plugin QaDecline tắt ở lượt T12).

### Bước 11 — Defect và RCA (Linh)

| Defect | Hiện tượng | Nguyên nhân gốc | Trạng thái |
| --- | --- | --- | --- |
| DEF-01 / SCRUM-96 | Mất món guest khi gộp giỏ vượt kho | `MigrateShoppingCartAsync` bỏ qua warning của `AddToCartAsync` rồi vẫn xóa giỏ guest | Đã sửa (PR #16), retest Pass |
| DEF-02 / SCRUM-100 | Confirm ở hai tab: một tab hiện lỗi SQL `AK_Order_OrderGuid` | `PlaceOrderWithLock=False`, hai request dùng chung OrderGuid; `exc.Message` được đưa thẳng ra UI | Đã sửa phần lộ lỗi; 10/10 lượt T12 không tái hiện, không tạo đơn trùng |
| DEF-03 | Storefront hiện `100 ₫`, Admin hiện `$100.00` | VND được publish với tỷ giá 1, display order 0 nên thành working currency mặc định | Finding cấu hình, chờ quyết định sửa hoặc Accepted risk |
| DEF-04 | Cảnh báo gộp giỏ tiếng Việt hiện khóa thô `shoppingcart.quantityexceedsstock`, không có con số 5 | Gói vi-VN thiếu resource; tái hiện có đối chứng 27/11 ([DEF-04-repro](evidence/SCRUM-64/DEF-04-repro-20261127.md)) | Low, còn mở; store local đã seed resource bằng `seed-vi-stock-resource.sql` |

Ý cần nói rõ: "không có defect trong 14 ca PW" là kết quả của **model đó**, không có nghĩa là sản phẩm không có lỗi.

## 4. Thành viên tự kiểm tra test (không bắt buộc)

Dùng khi một thành viên muốn tự xác nhận trên máy demo hoặc máy riêng, store local hoặc môi trường dùng một lần theo README §3. Cách ít sai sót nhất là dùng script kiểm tra thành viên; `<ten>` chỉ gồm chữ thường, số và dấu gạch ngang:

```powershell
cd qa/automation
npm ci; npx playwright install chromium
powershell.exe -NoProfile -ExecutionPolicy Bypass -File scripts/run-member-rehearsal.ps1 -Member <ten>
Get-Content reports/t15-member-<ten>/member-rehearsal.json
```

Script chỉ ghi receipt sau khi xác nhận chính xác offline 8/8 và PW-001 1/1, không Fail/Skip/Error. Ghi SHA, run ID và kết quả vào bảng trong [T15-REHEARSAL.md](evidence/T15/T15-REHEARSAL.md); không copy receipt của người khác.

Mỗi người cũng phải trả lời được, không cần đọc tài liệu: nghĩa của một factor/value bất kỳ trong `model.pict`; vì sao một dòng có `NA`; expected/actual của PW-001 và PW-007; vì sao `Skipped` không tính là Pass.

## 5. Câu hỏi phản biện dự kiến

| Câu hỏi | Ý trả lời | Người trả lời |
| --- | --- | --- |
| Vì sao chọn pairwise? | Có 6.912 tổ hợp thô; phần lớn lỗi cấu hình do tương tác hai yếu tố gây ra. Pairwise giảm xuống 14 ca mà vẫn phủ mọi cặp khả thi. | Linh |
| Vì sao 14 ca, không phải 12 hay 20? | Số dòng do PICT tính với seed cố định; cận dưới ≥ tích hai factor lớn nhất (QuantityClass 4 × Coupon/Address 3 = 12), cộng thêm vì ràng buộc. | Linh |
| `NA` có phải một value thật? | Không. `NA` chỉ biểu diễn luồng dừng trước bước đó (xóa giỏ, vượt kho, thiếu địa chỉ). Ràng buộc C03–C06 ngăn `NA` xuất hiện vô lý. | Linh |
| Sao không có `SimulatedDecline`, `LocalOption2`? | Không có processor decline hay shipping thứ hai đã xác minh ở baseline; không tạo value giả cho đủ số. Payment decline được kiểm riêng bằng plugin `Payments.QaDecline` (PAY-FAIL-01). | Trang |
| 100% pair coverage có nghĩa là hết lỗi? | Không. Đó là độ phủ input; DEF-01, DEF-02 nằm ngoài model và được tìm bằng risk-based test. | Linh |
| Làm sao biết test không Pass giả? | Oracle kiểm tra cả UI và SQL (Order, OrderItem, Stock, Cart); `test:offline` kiểm tra chính oracle; CI từ chối suite có ca thiếu, Skip hoặc Fail. | Trang |
| Vì sao `PAY-FAIL-01` không tính Pass? | Lượt T12 plugin QaDecline tắt, test Skip có lý do `FIXTURE_BLOCKED`. Skip là Blocked, không phải Pass. | Trang |
| Kết quả có phụ thuộc máy một người? | Không. CI GitHub Actions dựng môi trường mới cho mỗi PR và chạy 14 PW + 11 ADV Pass; mọi lệnh và biến môi trường đều được script hóa (`demo-env.ps1`), không gắn với một máy. | Khoa |
| Race 10/10 không tái hiện có chứng minh hết lỗi? | Không. Đó là tần suất trong 10 lượt trên cấu hình này; bản sửa nhắm vào việc lộ lỗi, ràng buộc unique vẫn bảo đảm một đơn. | Linh |
| Tại sao dùng Check/Money Order? | Thanh toán local, không gọi gateway thật; expected là Payment Pending. | Trang |
| Mức độ nghiêm trọng của DEF-01? | Cao: mất hàng trong giỏ của khách mà không báo, ảnh hưởng doanh thu và trải nghiệm. | Khoa |

## 6. Phương án dự phòng

Đi lần lượt từ mức A tới D; quyết định chuyển mức trong tối đa 2 phút.

| Mức | Khi nào | Làm gì |
| --- | --- | --- |
| A — Khởi động lại | Storefront không lên, `cart_http` khác 200 | `docker restart nopcommerce`; chờ 1–2 phút; chạy lại `demo-env.ps1`. Không dùng `docker compose down`. |
| B — Đổi máy | Máy demo hỏng Docker/SQL hoặc `sql_login=False` | Nếu có máy khác đã cài store, chuyển sang đó và chạy `demo-env.ps1`. Repo, lệnh và script giống nhau nên không phụ thuộc máy Linh. Không có máy khác thì đi tiếp mức C. |
| C — Report đã lưu | Không có môi trường live | Mở report HTML `reports/t15-final-pw/html` hoặc bản sao trên USB/Drive; nếu mất report local, mở [ảnh và summary T15](evidence/T15/T15-REHEARSAL.md), bảng [T12-RESULTS](evidence/SCRUM-60/T12-RESULTS.md) và các JSON đã lọc trong Git. |
| D — CI | Cần chứng minh chạy độc lập | [CI run 46054553897](https://github.com/AKhoa82/Nhom1_KiemThuPhanMem_NopCommerce/actions/runs/46054553897) (PR #29, build/pairwise/e2e Pass). Artifact CI hết hạn sau 7 ngày: tải về trước buổi báo cáo hoặc chạy lại workflow. |
| Bước pairwise lỗi | Không có `pwsh` hoặc PICT | Dùng `powershell.exe -ExecutionPolicy Bypass -File ...`; nếu vẫn lỗi, mở `generated-cases.csv` và `summary.md` đã commit. |
| Mất mạng | GitHub không mở được | Repo và evidence đều có sẵn local; dùng ảnh chụp tab Actions trên slide. |

Lượt tổng duyệt ngày 30/11/2026 đã lưu ảnh từng bước 3–5 ([demo-walkthrough](evidence/T15/demo-walkthrough/)) và report 14 ca PW. Nếu kịp, quay thêm video màn hình bước 3–8 làm dự phòng cuối cùng. Khi RAM máy dưới 1 GB trống, Docker có thể dừng container (đã gặp khi tổng duyệt): đóng Word, trình duyệt thừa và VS Code trước demo.

## 7. Sau demo

```powershell
git status --short          # chỉ còn file report/artifact bị git-ignore
git restore qa/pairwise     # nếu bước 6 đã sinh lại file
```

Không commit `reports/`, `artifacts/`, `.env`, trace hoặc ảnh có cookie hay mật khẩu.

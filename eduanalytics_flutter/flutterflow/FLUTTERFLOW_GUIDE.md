# Hướng dẫn dựng ứng dụng trên FlutterFlow (`app.flutterflow.io`)

Vì FlutterFlow là nền tảng kéo-thả trên cloud (không mở trực tiếp file Dart cục bộ thành cây widget kéo-thả), bạn có 2 cách dùng:
- **Cách 1 (Chạy ngay toàn bộ code)**: Dùng project Flutter hoàn chỉnh trong `eduanalytics_flutter/` (xem `eduanalytics_flutter/README.md`).
- **Cách 2 (Dựng trực quan trên web FlutterFlow)**: Làm theo 5 bước dưới đây để kết nối MongoDB (qua Flask API) và dùng lại các Custom Functions / Custom Widget đã viết sẵn.

---

## Bước 1: Bật MongoDB và Flask API (đã bật sẵn CORS)
File `eduanalytics_web/web/app.py` đã được bổ sung header CORS (`Access-Control-Allow-Origin: *`) và lắng nghe trên `0.0.0.0:5000`.

Chạy backend:
```powershell
cd eduanalytics_web\web
py -3.12 app.py
```

> **Lưu ý khi test trên FlutterFlow Web (`app.flutterflow.io`):**
> Trình duyệt trên `https://app.flutterflow.io` chạy HTTPS nên sẽ chặn gọi về `http://localhost:5000` (Mixed Content) khi chạy Test Mode trên cloud.
> - Nếu chạy **Local Run** (FlutterFlow Desktop) hoặc **Android Emulator** (`http://10.0.2.2:5000`), gọi trực tiếp được.
> - Nếu test trên trình duyệt cloud FlutterFlow, hãy tunnel cổng `5000` ra HTTPS (ví dụ `ngrok http 5000` hoặc Cloudflare Tunnel) rồi lấy URL `https://...` làm `Base URL`, đồng thời cấu hình fallback JSON phòng khi server tắt.

---

## Bước 2: Khai báo App State trong FlutterFlow
Vào **App Values → App State**, tạo các biến sau:
| Tên biến | Kiểu | Giá trị mặc định | Persisted |
|---|---|---|---|
| `studentsRaw` | `JSON` (Is List = true) | `[]` | Có (dùng làm cache offline) |
| `coursesRaw` | `JSON` (Is List = true) | `[]` | Có |
| `isOfflineFallback` | `Boolean` | `false` | Không |
| `chartMode` | `String` | `"gpa"` | Không |
| `selectedBand` | `Integer` | `-1` | Không |
| `searchQuery` | `String` | `""` | Không |
| `levelFilter` | `String` | `""` | Không |
| `sortBy` | `String` | `"gpa"` | Không |
| `highGpa` | `Double` | `4.5` | Không |
| `medGpa` | `Double` | `5.5` | Không |
| `medAtt` | `Double` | `70.0` | Không |
| `expandedStudentId` | `String` | `""` | Không |

*(Mẹo offline: Bạn có thể copy mảng JSON mặc định vào giá trị khởi tạo của `studentsRaw` / `coursesRaw` hoặc bật Persisted để lần mở app sau vẫn hiển thị khi mất mạng).*

---

## Bước 3: Tạo API Calls
Vào **API Calls → + Add → Create Group** (`EduAnalyticsAPI`), nhập Base URL (ví dụ `https://<ngrok-url>` hoặc `http://localhost:5000`):

1. **`getStudents`**: `GET /api/students` (trả danh sách 223 SV kèm `cluster`, `contact_status`, `contact_note`).
2. **`getStudentDetail`**: `GET /api/students/[studentId]` (trả hồ sơ SV + lịch sử các môn từ `ket_qua_hoc_tap`).
3. **`saveStudentContact`**: `POST /api/students/[studentId]/contact`, Body JSON `{"contact_status": "<status>", "contact_note": "<note>"}` (lưu trực tiếp vào `nhat_ky_tu_van` trong MongoDB).
4. **`getCourses`**: `GET /api/courses` (Aggregation Framework theo học phần).
5. **`getSemesters`**: `GET /api/semesters` (Aggregation Framework theo học kỳ).
6. **`getAnalytics`**: `GET /api/analytics` (kết quả Spark MLlib: LR/DT/RF, Feature Importance, K-Means).

Ở Action **On Page Load** của `DashboardPage`:
1. Gọi `EduAnalyticsAPI.getStudents` -> Nếu `Succeeded`: cập nhật `AppState.studentsRaw = jsonBody`, `isOfflineFallback = false`. Nếu `Failed`: đặt `isOfflineFallback = true` (giữ nguyên dữ liệu cache/mặc định trong `studentsRaw`).
2. Gọi `EduAnalyticsAPI.getCourses` -> Nếu `Succeeded`: cập nhật `AppState.coursesRaw = jsonBody`.

---

## Bước 4: Dán Custom Functions & Custom Widget
1. Vào **Custom Code → Functions → + Add**, tạo lần lượt 4 hàm trong file `flutterflow/custom_functions.dart`:
   - `computeRiskLevel`
   - `computeRiskReasons`
   - `countRiskLevels`
   - `filterAndSortStudents`
2. Vào **Custom Code → Widgets → + Add**, tạo widget `StackedDistributionChart` từ file `flutterflow/custom_stacked_chart_widget.dart` với đúng các tham số đã chú thích ở đầu file.

---

## Bước 5: Ráp cây giao diện trên `DashboardPage`
Dựng `Column` (scrollable) theo thứ tự từ trên xuống:
1. **Tiêu đề + Banner trạng thái kết nối** (hiển thị "Đang đọc từ MongoDB" hoặc "Chế độ offline dự phòng" dựa vào `isOfflineFallback`).
2. **Thanh tỷ lệ 3 màu (Split Bar)**: dùng `Row` gồm 3 `Container` (màu `#C0392B`, `#D99A06`, `#2F7D5B`), `Expanded` theo giá trị trả về của `countRiskLevels(...)` tại index `[0]`, `[1]`, `[2]`.
3. **Thẻ Biểu đồ phân bố**:
   - 2 nút tab (`Theo điểm tổng kết`, `Theo chuyên cần`) cập nhật `chartMode` (`'gpa'` / `'att'`) và reset `selectedBand = -1`.
   - Đặt Custom Widget `StackedDistributionChart` bên dưới, truyền `studentsJson = studentsRaw`, `mode = chartMode`, `selectedBand = selectedBand`, `highGpa`, `medGpa`, `medAtt`, và action `onBandTap` cập nhật `AppState.selectedBand = bandIndex`.
4. **Thẻ Bộ lọc & Ngưỡng**:
   - `TextField` tìm mã SV -> Action `On Change` cập nhật `searchQuery`.
   - 2 `DropDown` (`Mức cảnh báo`: `"" / "CAO" / "TB" / "THAP"` và `Sắp xếp`: `"gpa" / "att" / "fail" / "id"`).
   - 3 `TextField` nhập số cho `highGpa`, `medGpa`, `medAtt`.
5. **Danh sách sinh viên (`ListView`)**:
   - Generate Dynamic Children từ `filterAndSortStudents(...)`.
   - Mỗi item hiển thị `$.student_id`, Badge màu từ `computeRiskLevel(...)`, thanh `LinearProgressIndicator` cho `$.gpa / 10` và `$.att / 100`, số lần không đạt `$.n_fail`.
   - Khi bấm vào dòng: toggle `expandedStudentId`; hiển thị hộp lý do bằng `computeRiskReasons(...)` khi `expandedStudentId == $.student_id`.
6. **Bảng kết quả theo học phần (`DataTable` hoặc `ListView`)**:
   - Generate Children từ `coursesRaw` (`$.course`, `$.n`, `$.gpa`, `$.fail_pct`, `$.relearn_pct`).

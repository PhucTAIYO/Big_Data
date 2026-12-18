# EduAnalytics Flutter (MongoDB + Spark MLlib)

Ứng dụng hoàn chỉnh phân tích kết quả học tập và cảnh báo sinh viên với **MongoDB**, **Spark MLlib**, **Flask API** và **Flutter / FlutterFlow**.

## 4 Phân hệ chính trong ứng dụng
1. **Cảnh báo sinh viên**: KPI tổng hợp, thanh phân bố 3 mức, biểu đồ cột xếp chồng tương tác (theo Điểm tổng kết / Chuyên cần), bộ lọc theo mã SV / mức cảnh báo / trạng thái cố vấn, chỉnh ngưỡng động, xuất CSV và mở chi tiết sinh viên.
2. **Hồ sơ chi tiết sinh viên & Nhật ký cố vấn**: Xem toàn bộ lịch sử học phần (`ket_qua_hoc_tap`), lý do cảnh báo, cụm K-Means, cập nhật trạng thái (`Chưa liên hệ` / `Đang theo dõi` / `Đã liên hệ`) + ghi chú lưu trực tiếp vào MongoDB (`nhat_ky_tu_van`).
3. **Phân tích Spark MLlib & K-Means**: So sánh 3 mô hình `Logistic Regression`, `Decision Tree`, `Random Forest` (3 lớp, Nhị phân AUC, 5-Fold CV AUC), biểu đồ `Feature Importance` và hồ sơ 3 cụm `K-Means` kèm điểm Silhouette.
4. **Thống kê Học phần & Học kỳ + Hệ thống**: Tỷ lệ Đạt / Học lại / Không đạt cho 6 học phần và 3 học kỳ từ MongoDB Aggregation Framework, cấu hình URL API, đổi giao diện Sáng / Tối.

## Cấu trúc chạy toàn bộ hệ thống (MongoDB + Spark + Flask + Flutter)
1. **Chạy lại Spark & nạp đầy đủ 4 collection vào MongoDB** (trong `ma_nguon/`):
   ```powershell
   cd ma_nguon
   $env:SPARK_LOCAL_HOSTNAME = "localhost"
   py -3.12 03_eduanalytics_spark.py
   py -3.12 02_load_mongodb.py
   ```
   *(Nạp các collection: `ket_qua_hoc_tap`, `sinh_vien_canh_bao`, `ket_qua_phan_tich_spark`, `nhat_ky_tu_van`).*
2. **Chạy Flask API** (trong `eduanalytics_web/web/`):
   ```powershell
   cd eduanalytics_web\web
   py -3.12 app.py
   ```
3. **Chạy ứng dụng Flutter** (sau khi cài Flutter SDK):
   ```powershell
   cd eduanalytics_flutter
   flutter create . --project-name eduanalytics_flutter
   flutter pub get
   flutter run -d chrome
   ```
   *(Khi chưa bật MongoDB/Flask, app vẫn chạy được đầy đủ cả 4 phân hệ bằng dữ liệu dự phòng 223 sinh viên, 600 bản ghi học phần và `results.json`).*

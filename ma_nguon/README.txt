EduAnalytics - mã nguồn xử lý dữ liệu
Xem hướng dẫn đầy đủ trong HuongDan_ChayUngDung.txt (thư mục gốc dự án).
Tóm tắt (đặt 18_education.xlsx cùng thư mục, dùng Python 3.12, Java 17/21):
  py -3.12 -m pip install pandas openpyxl pyspark pymongo matplotlib
  py -3.12 01_clean_data.py                -> education_clean.csv
  $env:SPARK_LOCAL_HOSTNAME = "localhost"
  py -3.12 03_eduanalytics_spark.py        -> results.json, students_alert.csv
  py -3.12 02_load_mongodb.py              -> nạp MongoDB (cần mongod đang chạy)
  py -3.12 04_make_charts.py               -> thư mục fig/ (biểu đồ dùng trong báo cáo; cần mkdir fig)
Web: xem thư mục eduanalytics_web\web\README.txt

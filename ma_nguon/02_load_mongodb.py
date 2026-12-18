# Nạp dữ liệu vào MongoDB (cần MongoDB đang chạy: mongodb://localhost:27017)
# Chạy sau 01_clean_data.py và 03_eduanalytics_spark.py (để có students_alert.csv và results.json)
import json
import pandas as pd
from pymongo import MongoClient, ASCENDING
db = MongoClient("mongodb://localhost:27017")["eduanalytics"]
df = pd.read_csv("education_clean.csv")
col = db["ket_qua_hoc_tap"]; col.drop()
col.insert_many(df.to_dict("records"))
col.create_index([("student_id", ASCENDING), ("semester", ASCENDING)])
col.create_index([("course_code", ASCENDING)])
print("ket_qua_hoc_tap:", col.count_documents({}))
try:
    al = pd.read_csv("students_alert.csv").round(2)
    c2 = db["sinh_vien_canh_bao"]; c2.drop()
    c2.insert_many(al.to_dict("records"))
    c2.create_index([("student_id", ASCENDING)], unique=True); c2.create_index([("level", ASCENDING)])
    print("sinh_vien_canh_bao:", c2.count_documents({}))
except FileNotFoundError:
    print("Chưa có students_alert.csv - hãy chạy 03_eduanalytics_spark.py trước.")
try:
    with open("results.json", "r", encoding="utf-8") as f:
        res = json.load(f)
    c3 = db["ket_qua_phan_tich_spark"]; c3.drop()
    c3.insert_one({"_id": "latest", **res})
    print("ket_qua_phan_tich_spark: 1")
except FileNotFoundError:
    print("Chưa có results.json - hãy chạy 03_eduanalytics_spark.py trước.")
c4 = db["nhat_ky_tu_van"]
c4.create_index([("student_id", ASCENDING)], unique=True)
print("nhat_ky_tu_van:", c4.count_documents({}))

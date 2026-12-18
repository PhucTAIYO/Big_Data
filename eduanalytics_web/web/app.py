"""EduAnalytics API & Web: đọc/ghi MongoDB và phục vụ ứng dụng Flutter/Web.
Chạy:  py -3.12 app.py   rồi mở http://localhost:5000
"""
from datetime import datetime, timezone
import json
import os
from flask import Flask, jsonify, request, send_from_directory
from pymongo import MongoClient
from pymongo.errors import PyMongoError

MONGO_URI = os.environ.get("MONGO_URI", "mongodb://localhost:27017")
DB_NAME = os.environ.get("MONGO_DB", "eduanalytics")
RESULTS_JSON_PATH = os.path.abspath(
    os.path.join(os.path.dirname(__file__), "..", "..", "ma_nguon", "results.json")
)
VALID_CONTACT_STATUSES = {"chua_lien_he", "dang_theo_doi", "da_lien_he"}

app = Flask(__name__, static_folder="static")
db = MongoClient(MONGO_URI, serverSelectionTimeoutMS=3000)[DB_NAME]


@app.after_request
def add_cors_headers(response):
    """Cho phép Flutter Web / FlutterFlow / ứng dụng di động gọi API từ origin khác."""
    response.headers["Access-Control-Allow-Origin"] = "*"
    response.headers["Access-Control-Allow-Methods"] = "GET, POST, OPTIONS"
    response.headers["Access-Control-Allow-Headers"] = "Content-Type"
    return response


@app.route("/")
def index():
    return send_from_directory("static", "index.html")


@app.route("/api/students")
def students():
    """Danh sách sinh viên + chỉ số tổng hợp, gộp với nhật ký cố vấn học tập."""
    contacts = {
        c["student_id"]: c
        for c in db["nhat_ky_tu_van"].find({}, {"_id": 0})
    }
    rows = []
    for d in db["sinh_vien_canh_bao"].find({}, {"_id": 0, "level": 0}).sort("gpa", 1):
        sid = d["student_id"]
        c = contacts.get(sid, {})
        rows.append({
            "student_id": sid,
            "n_rec": int(d["n_rec"]),
            "gpa": round(d["gpa"], 2),
            "att": round(d["att"], 1),
            "hours": round(d["hours"], 1),
            "logins": round(d["logins"], 1),
            "n_fail": int(d["n_fail"]),
            "n_relearn": int(d["n_relearn"]),
            "cluster": int(d["cluster"]) if d.get("cluster") is not None else None,
            "contact_status": c.get("contact_status", "chua_lien_he"),
            "contact_note": c.get("contact_note", ""),
            "updated_at": c.get("updated_at"),
        })
    return jsonify(rows)


@app.route("/api/students/<student_id>")
def student_detail(student_id):
    """Chi tiết hồ sơ sinh viên, lịch sử từng học phần và nhật ký tư vấn."""
    sid = student_id.strip().upper()
    summary = db["sinh_vien_canh_bao"].find_one({"student_id": sid}, {"_id": 0})
    if not summary:
        return jsonify({"error": f"Không tìm thấy sinh viên {sid}"}), 404

    records = list(
        db["ket_qua_hoc_tap"]
        .find({"student_id": sid}, {"_id": 0})
        .sort([("semester", 1), ("course_code", 1)])
    )
    contact = db["nhat_ky_tu_van"].find_one({"student_id": sid}, {"_id": 0}) or {}

    return jsonify({
        "student": {
            "student_id": sid,
            "n_rec": int(summary["n_rec"]),
            "gpa": round(summary["gpa"], 2),
            "att": round(summary["att"], 1),
            "hours": round(summary["hours"], 1),
            "logins": round(summary["logins"], 1),
            "n_fail": int(summary["n_fail"]),
            "n_relearn": int(summary["n_relearn"]),
            "cluster": int(summary["cluster"]) if summary.get("cluster") is not None else None,
            "contact_status": contact.get("contact_status", "chua_lien_he"),
            "contact_note": contact.get("contact_note", ""),
            "updated_at": contact.get("updated_at"),
        },
        "records": records,
    })


@app.route("/api/students/<student_id>/contact", methods=["POST", "OPTIONS"])
def update_student_contact(student_id):
    """Lưu trạng thái liên hệ và ghi chú của cố vấn học tập vào MongoDB."""
    if request.method == "OPTIONS":
        return ("", 204)

    sid = student_id.strip().upper()
    payload = request.get_json(silent=True) or {}
    status = str(payload.get("contact_status", "chua_lien_he")).strip()
    if status not in VALID_CONTACT_STATUSES:
        return jsonify({"error": "Trạng thái liên hệ không hợp lệ"}), 400

    note = str(payload.get("contact_note", "")).strip()
    now_iso = datetime.now(timezone.utc).isoformat()

    db["nhat_ky_tu_van"].update_one(
        {"student_id": sid},
        {
            "$set": {
                "student_id": sid,
                "contact_status": status,
                "contact_note": note,
                "updated_at": now_iso,
            }
        },
        upsert=True,
    )
    return jsonify({
        "student_id": sid,
        "contact_status": status,
        "contact_note": note,
        "updated_at": now_iso,
    })


@app.route("/api/courses")
def courses():
    """Thống kê theo học phần bằng Aggregation Framework trên ket_qua_hoc_tap."""
    pipeline = [
        {"$group": {
            "_id": "$course_code",
            "n": {"$sum": 1},
            "gpa": {"$avg": "$gpa10"},
            "att": {"$avg": "$attendance_rate"},
            "khong_dat": {"$sum": {"$cond": [{"$eq": ["$result", "Khong_dat"]}, 1, 0]}},
            "hoc_lai": {"$sum": {"$cond": [{"$eq": ["$result", "Hoc_lai"]}, 1, 0]}},
        }},
        {"$sort": {"_id": 1}},
    ]
    out = []
    for d in db["ket_qua_hoc_tap"].aggregate(pipeline):
        out.append({
            "course": d["_id"],
            "n": d["n"],
            "gpa": round(d["gpa"], 2),
            "att": round(d["att"], 1),
            "fail_pct": round(d["khong_dat"] / d["n"] * 100, 1),
            "relearn_pct": round(d["hoc_lai"] / d["n"] * 100, 1),
        })
    return jsonify(out)


@app.route("/api/semesters")
def semesters():
    """Thống kê theo học kỳ bằng Aggregation Framework trên ket_qua_hoc_tap."""
    pipeline = [
        {"$group": {
            "_id": "$semester",
            "n": {"$sum": 1},
            "gpa": {"$avg": "$gpa10"},
            "att": {"$avg": "$attendance_rate"},
            "khong_dat": {"$sum": {"$cond": [{"$eq": ["$result", "Khong_dat"]}, 1, 0]}},
            "hoc_lai": {"$sum": {"$cond": [{"$eq": ["$result", "Hoc_lai"]}, 1, 0]}},
        }},
        {"$sort": {"_id": 1}},
    ]
    out = []
    for d in db["ket_qua_hoc_tap"].aggregate(pipeline):
        out.append({
            "semester": d["_id"],
            "n": d["n"],
            "gpa": round(d["gpa"], 2),
            "att": round(d["att"], 1),
            "fail_pct": round(d["khong_dat"] / d["n"] * 100, 1),
            "relearn_pct": round(d["hoc_lai"] / d["n"] * 100, 1),
        })
    return jsonify(out)


@app.route("/api/analytics")
def analytics():
    """Kết quả Spark MLlib (LR/DT/RF, CV AUC, Feature Importance, K-Means)."""
    doc = db["ket_qua_phan_tich_spark"].find_one({"_id": "latest"}, {"_id": 0})
    if doc:
        return jsonify(doc)
    if os.path.exists(RESULTS_JSON_PATH):
        with open(RESULTS_JSON_PATH, "r", encoding="utf-8") as f:
            return jsonify(json.load(f))
    return jsonify({"error": "Chưa có kết quả phân tích Spark MLlib."}), 404


@app.route("/api/overview")
def overview():
    """Chỉ số tổng quan hệ thống từ MongoDB."""
    total_records = db["ket_qua_hoc_tap"].count_documents({})
    total_students = db["sinh_vien_canh_bao"].count_documents({})
    contacted = db["nhat_ky_tu_van"].count_documents({"contact_status": "da_lien_he"})
    following = db["nhat_ky_tu_van"].count_documents({"contact_status": "dang_theo_doi"})
    return jsonify({
        "total_records": total_records,
        "total_students": total_students,
        "contacted": contacted,
        "following": following,
    })


@app.errorhandler(PyMongoError)
def on_error(e):
    return jsonify({"error": "Không đọc được MongoDB. Hãy kiểm tra dịch vụ MongoDB đã chạy và đã chạy 02_load_mongodb.py."}), 500


if __name__ == "__main__":
    app.run(host=os.environ.get("FLASK_HOST", "0.0.0.0"), port=5000, debug=False)

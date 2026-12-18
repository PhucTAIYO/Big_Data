# Khôi phục điểm bị Excel đổi thành ngày, tính gpa10, xuất education_clean.csv
import pandas as pd, datetime
d = pd.read_excel('18_education.xlsx')
isd = lambda v: isinstance(v, (datetime.datetime, pd.Timestamp))
def fx(v): return round(v.day + v.month/10, 1) if isd(v) else float(v)   # ngày + tháng/10
for c in ['assignment_score', 'midterm_score', 'final_score']:
    d[c] = d[c].map(fx)
d['gpa10'] = (0.1*d.assignment_score + 0.3*d.midterm_score + 0.6*d.final_score).round(2)
d.to_csv('education_clean.csv', index=False)
print(d.shape)

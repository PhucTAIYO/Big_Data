import json, pandas as pd, numpy as np, matplotlib
matplotlib.use('Agg')
import matplotlib.pyplot as plt
from matplotlib.patches import FancyBboxPatch, FancyArrowPatch
plt.rcParams.update({'font.family':'DejaVu Sans','font.size':10,'axes.spines.top':False,'axes.spines.right':False})
import os; os.makedirs("fig",exist_ok=True)
R=json.load(open('results.json')); d=pd.read_csv('education_clean.csv'); s=pd.read_csv('students_alert.csv')
C={'Dat':'#2E7D32','Hoc_lai':'#F9A825','Khong_dat':'#C62828'}; B='#1F4E79'
def save(f,n): f.savefig(f'fig/{n}.png',dpi=200,bbox_inches='tight'); plt.close(f)
# 1 architecture
f,ax=plt.subplots(figsize=(9,3.5)); ax.axis('off'); ax.set_xlim(0,100); ax.set_ylim(12,50)
def box(x,y,w,h,t,c='#DCE9F5',ec=B,fs=9):
    ax.add_patch(FancyBboxPatch((x,y),w,h,boxstyle='round,pad=0.4,rounding_size=1.2',fc=c,ec=ec,lw=1.3)); ax.text(x+w/2,y+h/2,t,ha='center',va='center',fontsize=fs)
def arr(x1,y1,x2,y2): ax.add_patch(FancyArrowPatch((x1,y1),(x2,y2),arrowstyle='-|>',mutation_scale=14,color='#444',lw=1.3))
box(1,36,17,12,'Nguồn dữ liệu\n18_education.xlsx\n(600 bản ghi)','#FFF3CD','#B8860B')
box(23,36,17,12,'Làm sạch\n(Python / pandas)\nkhôi phục điểm,\nchuẩn hoá kiểu','#E8F5E9','#2E7D32')
box(45,36,17,12,'MongoDB\nket_qua_hoc_tap\nsinh_vien_canh_bao')
box(67,36,17,12,'Apache Spark\n(DataFrame / SQL)\nthống kê, đặc trưng','#EDE7F6','#5E35B1')
box(45,16,17,12,'Spark MLlib\nLR · DT · RF\nK-Means','#EDE7F6','#5E35B1')
box(67,16,17,12,'Công cụ cảnh báo\nquy tắc ngưỡng\n3 mức: Cao/TB/Thấp','#FDECEA','#C62828')
box(23,16,17,12,'Biểu đồ &\nbáo cáo\n(matplotlib)','#E8F5E9','#2E7D32')
box(1,16,17,12,'Cố vấn học tập\nnhận danh sách\nsinh viên cảnh báo','#FFF3CD','#B8860B')
arr(18.6,42,22.4,42);arr(40.6,42,44.4,42);arr(62.6,42,66.4,42);arr(75.5,35.4,75.5,28.6);arr(66.4,22,62.6,22);arr(44.4,22,40.6,22);arr(22.4,22,18.6,22)
arr(53.5,35.4,53.5,28.6)

save(f,'arch')
# 2 result dist
f,ax=plt.subplots(figsize=(5.5,3.4)); v=d.result.value_counts().reindex(['Dat','Hoc_lai','Khong_dat'])
b=ax.bar(['Đạt','Học lại','Không đạt'],v.values,color=[C[k] for k in v.index])
for r,x in zip(b,v.values): ax.text(r.get_x()+r.get_width()/2,x+6,f'{x} ({x/6:.1f}%)',ha='center')
ax.set_ylabel('Số bản ghi'); ax.set_ylim(0,480); save(f,'result_dist')
# 3 by course stacked
ct=pd.crosstab(d.course_code,d.result,normalize='index')[['Dat','Hoc_lai','Khong_dat']]*100
f,ax=plt.subplots(figsize=(6.2,3.5)); bot=np.zeros(len(ct))
for k,l in zip(['Dat','Hoc_lai','Khong_dat'],['Đạt','Học lại','Không đạt']):
    ax.bar(ct.index,ct[k],bottom=bot,color=C[k],label=l)
    for i,(x,b0) in enumerate(zip(ct[k],bot)): ax.text(i,b0+x/2,f'{x:.0f}',ha='center',va='center',color='white',fontsize=8)
    bot+=ct[k].values
ax.set_ylabel('Tỷ lệ (%)'); ax.legend(ncol=3,loc='upper center',bbox_to_anchor=(.5,1.15),frameon=False); save(f,'course')
# 4 semester
sm=d.groupby('semester').apply(lambda g:pd.Series({'Không đạt':(g.result=='Khong_dat').mean()*100,'Học lại':(g.result=='Hoc_lai').mean()*100})).loc[['HK1_2025','HK2_2025','HK1_2026']]
f,ax=plt.subplots(figsize=(5.5,3.3)); sm.plot.bar(ax=ax,color=[C['Khong_dat'],C['Hoc_lai']],rot=0,width=.65)
for c in ax.containers: ax.bar_label(c,fmt='%.1f',fontsize=8)
ax.set_xlabel('');ax.set_ylabel('Tỷ lệ (%)');ax.legend(frameon=False); save(f,'semester')
# 5 hist
f,(a1,a2)=plt.subplots(1,2,figsize=(7,3.1))
a1.hist(d.gpa10,bins=20,color=B,edgecolor='white');a1.axvline(4,color='#C62828',ls='--');a1.set_xlabel('Điểm tổng kết (thang 10)');a1.set_ylabel('Số bản ghi')
a2.hist(d.attendance_rate,bins=20,color='#5E35B1',edgecolor='white');a2.axvline(80,color='#C62828',ls='--');a2.set_xlabel('Tỷ lệ chuyên cần (%)')
f.tight_layout(); save(f,'hist')
# 6 corr
cols=['attendance_rate','assignment_score','midterm_score','final_score','study_hours_week','learning_platform_logins','gpa10']
nm=['Chuyên cần','Điểm BT','Giữa kỳ','Cuối kỳ','Giờ học/tuần','Đăng nhập LMS','Điểm TK']
x=d[cols].copy(); x['Rủi ro']=(d.result!='Dat').astype(int); cm=x.corr()
f,ax=plt.subplots(figsize=(6,4.8)); im=ax.imshow(cm,cmap='RdBu_r',vmin=-1,vmax=1)
lab=nm+['Rủi ro\n(≠Đạt)']; ax.set_xticks(range(8));ax.set_yticks(range(8));ax.set_xticklabels(lab,rotation=40,ha='right');ax.set_yticklabels(lab)
for i in range(8):
    for j in range(8): ax.text(j,i,f'{cm.iloc[i,j]:.2f}',ha='center',va='center',fontsize=7,color='white' if abs(cm.iloc[i,j])>.6 else 'black')
ax.spines[:].set_visible(False); f.colorbar(im,fraction=.04); save(f,'corr')
R2={'corr_risk':{n:round(float(cm.loc[c,'Rủi ro']),3) for c,n in zip(cols,nm)}}
# 7 models
mods=['LogisticRegression','DecisionTree','RandomForest']; lbl=['Logistic\nRegression','Decision\nTree','Random\nForest']
f,(a1,a2)=plt.subplots(1,2,figsize=(7.2,3.3))
acc=[R['multi'][m]['accuracy'] for m in mods]; a1.bar(lbl,acc,color=B); a1.axhline(R['test_major'],color='#C62828',ls='--'); a1.text(2.45,R['test_major']+.01,'baseline lớp đa số\n'+f"{R['test_major']:.3f}",ha='right',fontsize=8,color='#C62828')
for i,v in enumerate(acc): a1.text(i,v/2,f'{v:.3f}',ha='center',color='white')
a1.set_ylim(0,.9);a1.set_title('Accuracy – 3 lớp',fontsize=10)
auc=[R['binary'][m]['auc'] for m in mods]; a2.bar(lbl,auc,color='#5E35B1'); a2.axhline(.5,color='#C62828',ls='--'); a2.text(2.45,.52,'ngẫu nhiên = 0.5',ha='right',fontsize=8,color='#C62828')
for i,v in enumerate(auc): a2.text(i,v/2,f'{v:.3f}',ha='center',color='white')
a2.set_ylim(0,.9);a2.set_title('AUC – Đạt / Không đạt (nhị phân)',fontsize=10); f.tight_layout(); save(f,'models')
# 8 feature importance
fn=['Chuyên cần','Điểm BT','Giữa kỳ','Cuối kỳ','Giờ học/tuần','Đăng nhập LMS']+['Môn '+str(i) for i in range(1,6)]+['HK '+str(i) for i in range(1,3)]
fi=np.array(R['multi']['_fi']); o=np.argsort(fi)
f,ax=plt.subplots(figsize=(5.5,4)); ax.barh([fn[i] for i in o],fi[o],color=B); ax.set_xlabel('Độ quan trọng (Random Forest)'); save(f,'fi')
# 9 silhouette + clusters
f,(a1,a2)=plt.subplots(1,2,figsize=(7.2,3.2))
ks=sorted(map(int,R['silhouette'])); a1.plot(ks,[R['silhouette'][str(k)] for k in ks],'o-',color=B); a1.set_xlabel('Số cụm k'); a1.set_ylabel('Silhouette'); a1.set_xticks(ks)
cl=pd.DataFrame(R['clusters']); a2.scatter(cl.att,cl.gpa,s=cl.n*8,color=['#F9A825','#C62828','#2E7D32'],alpha=.8)
for _,r in cl.iterrows(): a2.annotate(f"Cụm {int(r.prediction)} (n={int(r.n)})",(r.att,r.gpa),xytext=(6,6),textcoords='offset points',fontsize=8)
a2.set_xlabel('Chuyên cần TB (%)');a2.set_ylabel('Điểm TK TB');a2.set_xlim(60,86);a2.set_ylim(4,7.5); f.tight_layout(); save(f,'kmeans')
# 10 alert
f,(a1,a2)=plt.subplots(1,2,figsize=(7.2,3.4),gridspec_kw={'width_ratios':[1,1.6]})
cc={'CAO':'#C62828','TRUNG_BINH':'#F9A825','THAP':'#2E7D32'}; nmv={'CAO':'Cao','TRUNG_BINH':'Trung bình','THAP':'Thấp'}
vc=s.level.value_counts().reindex(['CAO','TRUNG_BINH','THAP']); a1.bar([nmv[k] for k in vc.index],vc.values,color=[cc[k] for k in vc.index])
for i,v in enumerate(vc.values): a1.text(i,v+2,str(v),ha='center')
a1.set_ylabel('Số sinh viên'); a1.set_title('Mức cảnh báo',fontsize=10)
for k in cc: g=s[s.level==k]; a2.scatter(g.att,g.gpa,s=14,color=cc[k],label=nmv[k],alpha=.8)
a2.set_xlabel('Chuyên cần TB (%)');a2.set_ylabel('Điểm TK TB');a2.legend(frameon=False,fontsize=8); a2.set_title('Phân bố sinh viên',fontsize=10); f.tight_layout(); save(f,'alert')
json.dump(R2,open('extra.json','w'),ensure_ascii=False); print(R2)

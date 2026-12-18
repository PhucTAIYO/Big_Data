import json
from pyspark.sql import SparkSession, functions as F
from pyspark.ml.feature import StringIndexer, VectorAssembler, StandardScaler, OneHotEncoder
from pyspark.ml.classification import LogisticRegression, DecisionTreeClassifier, RandomForestClassifier
from pyspark.ml.evaluation import MulticlassClassificationEvaluator, BinaryClassificationEvaluator
from pyspark.ml.clustering import KMeans
from pyspark.ml.evaluation import ClusteringEvaluator
from pyspark.ml import Pipeline
spark=SparkSession.builder.master("local[2]").appName("EduAnalytics").config("spark.ui.enabled","false").config("spark.sql.shuffle.partitions","4").config("spark.driver.memory","2g").getOrCreate()
spark.sparkContext.setLogLevel("ERROR")
df=spark.read.csv("education_clean.csv",header=True,inferSchema=True)
df.printSchema()
R={}
R['n']=df.count(); R['students']=df.select('student_id').distinct().count()
R['by_result']={r['result']:r['count'] for r in df.groupBy('result').count().collect()}
agg=lambda k:[r.asDict() for r in df.groupBy(k).agg(F.count('*').alias('n'),F.round(F.avg('gpa10'),2).alias('gpa'),F.round(F.avg('attendance_rate'),1).alias('att'),F.round(F.avg('study_hours_week'),1).alias('hours'),F.round(F.avg('learning_platform_logins'),1).alias('logins'),F.round(F.avg((F.col('result')!='Dat').cast('int'))*100,1).alias('risk_pct'),F.round(F.avg((F.col('result')=='Khong_dat').cast('int'))*100,1).alias('fail_pct')).orderBy(k).collect()]
R['by_course']=agg('course_code'); R['by_sem']=agg('semester'); R['by_res']=agg('result')
# features
df=df.withColumn('label',F.when(F.col('result')=='Dat',0.0).when(F.col('result')=='Hoc_lai',1.0).otherwise(2.0))
df=df.withColumn('risk',(F.col('label')>0).cast('double'))
num=['attendance_rate','assignment_score','midterm_score','final_score','study_hours_week','learning_platform_logins']
idx=[StringIndexer(inputCol='course_code',outputCol='course_i'),StringIndexer(inputCol='semester',outputCol='sem_i')]
oh=OneHotEncoder(inputCols=['course_i','sem_i'],outputCols=['course_v','sem_v'])
va=VectorAssembler(inputCols=num+['course_v','sem_v'],outputCol='features')
train,test=df.randomSplit([0.8,0.2],seed=42)
R['train']=train.count(); R['test']=test.count()
def run(task,labelcol,models):
    out={}
    for name,est in models.items():
        est.setLabelCol(labelcol).setFeaturesCol('features')
        m=Pipeline(stages=idx+[oh,va,est]).fit(train); p=m.transform(test)
        ev=lambda met:MulticlassClassificationEvaluator(labelCol=labelcol,predictionCol='prediction',metricName=met).evaluate(p)
        o=dict(accuracy=ev('accuracy'),f1=ev('f1'),precision=ev('weightedPrecision'),recall=ev('weightedRecall'))
        if labelcol=='risk': o['auc']=BinaryClassificationEvaluator(labelCol='risk',metricName='areaUnderROC').evaluate(p)
        o['confusion']=[[r['prediction'],r[labelcol],r['count']] for r in p.groupBy('prediction',labelcol).count().collect()]
        out[name]=o; print(task,name,{k:round(v,3) for k,v in o.items() if k!='confusion'})
        if name=='RandomForest':
            fi=m.stages[-1].featureImportances.toArray().tolist(); out['_fi']=fi
    return out
mk=lambda:{'LogisticRegression':LogisticRegression(maxIter=100,regParam=0.01),'DecisionTree':DecisionTreeClassifier(maxDepth=5,seed=42),'RandomForest':RandomForestClassifier(numTrees=100,maxDepth=6,seed=42)}
R['multi']=run('multi','label',mk()); R['binary']=run('binary','risk',mk())
# baseline
maj=max(R['by_result'].values())/R['n']; R['baseline_major']=maj
tm=test.groupBy('label').count().collect(); R['test_major']=max(r['count'] for r in tm)/R['test']
# feature importance names
fn=num+['course(5)']*0
R['feat_names']=num+['course_'+str(i) for i in range(5)]+['sem_'+str(i) for i in range(2)]
# k-fold CV for RF binary AUC (honest estimate)
from pyspark.ml.tuning import CrossValidator, ParamGridBuilder
rf=RandomForestClassifier(labelCol='risk',featuresCol='features',seed=42)
pipe=Pipeline(stages=idx+[oh,va,rf])
grid=ParamGridBuilder().addGrid(rf.numTrees,[50,100]).addGrid(rf.maxDepth,[3,5]).build()
cv=CrossValidator(estimator=pipe,estimatorParamMaps=grid,evaluator=BinaryClassificationEvaluator(labelCol='risk'),numFolds=5,seed=42).fit(df)
R['cv_auc']=[float(x) for x in cv.avgMetrics]; R['cv_best']=int(max(range(len(cv.avgMetrics)),key=lambda i:cv.avgMetrics[i]))
# KMeans on student level
stu=df.groupBy('student_id').agg(F.count('*').alias('n_rec'),F.avg('gpa10').alias('gpa'),F.avg('attendance_rate').alias('att'),F.avg('study_hours_week').alias('hours'),F.avg('learning_platform_logins').alias('logins'),F.sum((F.col('result')=='Khong_dat').cast('int')).alias('n_fail'),F.sum((F.col('result')=='Hoc_lai').cast('int')).alias('n_relearn'))
# alert rules
stu=stu.withColumn('level',F.when((F.col('gpa')<4.5)|((F.col('att')<60)&(F.col('n_fail')>=1))|(F.col('n_fail')>=3),'CAO').when((F.col('gpa')<5.5)|(F.col('att')<70)|(F.col('n_fail')>=2),'TRUNG_BINH').otherwise('THAP'))
R['alert']={r['level']:r['count'] for r in stu.groupBy('level').count().collect()}
R['alert_prof']=[r.asDict() for r in stu.groupBy('level').agg(F.round(F.avg('gpa'),2).alias('gpa'),F.round(F.avg('att'),1).alias('att'),F.round(F.avg('n_fail'),2).alias('n_fail')).collect()]
R['alert_top']=[r.asDict() for r in stu.filter("level='CAO'").orderBy('gpa').select('student_id','n_rec','gpa','att','n_fail','n_relearn','level').limit(10).collect()]
# KMeans
va2=VectorAssembler(inputCols=['gpa','att','hours','logins'],outputCol='f0'); s2=va2.transform(stu)
s2=StandardScaler(inputCol='f0',outputCol='fs',withMean=True,withStd=True).fit(s2).transform(s2)
ks={}
for k in [2,3,4,5,6]:
    m=KMeans(k=k,seed=42,featuresCol='fs').fit(s2); ks[k]=ClusteringEvaluator(featuresCol='fs').evaluate(m.transform(s2))
R['silhouette']=ks; print(ks)
kb=3; m=KMeans(k=kb,seed=42,featuresCol='fs').fit(s2); s3=m.transform(s2)
R['clusters']=[r.asDict() for r in s3.groupBy('prediction').agg(F.count('*').alias('n'),F.round(F.avg('gpa'),2).alias('gpa'),F.round(F.avg('att'),1).alias('att'),F.round(F.avg('hours'),1).alias('hours'),F.round(F.avg('logins'),1).alias('logins'),F.round(F.avg('n_fail'),2).alias('n_fail')).orderBy('prediction').collect()]
s3.drop('f0','fs').withColumnRenamed('prediction','cluster').toPandas().to_csv('students_alert.csv',index=False)
R['stu_stats']=stu.select(F.round(F.avg('gpa'),2).alias('g'),F.round(F.avg('att'),1).alias('a'),F.min('n_rec').alias('mn'),F.max('n_rec').alias('mx'),F.round(F.avg('n_rec'),2).alias('av')).first().asDict()
json.dump(R,open('results.json','w'),indent=1,default=str)
spark.stop()

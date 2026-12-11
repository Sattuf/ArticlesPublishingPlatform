class_name LevelDef
extends RefCounted
## أرقام مرحلة واحدة. العالم (WorldDef) يصنعها عند بدء المرحلة.

var world_id := ""
var index := 0
var name := ""              ## الاسم مترجماً
var sky := Color()          ## لون السماء عند الأفق
var night := 0.0            ## 0 نهار ... 1 ليل كامل
var dist := 800.0           ## بُعد القرية بالأمتار
var angle := 0.0            ## اتجاه القرية
var drain := 4.0            ## سرعة نقصان الطاقة في الثانية
var storms := 1             ## عدد غيوم العاصفة
var monster_speed := 7.0    ## سرعة ركض الوحوش
var is_gate := false        ## مرحلة "بوابة" صعبة (5 و10)
var gold_chance := 0.22     ## احتمال كرة ذهبية في كل مجموعة
var ruby_chance := 0.07  ## احتمال ياقوتة حمراء (شحنة إنقاذ)
var wind := 0.0             ## قوة هبّات الرياح (الجبال الثلجية)
var bats := 0               ## عدد الخفافيش (الصحراء)

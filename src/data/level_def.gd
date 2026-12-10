class_name LevelDef
extends RefCounted
## أرقام مرحلة واحدة. العالم (WorldDef) يصنعها عند بدء المرحلة.

var world_id := ""
var index := 0
var name := ""
var sky := Color()          ## لون السماء عند الأفق
var night := 0.0            ## 0 نهار ... 1 ليل كامل
var dist := 800.0           ## بُعد القرية بالأمتار
var angle := 0.0            ## اتجاه القرية
var drain := 4.0            ## سرعة نقصان الطاقة في الثانية
var storms := 1             ## عدد غيوم العاصفة
var monster_speed := 7.0    ## سرعة ركض الوحوش
var extra := {}             ## أرقام خاصة بعالم معيّن (مثل قوة الرياح)

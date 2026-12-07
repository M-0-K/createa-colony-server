# /trigger statistik: eigene Werte im Chat
scoreboard players set @s statistik 0
scoreboard players enable @s statistik
function createa:zeit_anzeige
scoreboard players add @s cs_tode 0
scoreboard players add @s cs_mobs 0
scoreboard players add @s cs_gehen 0
scoreboard players add @s cs_sprint 0
scoreboard players operation @s cs_km = @s cs_gehen
scoreboard players operation @s cs_km += @s cs_sprint
scoreboard players operation @s cs_km /= #100000 cs_tmp
tellraw @s [{"text":"— Deine Statistik —","color":"gold","bold":true}]
tellraw @s [{"text":"Spielzeit: ","color":"gray"},{"score":{"name":"@s","objective":"cs_h"},"color":"yellow"},{"text":" h ","color":"yellow"},{"score":{"name":"@s","objective":"cs_m"},"color":"yellow"},{"text":" min","color":"yellow"}]
tellraw @s [{"text":"Tode: ","color":"gray"},{"score":{"name":"@s","objective":"cs_tode"},"color":"red"}]
tellraw @s [{"text":"Mobs besiegt: ","color":"gray"},{"score":{"name":"@s","objective":"cs_mobs"},"color":"green"}]
tellraw @s [{"text":"Zu Fuss: ","color":"gray"},{"score":{"name":"@s","objective":"cs_km"},"color":"aqua"},{"text":" km","color":"aqua"}]
function createa:sozial/konto
function createa:sozial/statistik with storage createa:konto
execute if score @s cs_soz_konto matches 3600.. run function createa:sozial/xp_hinweis
tellraw @s [{"text":"(gezaehlt seit Pack 1.1.0, Sozialdienst seit 1.3.0)","color":"dark_gray","italic":true}]

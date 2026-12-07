$bossbar add createa:dienst$(id) ""
$bossbar set createa:dienst$(id) max 60
$bossbar set createa:dienst$(id) value $(min)
$bossbar set createa:dienst$(id) color $(farbe)
$bossbar set createa:dienst$(id) name ["",{"text":"$(text): ","color":"$(farbe)"},{"text":"$(min) / 60 min","color":"white"}]
$bossbar set createa:dienst$(id) players @s
$bossbar set createa:dienst$(id) visible true

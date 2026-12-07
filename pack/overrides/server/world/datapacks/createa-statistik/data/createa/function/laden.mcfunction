# Zaehler (zaehlen ab dem ersten Start mit diesem Datenpaket)
scoreboard objectives add cs_zeit minecraft.custom:minecraft.play_time {"text":"Spielzeit"}
scoreboard objectives add cs_tode deathCount {"text":"☠ Tode","color":"red"}
scoreboard objectives add cs_mobs minecraft.custom:minecraft.mob_kills
scoreboard objectives add cs_gehen minecraft.custom:minecraft.walk_one_cm
scoreboard objectives add cs_sprint minecraft.custom:minecraft.sprint_one_cm
scoreboard objectives add cs_h dummy
scoreboard objectives add cs_m dummy
scoreboard objectives add cs_km dummy
scoreboard objectives add cs_tmp dummy
scoreboard objectives add statistik trigger {"text":"Statistik"}
scoreboard objectives add hilfe trigger {"text":"Hilfe"}
# Tode durch Spieler (fuer den Kopf-Drop)
scoreboard objectives add cs_pvp_tod minecraft.killed_by:minecraft.player
scoreboard players set #72000 cs_tmp 72000
scoreboard players set #1200 cs_tmp 1200
scoreboard players set #100000 cs_tmp 100000
# Anzeige nur beim allerersten Laden setzen - danach koennen Admins sie dauerhaft aendern
execute unless score #eingerichtet cs_tmp matches 1 run function createa:erststart
function createa:sozial/laden
schedule function createa:takt 10s replace

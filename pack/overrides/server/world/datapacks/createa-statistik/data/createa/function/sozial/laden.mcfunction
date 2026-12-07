# Sozialstunden: pro 15 h Spielzeit 1 h Sozialdienst im Spawn-Dorf (ab Pack 1.3.0)
# Alle Zeiten in Ticks: 20 = 1 s, 1200 = 1 min, 72000 = 1 h
scoreboard objectives add cs_sozial dummy {"text":"Sozialdienst geleistet (Ticks)"}
scoreboard objectives add cs_soz_dienst dummy
scoreboard objectives add cs_soz_basis dummy
scoreboard objectives add cs_soz_faellig dummy
scoreboard objectives add cs_soz_konto dummy
scoreboard objectives add cs_soz_h dummy
scoreboard objectives add cs_konto dummy {"text":"Sozialkonto (min)","color":"gold"}
scoreboard objectives add cs_id dummy
scoreboard objectives add cs_afk dummy
scoreboard objectives add cs_ry dummy
scoreboard objectives add cs_rp dummy
scoreboard objectives add cs_ry_alt dummy
scoreboard objectives add cs_rp_alt dummy
scoreboard objectives add cs_dh dummy
scoreboard objectives add cs_dm dummy
scoreboard objectives add cs_beitritt minecraft.custom:minecraft.leave_game
scoreboard objectives add dienst trigger {"text":"Sozialdienst"}
scoreboard objectives add cs_soz_xp dummy {"text":"Sozialdienst gegen XP getauscht (Ticks)"}
scoreboard objectives add cs_xp_n dummy
scoreboard objectives add xp trigger {"text":"Überstunden gegen XP"}
scoreboard players set #15 cs_tmp 15
scoreboard players set #60 cs_tmp 60
scoreboard players set #3600 cs_tmp 3600
scoreboard players set #-1 cs_tmp -1
# Teams fuer die Tab-Liste
team add ehrenbuerger {"text":"Ehrenbürger"}
team modify ehrenbuerger color gold
team modify ehrenbuerger prefix {"text":"★ ","color":"gold"}
team add rueckstand {"text":"Sozialstunden im Rückstand"}
team modify rueckstand color red
team modify rueckstand prefix {"text":"⚠ ","color":"red"}
# Dorfbereich nur beim ersten Mal setzen (Platzhalter: ±80 Bloecke um den Spawn X -650 / Z -1389).
# Aendern ohne Update: /function createa:sozial/bereich_setzen {x1:..,z1:..,x2:..,z2:..}
execute unless data storage createa:sozial bereich run function createa:sozial/bereich_setzen {x1:-730,z1:-1469,x2:-570,z2:-1309}
schedule function createa:sozial/sekunde 1s replace
schedule function createa:sozial/erinnerung 3600s replace

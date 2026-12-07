# alle 10 Sekunden: Spielzeit in der Tab-Liste als "X h Y min" anzeigen
execute as @a run function createa:zeit_anzeige
scoreboard players add @a cs_tode 0
scoreboard players enable @a statistik
scoreboard players enable @a hilfe
execute as @a run function createa:sozial/takt_spieler
schedule function createa:takt 10s replace

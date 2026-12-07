# alle 10 Sekunden fuer jeden Spieler: Konto, Team in der Tab-Liste, volle Stunden
execute unless score @s cs_id matches 1.. run function createa:sozial/neu
scoreboard players enable @s dienst
scoreboard players enable @s xp
function createa:sozial/konto
function createa:sozial/teams
function createa:sozial/stunde_pruefen

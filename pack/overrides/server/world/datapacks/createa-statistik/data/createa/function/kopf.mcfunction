# Von einem Spieler getoetet: der eigene Kopf faellt an der Todesstelle als Trophaee
# (laeuft im Tick nach dem Tod, der Spieler steht noch auf dem Todesbildschirm)
scoreboard players set @s cs_pvp_tod 0
loot spawn ~ ~1 ~ loot createa:kopf

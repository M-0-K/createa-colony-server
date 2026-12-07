# ab +1 h: Ehrenbuerger (gold), ab -2 h: Rueckstand (rot), dazwischen kein Team
execute if score @s cs_soz_konto matches 72000.. unless entity @s[team=ehrenbuerger] run team join ehrenbuerger @s
execute if score @s cs_soz_konto matches ..-144000 unless entity @s[team=rueckstand] run team join rueckstand @s
execute if score @s cs_soz_konto matches -143999..71999 if entity @s[team=ehrenbuerger] run team leave @s
execute if score @s cs_soz_konto matches -143999..71999 if entity @s[team=rueckstand] run team leave @s

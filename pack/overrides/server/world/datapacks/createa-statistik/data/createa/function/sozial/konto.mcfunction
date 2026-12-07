# Sozialkonto von @s berechnen und fuer Texte in storage createa:konto ablegen
#   faellig = (Spielzeit seit Einfuehrung - Zeit im Dienst) / 15   (Dienstzeit erzeugt keine neue Pflicht)
#   Konto   = geleistet (Dienst + Gutschriften) - faellig - gegen XP getauscht
scoreboard players add @s cs_zeit 0
scoreboard players add @s cs_sozial 0
scoreboard players add @s cs_soz_dienst 0
scoreboard players add @s cs_soz_xp 0
scoreboard players operation @s cs_soz_faellig = @s cs_zeit
scoreboard players operation @s cs_soz_faellig -= @s cs_soz_basis
scoreboard players operation @s cs_soz_faellig -= @s cs_soz_dienst
scoreboard players operation @s cs_soz_faellig /= #15 cs_tmp
execute if score @s cs_soz_faellig matches ..-1 run scoreboard players set @s cs_soz_faellig 0
scoreboard players operation @s cs_soz_konto = @s cs_sozial
scoreboard players operation @s cs_soz_konto -= @s cs_soz_faellig
scoreboard players operation @s cs_soz_konto -= @s cs_soz_xp
# Betrag in Minuten, fuer Admins mit Vorzeichen in cs_konto
scoreboard players operation @s cs_tmp = @s cs_soz_konto
execute if score @s cs_tmp matches ..-1 run scoreboard players operation @s cs_tmp *= #-1 cs_tmp
scoreboard players operation @s cs_tmp /= #1200 cs_tmp
scoreboard players operation @s cs_konto = @s cs_tmp
execute if score @s cs_soz_konto matches ..-1 run scoreboard players operation @s cs_konto *= #-1 cs_tmp
function createa:sozial/hm
execute store result storage createa:konto h int 1 run scoreboard players get @s cs_dh
execute store result storage createa:konto m int 1 run scoreboard players get @s cs_dm
data modify storage createa:konto vz set value "+"
data modify storage createa:konto farbe set value "green"
execute if score @s cs_konto matches ..-1 run data modify storage createa:konto vz set value "−"
execute if score @s cs_konto matches ..-1 run data modify storage createa:konto farbe set value "yellow"
execute if score @s cs_soz_konto matches ..-144000 run data modify storage createa:konto farbe set value "red"
# geleistet
scoreboard players operation @s cs_tmp = @s cs_sozial
scoreboard players operation @s cs_tmp /= #1200 cs_tmp
function createa:sozial/hm
execute store result storage createa:konto gh int 1 run scoreboard players get @s cs_dh
execute store result storage createa:konto gm int 1 run scoreboard players get @s cs_dm
# faellig
scoreboard players operation @s cs_tmp = @s cs_soz_faellig
scoreboard players operation @s cs_tmp /= #1200 cs_tmp
function createa:sozial/hm
execute store result storage createa:konto fh int 1 run scoreboard players get @s cs_dh
execute store result storage createa:konto fm int 1 run scoreboard players get @s cs_dm

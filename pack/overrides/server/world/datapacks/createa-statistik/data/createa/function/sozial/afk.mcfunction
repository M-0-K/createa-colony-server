# Sekunden ohne Umschauen (Blickrichtung unveraendert) zaehlen. Gehen/Schwimmen allein reicht absichtlich nicht,
# sonst zaehlt eine AFK-Wasserstroemung als Arbeit.
execute store result score @s cs_ry run data get entity @s Rotation[0] 10
execute store result score @s cs_rp run data get entity @s Rotation[1] 10
scoreboard players add @s cs_afk 1
execute unless score @s cs_ry = @s cs_ry_alt run scoreboard players set @s cs_afk 0
execute unless score @s cs_rp = @s cs_rp_alt run scoreboard players set @s cs_afk 0
scoreboard players operation @s cs_ry_alt = @s cs_ry
scoreboard players operation @s cs_rp_alt = @s cs_rp

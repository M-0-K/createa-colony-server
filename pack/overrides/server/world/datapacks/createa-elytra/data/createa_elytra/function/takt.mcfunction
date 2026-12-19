# Alle 10 Ticks statt jeden Tick: liegende Items pruefen kostet sonst bei vielen Items Zeit.
schedule function createa_elytra:takt 10t replace
execute as @e[type=item] if items entity @s contents minecraft:elytra at @s run function createa_elytra:elytra

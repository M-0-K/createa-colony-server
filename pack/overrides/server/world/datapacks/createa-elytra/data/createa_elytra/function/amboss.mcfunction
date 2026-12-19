function createa_elytra:brust_suchen
execute unless entity @e[type=item,tag=createa_elytra.brust,distance=..1.2] run return fail

data modify storage createa_elytra:tmp e set from entity @s Item
data modify storage createa_elytra:tmp b set from entity @e[type=item,tag=createa_elytra.brust,distance=..1.2,limit=1] Item
data modify storage createa_elytra:tmp e.components."minecraft:custom_data".createa_elytra.brust set from storage createa_elytra:tmp b
data modify storage createa_elytra:tmp e.components."minecraft:custom_data".createa_elytra.verzauberung set from storage createa_elytra:tmp e.components."minecraft:enchantments"
data modify storage createa_elytra:tmp e.components."minecraft:enchantments".levels merge from storage createa_elytra:tmp b.components."minecraft:enchantments".levels
function createa_elytra:werte
data modify storage createa_elytra:tmp e.components."minecraft:item_name" set value '{"text":"Gepanzerte Elytra"}'

data modify entity @s Item set from storage createa_elytra:tmp e
kill @e[type=item,tag=createa_elytra.brust,distance=..1.2,limit=1]
playsound minecraft:block.anvil.use block @a[distance=..16] ~ ~ ~ 0.8 1.2
particle minecraft:wax_on ~ ~0.3 ~ 0.3 0.2 0.3 0 20
data remove storage createa_elytra:tmp e
data remove storage createa_elytra:tmp b

data modify storage createa_elytra:tmp e set from entity @s Item
execute unless data storage createa_elytra:tmp e.components."minecraft:custom_data".createa_elytra.brust run return fail

summon item ~ ~0.3 ~ {Item:{id:"minecraft:stone",count:1},Tags:["createa_elytra.neu"],PickupDelay:10s}
data modify entity @e[type=item,tag=createa_elytra.neu,distance=..1,limit=1] Item set from storage createa_elytra:tmp e.components."minecraft:custom_data".createa_elytra.brust
tag @e[type=item,tag=createa_elytra.neu] remove createa_elytra.neu

data remove storage createa_elytra:tmp e.components."minecraft:attribute_modifiers"
data remove storage createa_elytra:tmp e.components."minecraft:item_name"
data remove storage createa_elytra:tmp e.components."minecraft:lore"
data remove storage createa_elytra:tmp e.components."minecraft:enchantments"
data modify storage createa_elytra:tmp e.components."minecraft:enchantments" set from storage createa_elytra:tmp e.components."minecraft:custom_data".createa_elytra.verzauberung
data remove storage createa_elytra:tmp e.components."minecraft:custom_data".createa_elytra
execute store result score #rest createa_elytra run data get storage createa_elytra:tmp e.components."minecraft:custom_data"
execute if score #rest createa_elytra matches 0 run data remove storage createa_elytra:tmp e.components."minecraft:custom_data"

data modify entity @s Item set from storage createa_elytra:tmp e
playsound minecraft:block.grindstone.use block @a[distance=..16] ~ ~ ~
data remove storage createa_elytra:tmp e

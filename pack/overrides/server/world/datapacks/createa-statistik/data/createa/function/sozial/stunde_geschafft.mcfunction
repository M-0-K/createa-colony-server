title @s times 10 70 20
title @s subtitle {"text":"Danke für deinen Einsatz im Dorf!","color":"gray"}
title @s title {"text":"Sozialstunde geleistet","color":"gold","bold":true}
playsound minecraft:ui.toast.challenge_complete master @s
tellraw @a ["",{"text":"⭐ ","color":"gold"},{"selector":"@s"},{"text":" hat eine Sozialstunde im Spawn-Dorf geleistet.","color":"gray"}]

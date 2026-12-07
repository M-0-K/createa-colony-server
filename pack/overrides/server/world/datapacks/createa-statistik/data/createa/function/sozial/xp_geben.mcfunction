$xp add @s $(n) levels
playsound minecraft:entity.player.levelup master @s
$tellraw @s ["",{"text":"✦ ","color":"green"},{"text":"$(n) Level","color":"green","bold":true},{"text":" für $(n) × 3 min Sozial-Überstunden. Neues Sozialkonto: ","color":"gray"}]
function createa:sozial/konto_zeile with storage createa:konto

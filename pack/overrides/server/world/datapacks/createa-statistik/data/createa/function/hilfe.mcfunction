# /trigger hilfe: alle Befehle und Tasten auf einen Blick (klickbar)
scoreboard players set @s hilfe 0
scoreboard players enable @s hilfe
tellraw @s ["",{"text":"━━━ Create'a Colony: Hilfe ━━━","color":"gold","bold":true}]
tellraw @s ["",{"text":"Befehle ","color":"yellow","bold":true},{"text":"(anklicken zum Ausführen)","color":"dark_gray","italic":true}]
tellraw @s ["",{"text":" /trigger statistik","color":"aqua","clickEvent":{"action":"run_command","value":"/trigger statistik"}},{"text":"  Spielzeit, Tode, Mobs, km und dein Sozialkonto","color":"gray"}]
tellraw @s ["",{"text":" /trigger dienst","color":"aqua","clickEvent":{"action":"run_command","value":"/trigger dienst"}},{"text":"  Sozialdienst ein- oder ausstempeln (nur im Spawn-Dorf)","color":"gray"}]
tellraw @s ["",{"text":" /trigger xp","color":"aqua","clickEvent":{"action":"suggest_command","value":"/trigger xp set "}},{"text":"  Sozial-Überstunden gegen Level, 3 min = 1 Level (","color":"gray"},{"text":"/trigger xp set 10","color":"aqua"},{"text":" = 10 Level)","color":"gray"}]
tellraw @s ["",{"text":" /trigger hilfe","color":"aqua","clickEvent":{"action":"run_command","value":"/trigger hilfe"}},{"text":"  diese Übersicht","color":"gray"}]
tellraw @s ["",{"text":" /opac","color":"aqua","clickEvent":{"action":"suggest_command","value":"/opac"}},{"text":"  Claims und Partys (auch Menü mit Taste ","color":"gray"},{"text":",","color":"white","bold":true},{"text":")","color":"gray"}]
tellraw @s ["",{"text":"Tasten","color":"yellow","bold":true}]
tellraw @s ["",{"text":" Alt + V","color":"white"},{"text":" Sprachchat-Menü · ","color":"gray"},{"text":"Feststelltaste","color":"white"},{"text":" sprechen · ","color":"gray"},{"text":"Alt + M","color":"white"},{"text":" Mikro stumm · ","color":"gray"},{"text":"Alt + N","color":"white"},{"text":" Sprachchat aus","color":"gray"}]
tellraw @s ["",{"text":" ,","color":"white"},{"text":" Claims (Open Parties and Claims) · ","color":"gray"},{"text":"Shift + Rechtsklick","color":"white"},{"text":" Block/Tier tragen (Carry On)","color":"gray"}]
tellraw @s ["",{"text":"Gut zu wissen","color":"yellow","bold":true}]
tellraw @s ["",{"text":" ☠ Tod: ","color":"gray"},{"text":"Sachen im Grabstein, Totenschein mit Koordinaten. Wer von einem Spieler getötet wird, lässt seinen Kopf fallen.","color":"gray"}]
tellraw @s ["",{"text":" ⏱ Regel 5: ","color":"gray"},{"text":"pro 15 h Spielzeit 1 h Sozialdienst im Spawn-Dorf. ","color":"gray"},{"text":"🏎 Regel 6: ","color":"gray"},{"text":"überfälliges TMM-Issue = Bann, bis es erledigt ist.","color":"gray"}]
tellraw @s ["",{"text":" 📜 Alle Regeln und die Anleitung: ","color":"gray"},{"text":"m-0-k.github.io/createa-colony-server","color":"aqua","underlined":true,"clickEvent":{"action":"open_url","value":"https://m-0-k.github.io/createa-colony-server/"}}]

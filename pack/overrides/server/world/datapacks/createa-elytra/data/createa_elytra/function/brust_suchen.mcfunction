# return run: nur der naechste Brustpanzer bekommt die Markierung.
execute as @e[type=item,distance=..1.2,sort=nearest] if items entity @s contents #createa_elytra:brustpanzer run return run tag @s add createa_elytra.brust

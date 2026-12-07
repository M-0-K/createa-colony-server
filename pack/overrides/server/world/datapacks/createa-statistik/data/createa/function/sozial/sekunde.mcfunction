# jede Sekunde: Sozialdienst der eingestempelten Spieler zaehlen
execute as @a[tag=cs_dienst] run function createa:sozial/dienst_sekunde
schedule function createa:sozial/sekunde 1s replace

# jede Stunde: Spieler im Rueckstand erinnern
execute as @a[team=rueckstand] run function createa:sozial/erinnern
schedule function createa:sozial/erinnerung 3600s replace

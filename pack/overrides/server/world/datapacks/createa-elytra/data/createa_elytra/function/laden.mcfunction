# Gepanzerte Elytra: Elytra und Brustpanzer auf einen Amboss werfen -> eine Elytra mit der Ruestung
# und den Verzauberungen des Panzers. Auf einen Schleifstein werfen -> beides kommt unveraendert zurueck.
# Der Panzer liegt dafuer komplett in custom_data.createa_elytra.brust.
scoreboard objectives add createa_elytra dummy
schedule function createa_elytra:takt 10t replace

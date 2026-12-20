# Recette mobile : les deux premières manches

Ce protocole concerne un **candidat précis**. Noter le commit, le mode
(Studio, émulation Studio ou client Roblox), l’appareil, la résolution,
la langue et la qualité graphique. Le build et les simulations Luau
ne remplacent pas cette recette. Ne pas publier une place de production
pour exécuter ce protocole.

| Parcours | Résultat attendu | Preuve |
|---|---|---|
| Nouveau joueur FR rejoint en cours de manche sur tactile | L’avatar est contrôlable au lobby. Le boost est utilisable et confirmé. Regarder puis Entraînement fonctionne sans prendre la main sur une caméra étrangère. | Temps entre affichage du HUD et premier boost utile, écran enregistré. |
| Retour de la première manche et intermission | Conseil fondé sur la cause réelle si connue. Le vote n’est annoncé que lorsqu’il est possible ; son chrono est celui du serveur. Le second départ réel est distinct du vote et de READY. | Capturer le vote, le résultat et le second départ. |
| Spectateur sur écran court, puis rotation | « Suivant » et « Entraînement » ne se recouvrent pas. Après réapparition, le nouvel avatar peut récupérer la caméra ; l’ancien ne la reprend pas. Avec mouvements réduits, la barre de vie change sans animation. | Mesurer les deux cibles tactiles et capturer les deux orientations. |
| Double Chaos : onde de choc + impact local | Une seule consigne d’action ; si l’onde de choc passe devant, pas de chevrons d’esquive contradictoires. Le monde garde les marqueurs d’impact. | Vidéo qui montre la transition avant/après l’impact. |
| Storm Harbor : marcher hors de la bande, puis se placer sur un palier | La bande reste visible ; l’ordre personnel s’efface dès que le personnage est hors du volume réel. | Capturer la bordure, la sortie et un palier. |
| Élimination pendant une alerte | La consigne et les chevrons personnels disparaissent. Pas de nouvelle vérification personnelle tant qu’on reste spectateur. | Capture et, si possible, tranche de profilage client. |

Rejouer au moins une fois en EN. Avant publication, tester aussi les
arènes Classic, Towers, Crossroads et Orbital, plus une visite dans
laquelle aucune catastrophe ne déclenche la consigne urgente. Sur vrai
Android, noter les images longues et la fluidité sur deux manches
complètes en Low. Ne pas déduire un gain de FPS du passage en CI.

Le compte rendu doit nommer tout scénario non exécuté. Si la scène est
ouverte sous Studio sans publication, les résultats CPU/GPU, la
réplication réelle et certains assets peuvent différer du jeu public.

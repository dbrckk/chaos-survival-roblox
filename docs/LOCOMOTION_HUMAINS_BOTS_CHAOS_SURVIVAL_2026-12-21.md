# Chaos Survival · Foulées, transitions et réceptions

## Défauts constatés dans la source

- La foulée des joueurs avait une seconde sinusoïde locale, indépendante
  des clips Roblox. Elle ajoutait un balancement aux bras, hanches et
  racine même quand le pas du clip allait dans l’autre sens.
- La réception utilisait une oscillation amortie qui pouvait produire un
  second tassement. Les décalages de racine R6 étaient appliqués dans
  les axes du joint (qui peut être tourné), pas dans les axes du corps.
- Un bot pouvait repasser instantanément à la marche/course à la vitesse
  demandée par sa commande après une réception, même contre un obstacle.
  Un seuil unique et des événements Running répétés pouvaient aussi
  alterner ou relancer des clips alors que sa vitesse variait à peine.

## Nouveau comportement

- Les clips Roblox restent seuls responsables de la cadence des pieds
  et des bras. La couche locale ne garde que l’inertie, la direction
  réellement suivie, le freinage, l’anticipation du saut et la réception.
- Réception : flexion jusqu’à 75 ms, détente jusqu’à 210 ms, léger
  contrepoids jusqu’à 360 ms, sans second tassement. La vitesse verticale
  doit avoir été échantillonnée pendant une vraie descente récente.
  La dérive avant impact biaise légèrement les genoux R15 déjà présents.
  R6 conserve ses cinq articulations avec l’enfoncement sur l’axe
  vertical du corps. Sortir du cycle (nage, escalade, chute du rig, mort)
  rend immédiatement aux clips natifs la pose complète.
- Bots : cycle et vitesse commandés par le déplacement observé, pas
  l’intention. La course entre à 13,2 studs/s, reste active jusqu’à 11,6,
  et un basculement marche/course conserve la position relative du cycle
  quand les deux clips sont disponibles. La réception et la course
  consécutives ne redémarrent pas le même clip si celui-ci joue déjà.
- Les scuffs de bots n’interprètent plus un premier contact au sol, une
  reprise après veille ou une vitesse déjà acquise comme un nouveau
  départ/freinage. Qualité mobile réévaluée avant chaque rendu.
- Aucun changement des contrôles, colliders, trajectoires, navigation
  IA ou paramètres de course. Aucun nouveau remplacement de clip,
  asset, RemoteEvent ou boucle d’animation.

## Vérification

Assemblage Rojo et compilation des sources Luau. Simulation :
721 orientations de racine sur l’axe de compression ; 45 551 valeurs
de l’enveloppe de réception, de l’impact à la pose neutre ;
36 séquences d’événements des bots (marche/course, phase conservée,
saut, chute, réception à vitesse nulle ou élevée, événements doublés,
escalade, mort, clip manquant). Tests avec pistes et horloges simulées,
pas d’affirmation de rendu ou de FPS sur Roblox.

Pour le jalon : comparer R6/R15 et trois bots dans Roblox Studio,
arrêts près d’un rebord, petit et grand saut, course au seuil, fusion
basse gravité / vitesse et danse Showtime. En mouvements réduits,
la correction doit rester légère sans modifier la caméra ni les clips.

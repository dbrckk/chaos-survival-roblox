# Chaos Survival · Finition des paliers et contact d’atterrissage

## Ce qui était visible dans le code

Les effets au sol lisaient le matériau du collider, souvent métallique
sous un revêtement en céramique ou en béton. La première marque
naissait à +0,085 stud, sous le dessus du panneau visuel (+0,105), et le
rayon de contact partait 1,5 stud au-dessus de l’avatar. Un effet pouvait
donc être mangé par le revêtement ou partir sur un autre étage.

## Finition sans nouvelles pièces permanentes

- Crossroads : béton natif pour les paliers, joints de coffrage non
  directionnels et petite plaque de service. L’ossature et le grand sol
  industriel gardent leur acier. Les panneaux en béton échappent au
  remplacement automatique par un matériau PBR métallique. Le mesh
  d’appui approuvé peut reprendre la finition du panneau.
- Classic : gravure de calibration en L plutôt qu’un trait concurrent des
  vraies flèches. Orbital : deux joints décalés et pastille céramique
  plate, sans bille pouvant évoquer un bonus. Harbor : raccord de bois
  dans les planches. Tower Run conserve le berceau sous son appui.
- Mêmes emplacements de pièces, niveaux de détail et propriétaires de
  transformation. Le collider, la marge du panneau, la navigation,
  les fixations, la physique et les marqueurs de danger restent intacts.

## Un seul contact physique, un effet adapté

- Le rayon existant ne lit que les volumes solides réels de l’arène,
  depuis l’avatar et à la portée des pieds. Pas de deuxième rayon.
- Le contact résout par nom le panneau visuel de ce support. Pour la
  grande base, un calcul direct retrouve le module de sol (grille 6×6)
  même quand l’arène a rétréci ; les joints et les modules non chargés
  gardent leur repli au sol. Le panneau natif reste la référence si le
  mesh approuvé le recouvre. Les paliers en alerte ou absents ne
  produisent pas de faux retour de réception.
- Barres acier, éclats minéraux, fragments céramique, échardes suivant
  le fil du bois. L’effet se contracte près du rebord et disparaît si
  l’espace restant est trop petit. En mouvements réduits la marque
  s’estompe sur place. Même budget de pièces temporaires par appareil,
  mêmes temporisations de jeu et même audio.

## Vérification

Assemblage Rojo et compilation Luau de la source. Vérification
fonctionnelle par simulation : 32 256 recherches d’indices de dalle
avec contraction, 5 292 configurations de géométrie d’impact et durée de
vie, 1 043 placements de marques à l’intérieur des paliers, plus les
cas explicites béton/bois, bord, dessous, dalle absente et volet fermé.
Le schéma de livraison est extrait de la géométrie exécutée, pas de Roblox.

À valider dans Studio avant publication : premières réceptions en Low
et High, lecteur humain et bot, sur béton Crossroads, céramique Orbital
et bois Harbor ; près d’un rebord, sous un autre étage et pendant le
rétrécissement. Comparer les panneaux natifs et les meshes approuvés,
puis vérifier la lisibilité en mouvements réduits. Pas de publication
ou mesure FPS dans ce lot.

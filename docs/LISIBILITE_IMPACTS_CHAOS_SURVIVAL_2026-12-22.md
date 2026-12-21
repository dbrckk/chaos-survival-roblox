# Alertes en pleine action

Sous Double Chaos, une étiquette pouvait prendre une place à l'écran
alors que son repère était hors champ, coupé ou masqué par une autre
étiquette. Le nombre maximal n'empêchait pas les chevauchements.

Les étiquettes ne réservent désormais que les rectangles lisibles dans
la caméra. Lors d'impacts superposés, une bombe ou un météore qui couvre
réellement le joueur est prioritaire sur les impacts à côté, puis la
sélection trie par imminence. En mode spectateur, la distance est prise
depuis la caméra et aucun risque personnel n'est supposé. Quand le
bandeau personnel mobile parle déjà, les doublons globaux ne prennent
plus les places réservées aux étiquettes du terrain.

Les étiquettes « Bombe » et « Météore » montrent le temps restant avant
leur propre impact, d'après le marqueur serveur. Elles ne sautillent plus.
Les lignes du sol, les itinéraires d'esquive, les sons et les dégâts sont
inchangés. Aucun panneau supplémentaire ni nouvelle boucle : la
projection s'effectue à la sélection déjà limitée à environ 5,6 Hz,
ou lorsque la liste des dangers, la qualité ou la caméra change.

## À confirmer dans Roblox Studio

- Deux impacts presque au même endroit : un seul panneau à cet endroit,
  les deux périmètres restant visibles.
- Tourner la caméra près du sol et depuis une passerelle : pas de panneau
  hors cadre qui prenne la place d'un danger à l'écran.
- Observer les marqueurs sur téléphone simulé, en français et en anglais,
  avec mouvement réduit, avec bandeau personnel et en mode spectateur.
- Rejoindre une manche en cours : le compteur indique le temps restant
  réel et disparaît à l'impact, sans recommencer lors du changement de caméra.

Le build et les simulations ne constituent pas une mesure de GPU ni une
validation visuelle sur le Redmi.

# Cartes : sauts plus lisibles et replis en cas d’effondrement

## Ce qui change

- **Tower Run :** agrandir de 9 à 10 studs les quatre paliers intermédiaires
  dans les deux axes. Le transfert diagonal vers les tours passe de
  3,54 à 2,83 studs entre les coins des surfaces, sans baisser la tour
  ni déplacer les ponts. L’entrée garde un vrai espace à franchir,
  même au rétrécissement maximal.
- **Crossroads :** agrandir de 10 à 11 studs les quatre paliers terminaux.
  L’écart du dernier saut passe de 3 à 2,5 studs. Le dénivelé reste
  de 4 studs : l’arrivée est plus tolérante sans supprimer le saut.
- **Toutes les arènes :** si la plateforme sous le joueur va céder,
  continuer d’abord vers une vraie arrivée disponible. À défaut,
  indiquer le palier précédent de la même route balisée ou la
  passerelle en sens inverse, à condition de vérifier la trajectoire.
  Un pont rompu, une réception sous la lave, une bombe ou un obstacle
  priment sur ce repère. Sans issue vérifiée, ne rien indiquer.

Le repli s’applique aux itinéraires d’extérieur balisés et aux grands axes
en hauteur, dont la traversée de Harbor. Ce n’est ni une modification de
la gravité, ni un bonus de saut, ni une nouvelle source d’XP. La vérification
dégage au plus quatre trajectoires par recherche d’urgence et réutilise
le repère existant. Les positions et les identifiants des plateformes
et les points d’apparition ne changent pas.

## Vérification

Sur les définitions de cartes réellement utilisées, exécution locale Luau
avec géométrie Roblox simulée : huit réceptions agrandies, 112 mesures
d’écarts à quatre échelles d’arène, 444 cas de sélection/désactivation
du repli. La compilation et le build Rojo passent. Les sauts d’un joueur
réel, les collisions moteur et le ressenti tactile restent à vérifier
dans Roblox, en particulier le repli pendant un effondrement sous menace.

# Cartes : repères et surfaces des cinq arènes

Ce lot améliore les éléments qu’un joueur voit juste avant de sauter, sans
changer où il peut marcher ou quelles routes les catastrophes condamnent.

- **Toutes les arènes :** les chevrons aux départs et sur les promenades
  utilisent deux bras qui convergent dans la direction annoncée. Au départ,
  le sens suit l’orientation prévue pour chaque arène, sans déplacement
  du point d’apparition. Ce sont des repères fixes, pas des garanties de
  sécurité ; les avertissements dynamiques continuent de primer.
- **Classic et Tower Run :** les chevrons d’approche sont plus larges et
  réservés aux vrais premiers accès. Les paliers sont déclinés en alliage
  bleuté et acier froid respectivement.
- **Crossroads :** les quatre voies s’arrêtent avant le carrefour, sans
  superposition des grandes plaques. Les marques de retour suivent les
  axes. Les paliers sont gris-violet et le cœur reste non lumineux.
- **Orbital :** la rosace est désormais un disque de sol, et non un
  cylindre étroit dont le grand axe vertical traversait les avatars.
  Les huit rayons laissent un interstice autour du disque. Les premiers
  paliers tirent vers la céramique claire, sans nouvelle lumière.
- **Storm Harbor :** les huit bandes de quai deviennent des bandes en
  métal antidérapant et ne se recouvrent plus. Les paliers des jetées
  prennent un ton de bois salé, tandis que les passerelles ont une
  tonalité acier. L’insert détaillé approuvé reprend la même teinte que
  son repli natif, au lieu de changer de couleur au chargement du mesh.

La catastrophe **Arène rétrécissante** déplace et redimensionne désormais
le cœur de Crossroads, le disque et les rayons d’Orbital, les bandes de
Harbor et les plaques de maintenance avec leur vrai sol. Le disque
conserve son épaisseur verticale. La fin de l’effet rétablit leurs
dimensions et positions initiales via le registre existant.

## Vérification et limites

- Assemblage Rojo et compilation Luau réussis.
- Géométrie du code exécutée dans Luau avec des primitives Roblox simulées :
  98 pièces de sol avec inventaires et collisions inchangés, 392
  placements lors du rétrécissement, 40 paires de départ sur des points
  de vérification, 20 paires sur les itinéraires et 65 profils de plateformes.
  Ces contrôles ne prouvent ni le rendu dans Roblox, ni les performances
  mobiles.
- Aucun asset à importer, ajout de pièce, source lumineuse ou boucle.
  Les colliders, les surfaces physiques, le réseau et les règles de
  danger ne changent pas.
- À vérifier en jeu en qualité basse sur les cinq arènes : contraste
  pied/caméra derrière l’avatar, transitions de niveau de détail à
  Harbor, visibilité du disque d’Orbital pendant un rétrécissement.

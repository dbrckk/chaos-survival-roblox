# Assets visibles dès la première manche : Storm Harbor et Orbital

Le plan graphique fixe d’abord la silhouette des grues et du réacteur.
Le rendu ne doit pas dépendre de l’arrivée d’un maillage optionnel : les
versions natives sont les premiers modèles visibles, et ceux auxquels le
jeu peut revenir en qualité Low ou sous pression graphique.

## Storm Harbor : quatre vraies silhouettes de grues

- Les jambes penchées forment un cadre trapézoïdal en acier patiné. Les
  contrepoids ont des joues biseautées ; la cabine a un vitrage incliné
  et le rail présente deux lisses métalliques au lieu de traits lumineux.
- Le mécanisme rejoint le point haut du câble. La cabine, la vitre et le
  carter partagent le même mouvement ; la longueur du rail couvre le
  déplacement maximum. Les conteneurs ont des nervures frontales plus
  lisibles et les joues des tambours gardent un métal brun-gris.
- Les quatre modèles restent au même endroit et au même nombre de
  pièces. Les versions détaillées déjà approuvées peuvent toujours les
  remplacer, avec les mêmes points d’ancrage, la même animation et le
  même repli quand elles ne sont pas chargées.

## Orbital : confinement en céramique, pas un globe posé sur un poteau

- Le petit réacteur visible depuis la route ouest a maintenant une
  embase cylindrique raccourcie et quatre mâchoires de céramique en Low
  (six en Medium/High). Le noyau est suspendu dans leur vide central.
  Les mâchoires remplacent des bras rectangulaires et restent animées
  par le contrôleur existant en qualité supérieure.
- Le grand anneau nord garde exactement ses seize points de montage.
  Quatre segments clairs marquent ses quadrants, deux jambes obliques
  portent la masse, et un collier rond en céramique remplace la barre
  centrale. Le torus détaillé approuvé conserve son emplacement ; le
  collier reste présent autour du noyau.
- Le nombre de pièces est identique à l’ancien modèle, dans les trois
  qualités. Rien n’est collidable, aucune lumière ou texture nouvelle
  ne se charge, aucun upload ni achat d’asset.

## Vérification

1. Contrôler la silhouette depuis les premiers sauts avec les maillages
   prêts, puis en repli natif sans maillage. Sur Harbor, suivre un
   déplacement complet du chariot et la montée du câble ; sur Orbital,
   comparer les ouvertures de l’anneau en écran portrait.
2. En simulation de construction, comparer les nombres de pièces, les
   mêmes positions des capteurs Harbor et seize ancrages d’Orbital.
   Vérifier les quatre modèles de grue et les budgets 7/9/9 du petit
   réacteur Low/Medium/High. Tous les remplacements sont cosmétiques.
3. Les vérifications existantes de chargement, de contraction et de
   repli local passent en audit du code. Un aperçu géométrique Blender
   est utile pour la silhouette ; seule une capture en Studio permet
   d’évaluer le rendu Roblox, et seul Android physique établit les FPS.

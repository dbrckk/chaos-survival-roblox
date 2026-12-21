# Chaos Survival : distinguer bombes et météores

**Avant l’impact.** Les deux menaces conservent une vraie zone ronde :
le trait extérieur marque le diamètre final envoyé par le serveur,
au lieu de grossir devant le joueur. Les météores ont quatre losanges en
diagonale ; les bombes, quatre barres sur les axes. Les symboles occupent
des places différentes même si les deux impacts ont le même centre.
Ils restent visibles en qualité basse et en mouvements réduits. Le
remplissage est plus léger lorsque le contour est visible ; sans ce
contour (distance ou chargement), le marqueur conserve sa lisibilité
historique.

**À l’impact.** Le météore laisse des éclats graphiques courts et radiaux ;
la bombe garde une onde basse dont les segments suivent le périmètre.
Même nombre de pièces par qualité et mêmes restrictions de proximité et
de mouvement. La couleur confirme le type ; elle n’est plus le seul indice.
Le poids des effets riches (fumée, lumière, débris) ne change pas.

**Vérification.** Compilation Luau et assemblage Rojo. Les recettes ont
passé 1 080 combinaisons de contour et 216 sections d’onde simulées :
diamètre final conservé, positions des symboles séparées, repli distant,
règles d’accessibilité et géométrie radiale/tangentielle. Le schéma livré
trace ces valeurs ; ce n’est pas une capture de Roblox. L’observation
native, notamment une Fusion Chaos vue depuis le sol en qualité basse,
reste à faire. Aucun changement de dégâts, collisions, délai ou
publication de la version publique.

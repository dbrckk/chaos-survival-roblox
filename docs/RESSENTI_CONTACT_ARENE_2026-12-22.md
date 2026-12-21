# Ressenti d'atterrissage : contact avec l'arène

Le même échantillon de vitesse verticale du joueur alimente le choc de caméra
existant et le rendu du contact. Le point d'impact est cherché sur un sol
collidable de l'arène, pas à une hauteur fixe sous l'avatar. Métal, béton,
céramique et bois conservent leurs silhouettes et couleurs propres. Une chute
dure élargit la première marque et soulève les éclats déjà prévus : aucun
émetteur de poussière générique ne suit le personnage après l'impact.

**Budgets.** Aucun RemoteEvent, aucune nouvelle boucle de rendu. Limites
inchangées : 1/4/6 pièces locales et 6/18/30 pièces simultanées pour les
niveaux Low/Medium/High. Les autres avatars ne peuvent pas prendre la
place réservée à l'effet du joueur. Mouvement réduit : une seule marque
qui s'efface sans déplacement. Les sons, sauts et collisions ne changent pas.

**Vérifications en Studio encore à faire :**
1. Faire un saut normal puis tomber du deuxième palier sur du béton
   (Crossroads), du bois (Storm Harbor) et de la céramique (Orbital).
   Comparer le geste de caméra et le contact au sol, sans poussière suspendue.
2. En faible gravité, comparer un saut flottant et une chute depuis un vrai
   dénivelé. La durée seule ne doit pas produire un choc dur.
3. Atterrir sur l'angle d'une rampe, à côté d'une dalle qui cède, puis
   immédiatement avant une élimination ou un changement de manche.
   Vérifier qu'aucune marque n'est peinte dans le vide ou rejouée au lobby.
4. Répéter avec un avatar R6 puis R15, tous les niveaux de qualité, le mouvement
   réduit et plusieurs avatars qui atterrissent en même temps.
5. Contrôler que le signal d'impact de l'arène reste lisible par-dessus
   l'effet d'atterrissage.

Ce changement n'est ni une mesure de FPS sur téléphone, ni une publication.

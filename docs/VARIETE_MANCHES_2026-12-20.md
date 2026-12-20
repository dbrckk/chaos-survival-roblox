# Chaos Survival : des manches plus variées et des objectifs honnêtes

Candidat après la v125 publique. Le cœur du jeu reste le même : survivre
ensemble ou seul avec les bots, sans achat nécessaire. Les dangers, dégâts,
temps de réaction, places de serveur (8) et montants de récompense existants
ne sont pas modifiés.

## Ce qui change en partie

1. **Vote.** Trois dangers de familles différentes si le catalogue disponible
   le permet : esquive, terrain, contrôle du mouvement ou visibilité. Les
   anciens dangers principaux restent exclus selon la règle existante ;
   l'ordre des cartes est mélangé et les votes humains décident toujours.
2. **Fusion Chaos.** La compatibilité et le rejet des paires récentes gardent
   la priorité. Dans trois tirages sur quatre en moyenne, priorité au
   partenaire absent de la dernière manche, puis à un rythme différent.
   Le quart restant garde toutes les paires fraîches compatibles en jeu.
   Une manche annulée pendant READY ne modifie aucun historique.
3. **Défis.** La rotation standard ne saute plus un défi car une manche
   « Points hauts » s'intercale. Les trois manches guidées restent centrées
   sur la survie. « Esquive de justesse » n'apparaît qu'avec les météores,
   les bombes ou l'onde de choc ; « Chasse aux éclats » est écarté si la lave
   rend le sol impraticable. Le HUD et le résultat utilisent la même cible.
4. **Éclats.** Pas de double apparition sur le même support. Un repère de sol
   ne suffit pas : le vrai sol doit encore le soutenir. L'éclat disparaît
   si l'appui cède ou si la lave l'atteint. Aucun nouvel éclat sous quatre
   secondes et aucun nouveau coffre portuaire sous quatorze secondes.
   Une collecte ne donne toujours qu'une seule récompense, et aucun nouveau
   maillage ni lumière n'est ajouté.
5. **Boucliers.** Les deux générateurs conservent désormais chacun leur
   identifiant côté serveur. Avant le correctif, le deuxième déclenchement
   pouvait échouer au moment de nommer le corridor, avant que la protection
   commune soit créée. Avec lave et explosions, les générateurs au sol donnent une
   consigne de montée et se désactivent deux studs avant que la surface de
   lave n'atteigne le sol. Les liens, les réservations IA et l'activation
   suivent l'état réellement jouable ; les anciens timers ne réactivent
   pas le texte de recharge. Les boucliers réduisent les dégâts d'explosion,
   pas ceux de la lave.

## Recette de validation

- Vérifier les trois cartes et le gagnant d'un vrai vote, seul puis à deux.
  Refaire avec une égalité et sans vote humain. Quitter en READY et vérifier
  que la manche annulée ne compte ni pour l'arène ni pour la fusion.
- Avec des profils ayant joué au moins trois manches, observer deux
  cycles d'objectifs. Essayer une manche de lave, une onde de choc,
  une arène stable et un Double Chaos. Rejoindre ensuite avec un profil
  neuf ; comparer la consigne de survie et le résultat.
- Sur Storm Harbor, laisser un éclat actif et vérifier qu'il n'occupe
  le même point qu'aucun autre. Activer deux boucliers pendant une fusion
  lave + météores ou bombes. Le lien doit disparaître avant la submersion ;
  ni prompt ni bot ne doit alors inviter à rester en bas.
- Tester le retrait d'un support et les secondes finales ; vérifier qu'un
  éclat retiré ne paie rien et qu'une collecte normale ne paie qu'une fois.
- Feu vert public uniquement après les vérifications exactes du candidat
  et publication autorisée. Un build Rojo ou une simulation Luau ne
  remplacent ni un vrai serveur Roblox ni un Android physique.

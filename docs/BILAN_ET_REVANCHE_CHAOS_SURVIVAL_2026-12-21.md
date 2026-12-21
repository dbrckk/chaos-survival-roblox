# Bilan d’élimination et revanche

## Un résultat fiable dès le premier affichage

Le temps du joueur éliminé s’arrête à son élimination, pas quand les bots terminent la manche. Le survivant voit la durée totale. Sans mesure fiable, aucun « 0 s » n’est inventé. Un résultat de spectateur n’affiche ni temps personnel ni défaite.

Le même reçu personnel, identifié par manche, alimente le mode spectateur, la carte de résultat et le panneau du lobby. Une confirmation tardive met à jour la carte sans rejouer son entrée. Une erreur de récompense ne retire pas le temps ni le conseil, et ne déclenche aucun nouveau paiement.

## Attribuer une cause sans inventer

- Bombes et météores : le bilan retient le coup létal, pas un dégât mineur antérieur. Si le dommage prévu est bloqué, l’attribution est annulée.
- Tornade et onde de choc : une impulsion récente peut expliquer une chute si le même avatar n’a pas repris appui entre-temps. La présence d’une catastrophe dans le vote ne suffit pas.
- Si l’avatar est passé sous l’arène sans preuve plus précise, la carte dit « Tombé de l’arène ». Le conseil s’adapte à la géométrie des cinq cartes (ex. un palier à la fois à Tower Run).
- Si la cause reste inconnue, le conseil est général. En Double Chaos, le pictogramme de la cause avérée passe devant l’autre danger.

Sur mobile, un conseil de défaite obtient deux lignes et le vrai temps de survie passe devant les détails décoratifs. Les récompenses restent dans leur propre ligne ; le délai de retour et les obstacles restent inchangés.

Recette : compilation Luau, build Rojo et scénarios fonctionnels en simulation de contacts, morts, résultats et reçus tardifs. Vérification du rendu dans Roblox encore à faire ; pas de publication dans ce lot.

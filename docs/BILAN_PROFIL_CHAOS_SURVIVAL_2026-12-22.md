# Bilan d'une manche et rangs d'arène

Le serveur distingue trois cas : profil disponible pendant le règlement,
profil déjà en lecture seule au début, ou perte du profil en cours de
traitement. Le deuxième cas affiche **Entraînement** : aucune pièce, XP,
quête ou maîtrise n'est attribuée par le règlement de fin de manche. Le
troisième ne prétend pas que rien n'a été appliqué : le jeu affiche
**Gains non vérifiés** sans relancer le paiement.

La victoire ou la défaite, le temps, les défis réellement réussis et les
exploits de la manche ne dépendent pas de la sauvegarde. Sans profil
modifiable, le bilan n'invente ni rang, ni pièce, ni XP. Ces changements
ne modifient pas les montants normaux ou le fonctionnement de DataStore.

Un passage de rang d'arène est déterminé par les points réels avant et
après le règlement (ex. 8 → 9 : argent). La ligne de surbrillance du
bilan peut l'afficher ; le rappel du lobby peut l'afficher après une
victoire, sans supprimer le vote. Le conseil de survie reste prioritaire
après un KO. Ce retour visuel ne promet pas qu'une sauvegarde distante
s'est déjà terminée.

## Vérification en Studio à effectuer

- Profil modifiable : passer un seuil, puis refaire une manche sans
  franchir le seuil suivant. Le même rang ne doit pas être annoncé deux fois.
- Profil en lecture seule : comparer le solde avant/après, réussir un défi,
  puis vérifier le bilan de victoire et le conseil après une élimination.
- Perdre l'accès au profil entre deux opérations : aucune tentative de
  second paiement ; garder l'issue de la manche et afficher « gains non vérifiés ».
- Comparer les cartes FR/EN sur mobile simulé. Les écrans spectateur ou
  en attente d'un reçu ne doivent jamais attribuer un rang.

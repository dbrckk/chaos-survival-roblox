# Première manche mobile : garder le contrôle dès l’arrivée

## Changement

Si un nouveau joueur **sur appareil tactile sans clavier** arrive pendant
une manche, le panneau spectateur ouvre une seule fois la vue de son avatar
du lobby. La consigne lui indique un geste utilisable sans attendre :
marcher sur un pad de boost. Le bouton **Regarder** reste disponible et
centre son unique cible tactile de 44 pixels. Après un premier pad réel,
le panneau confirme que la prochaine manche arrive, en gardant le compteur
existant.

Le joueur peut alterner **Regarder / Entraînement**, mais le défaut ne
revient pas après une décision manuelle. Profil temporaire, joueur connu,
PC, avatar pas encore prêt, concurrent actif et joueur éliminé ne prennent
pas le nouveau raccourci. Le chemin spectateur existant prévaut et une caméra
cinématique appartenant à un autre script n’est pas reprise. Ce changement
ne téléporte personne et ne change ni les participants, ni la difficulté,
ni les achats, ni les sauvegardes. Le vote et le passage en manche gardent
leurs commandes.

## Mesurer sans deviner le comportement

- `TimeToFirstUsefulActionSeconds` : premier des deux faits serveur, un pad
  d’entraînement réellement activé ou un vote accepté. Dimensions :
  action, type d’appareil et phase d’arrivée. Une participation sans vote ni
  pad ne déclenche pas ce compteur ; elle est mesurée par le premier départ.
- `TimeToSecondRoundSeconds` : deuxième départ serveur de cette visite, après
  un premier résultat. Ni un clic ni un écran READY ne comptent. Ce n’est
  ni une mesure de rétention D1 ni un revenu.

## Réception en jeu

Sur un profil neuf tactile FR puis EN, rejoindre pendant une manche :
avatar contrôlable, action visible, toucher un pad, basculer deux fois
entre caméra locale et spectateur, puis rester jusqu’au résultat de sa
première participation et à la manche suivante. Répéter avec un profil
existant, un clavier, un respawn, un profil temporaire et un joueur éliminé.
Vérifier le compteur et la caméra sur un vrai client Roblox avant publication ;
un package Rojo et une simulation de signaux locaux ne testent ni la
réplication réelle ni le rendu Android.

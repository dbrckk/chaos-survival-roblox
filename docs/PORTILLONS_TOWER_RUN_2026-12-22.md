# Portillons de Tower Run : mieux choisir quand traverser

- Sur le pont réel ou sa courte approche, un panneau fixe donne le
  temps avant la montée du portillon. Pendant le mouvement, il demande
  d'attendre et n'annonce pas un obstacle déjà solide.
- Une fois le portillon relevé et collidable, il indique le temps
  restant pour attendre, avec le saut comme alternative. Si le temps
  affichable expire avant la réception de l'état suivant, le panneau
  n'indique jamais « ouvert » sur la seule foi du compteur.
- Le serveur envoie ensemble le nom de la phase et ses deux horodatages.
  Un paquet retardé ou un portillon d'une ancienne manche ne peut pas
  reprendre un décompte sur un autre pont. Le sol, la hauteur, le délai
  et l'annulation d'une fermeture occupée restent inchangés.
- Les autres ponts, le sol en dessous, les spectateurs et les joueurs
  éliminés n'affichent pas ce panneau. Un danger personnel garde le
  premier plan sur téléphone. Mouvement réduit : seulement les chiffres,
  sans barre animée. Une vérification toutes les 0,20 s ne tourne que
  pendant une phase active ; aucune boucle de rendu ni nouvelle pièce 3D.

**À valider dans Studio :** approcher les quatre ponts depuis les deux
sens, sauter en phase relevée, attendre la réouverture et faire annuler
une fermeture avec un bot sous le portillon. Observer au même moment
depuis le sol, une passerelle parallèle, un autre étage et la caméra
spectateur. Tester en français, en anglais et avec mouvement réduit.

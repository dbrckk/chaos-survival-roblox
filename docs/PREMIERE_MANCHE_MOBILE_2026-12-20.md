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

## Sortie de manche et preuve du délai

Le récapitulatif du lobby dit désormais **« Vote pour un danger »** seulement
quand le serveur propose de vraies options et que le profil est disponible.
Il ne promet plus un choix d’arène, ni un vote pendant le début du compte à
rebours. Quand le vote n’est pas encore ouvert, il annonce simplement la
prochaine manche. Le conseil de revanche lié à la cause réelle est inchangé.

`TimeFromHUDToUsefulActionSeconds` utilise dans la même visite les deux
horodatages serveur : réception du signal du HUD, puis premier vote accepté
ou boost activé. Si le boost a eu lieu avant le signal du HUD, l’événement
d’arrivée reste présent mais la mesure depuis le HUD est absente, pas zéro.
Ne pas soustraire les moyennes du tableau de bord. Le seuil de dix secondes
est un objectif de test, pas un résultat observé.

Pour une comparaison exploitable, noter la version chargée et FR/EN,
utiliser un profil neuf lors d’une arrivée en manche et en intermission, et
observer le compteur avant et après l’ouverture du vote. Au premier
résultat, vérifier que le panneau affiche la cause réelle quand elle est
connue, puis atteindre le véritable départ suivant. Ne pas compter READY,
un vote ou un clic comme deuxième manche. Vérifier également l’accès aux
commandes après une élimination, le retour après un changement de serveur,
et l’absence de perte de progression. Toute mesure mobile réelle reste
séparée du build et des simulations locales.

## Apprendre de l’élimination sans attendre la fin

Si le serveur dispose d’une cause pour le joueur éliminé, la carte
spectateur réutilise la consigne de revanche (par exemple « Monte plus
haut » pour la lave). Elle conserve le compte à rebours et le nom de la
personne observée ; le total des survivants reste dans le HUD principal.
Il n’y a ni pop-up, ni pause ni seconde tentative dans la même manche.

La cause et le numéro de manche sont répliqués ensemble. Une cause qui
arrive après l’état « éliminé » rafraîchit le texte sans changer la cible de
la caméra ; une ancienne cause, une cause inconnue ou une arrivée en
spectateur ne reçoit pas de conseil spécifique. Le récap de fin reste
inchangé. Vérifier sur le candidat la lave, un danger non identifié, le
passage à la manche suivante et un joueur qui arrive tard et n’a pas perdu.

## Premier palier : contrôler l’accès physique sans surcharger le mobile

Au sol, Classic Grid, Tower Run et Crossroads pouvaient choisir le palier
de départ en fonction de sa hauteur, de sa distance et des dangers actifs,
sans vérifier le passage physique depuis les pieds du joueur. Le guide
utilise désormais le contrôle d’espace déjà employé à Storm Harbor :
approche au sol, point d’envol et trajectoire jusqu’au bord du palier.

On écarte d’abord les paliers sous alerte, puis on vérifie au plus quatre
approches par rafraîchissement, de la plus proche à la plus éloignée. Si
elles sont toutes bloquées, le repère facultatif s’efface ; l’avertissement
de catastrophe reste prioritaire. Sous lave, le rayon de recherche existant
et l’exclusion des paliers submergés sont conservés. Le texte de départ
désigne le « Premier palier ». Les rampes d’Orbital et la logique de
sélection de Storm Harbor ne changent pas. Le mécanisme ne déplace pas
l’avatar et ne modifie ni collision ni seuil de saut.

## Le danger réel passe avant l’intro sur petit écran

Sur tactile, une alerte locale reprend le canal partagé même si le bandeau
d’introduction est déjà visible. Elle annule l’intro facultative sans la
rejouer à la fin de l’alerte. Si le danger a déjà commencé, l’intro ne
s’ouvre pas. Le nom de la catastrophe et le compteur restent disponibles
dans le HUD principal. PC, commandes, détection et dégâts sont inchangés.

Sur un écran très étroit ou très bas, le texte du bandeau garde uniquement
l’action courte (« Esquive », « Écarte-toi », « Bouge ! »). Le pictogramme
et le repère au sol gardent l’identité du danger ; les invites qui
dépendent d’un compte à rebours, notamment l’onde de choc, le conservent.
Vérifier sur le candidat l’arrivée d’une alerte pendant l’intro et la
libération du canal après l’impact, en FR/EN et en mouvements réduits.

## Relais coopératifs : distinguer recharge et réserve

L’invite native du relais indique « Activer la recharge » et garde la
commande Roblox de maintien sur tactile, clavier et manette. En FR, le
panneau en arène distingue « Disponible », « Relais utilisé » et
« Allié aidé », y compris quand une console apparaît après l’arrivée du
joueur. Les clients EN gardent le libellé anglais. Un allié qui donne une
charge de réserve affiche « Allié : dash bonus +1 » plutôt que de prétendre
que le dash a été rechargé. La recharge immédiate garde son message.
Aucun nouveau bandeau, sondage de l’arène ou changement d’équilibrage.

À vérifier sur Roblox : s’approcher d’un relais FR et EN, maintenir la
commande native, quitter puis retrouver sa zone et comparer le texte au
résultat réel avec un dash en récupération et un dash déjà prêt. Vérifier
aussi qu’une alerte urgente garde la priorité sur la notification du relais.

## Chargement tactile : ne pas démarrer le guide de boost PC

Le repère facultatif du pad de boost du compte à rebours est réservé aux
clients sans commandes tactiles. Avant, son script parcourait quand même
tous les objets de la carte au chargement ou au changement d’arène et
écoutait les ajouts, les retraits et les changements de manche, même sur
tactile. Il s’arrête maintenant avant la création du dossier local et
avant toute connexion ou lecture de carte. Le guide de saut tactile,
l’entraînement du lobby, les alertes et le repère PC ne changent pas.

Pour mesurer le gain en jeu, comparer la même arène et le même scénario
d’arrivée sur mobile avant/après, notamment les images longues au
chargement. Le contrôle Luau reproduit la suppression du travail du
script, pas un gain de FPS sur appareil.

## Alerte active : le chrono remplace aussi l’astuce d’arène

Pendant les premières secondes de manche, le panneau inférieur peut
encore recommander un pad ou une rampe pendant que le bandeau d’urgence
demande d’esquiver. Sur tactile, quand une alerte imminente est affichée,
le panneau inférieur garde le chrono de survie à la place de l’astuce.
Il se met à jour au changement d’alerte, sans attendre le prochain tick
serveur. L’astuce ne revient que si sa fenêtre serveur est toujours
ouverte. Le PC, les alertes, la finale, la fusion et les commandes ne
changent pas. Vérifier en partie une alerte juste avant et pendant
l’astuce, puis sa disparition avant/après la fin de la fenêtre.

## Pads d’entraînement : observer uniquement le lobby

Le script d’entraînement parcourait le monde entier et recevait les
arrivées et retraits de tous les éléments des arènes, alors que ses pads
sont des enfants directs de `GeneratedMap/Lobby/Activities`. Il suit
maintenant uniquement ces dossiers et les pads qu’ils contiennent.
Un pad qui arrive avant son attribut reste pris en charge ; les effets
et abonnements de l’ancien lobby sont retirés s’il est remplacé.

Les boosts, leur confirmation, les réglages graphiques et la progression
ne changent pas. En partie réelle, vérifier le boost avant et après le
changement d’arène, ainsi que l’arrivée tardive d’un pad sur mobile.

## Retour au lobby : un vrai décompte avant la revanche

Le panneau de récap utilise les secondes d’intermission reçues du
serveur. Avant le vote, il indique « Prépare-toi » et le décompte ;
pendant le vote, il indique l’action et le temps restant. En attente
sans échéance, il ne montre aucun chrono. Un profil non chargé conserve
son message de chargement. Un résultat répété ou plus ancien ne masque
plus le panneau après le début du retour au lobby ; la consigne liée
à la cause réelle de l’élimination reste affichée quand elle existe.

Vérifier le panneau FR et EN en rejoignant la revanche à différents
moments. Il n’y a ni délai ajouté, ni vote automatique, ni aller-retour
réseau supplémentaire.

## Caméra tactile : arrêter les vérifications hors partie

Le système qui rend les obstacles devant la caméra légèrement
transparents vérifie toujours la visibilité à la même cadence pendant
le compte à rebours et la manche, uniquement pour un participant.
Il n’a plus de minuterie en attente au lobby ou en spectateur.
À l’élimination, les transparences locales sont restaurées sans attendre
le prochain contrôle. Le premier contrôle part dès la reprise et un
contrôle différé de l’ancienne manche ne peut pas modifier la nouvelle.
Les limites de transparence et les vérifications de caméra restent
inchangées. Ce gain de travail ne vaut pas une mesure de FPS sur mobile.

## Dash : disponibilité et charge affichées dès leur réception

Le bouton suit les changements de manche, de participation, de
recharge et de réserve dès qu’ils sont reçus côté client. Le décompte
de recharge reste basé sur l’horloge serveur. Sur tactile, l’astuce
de prise en main attend la fin d’une alerte urgente ; si l’alerte
interrompt une astuce déjà visible, elle disparaît immédiatement.
Le bouton reste disponible pendant l’alerte lorsque le dash est
réellement utilisable. Aucun changement de portée, de recharge, de
requête réseau ou de règle d’activation.

## Storm Harbor : retirer l’ordre d’esquive après la sortie

Le balayage garde sa bande d’avertissement visible dans l’arène.
La consigne personnelle et ses flèches ne s’affichent que si le joueur
est dans le volume réellement balayé. Client et serveur utilisent
les mêmes limites de largeur et de hauteur : au-dessus ou à côté,
le jeu ne demande plus de sauter pour une menace déjà évitée.
La force, les délais et la rotation des balayages restent inchangés.

En jeu, vérifier la bordure de la bande, la sortie à pied, la montée
sur une plateforme et la priorité d’un météore ou d’une bombe proche.

## Lot alertes : consigne unique, ordre stable et arrêt à la sortie

- **Catastrophes simultanées.** La sélection des météores et des bombes
  ne dépend plus de l’ordre d’arrivée des objets. Parmi les impacts qui
  toucheraient le joueur, le plus proche dans le temps fixe la fenêtre
  de priorité ; la profondeur d’exposition départage les impacts quasi
  simultanés. Si la consigne est de sauter pour l’onde de choc, les
  chevrons locaux d’esquive ne donnent pas une instruction concurrente
  sur tactile. Les zones de danger dans le monde restent visibles.
- **Élimination et fin de manche.** L’alerte et ses repères personnels
  s’effacent au passage en spectateur ou au retrait de leur source.
  La vérification périodique ne tourne plus au lobby ni en spectateur.
  Les avertissements du monde, les dégâts et les délais sont inchangés.
- **Petit écran.** La consigne centrale se place après la barre Roblox
  et le compteur de survivants selon le profil d’écran. Le repère
  hors champ reste entre les zones réservées à l’en-tête et aux
  commandes ; il s’efface si la hauteur manque, sans supprimer la
  consigne centrale. Rendu et lisibilité restent à vérifier sur appareil.

Rejouer les cas suivants sur le même candidat : onde de choc et avis de
météore simultanés, deux impacts chevauchés, élimination avant l’impact,
arrivée en spectateur, passage de High à Low et rotation portrait/paysage.

## Lot spectateur : commandes tactiles et retour après réapparition

« Suivant » et « Entraînement » restent deux commandes séparées de
44 pixels de haut même lorsqu’elles sont affichées ensemble. Sans
animation de mise à l’échelle sur tactile, elles gardent cette taille
à l’ouverture du panneau. En mouvements réduits, la barre de vie
s’actualise immédiatement ; un changement de cible annule l’ancienne
animation de barre.

Le panneau d’entraînement attend désormais l’arrivée réelle de
l’avatar, sans abandonner après cinq secondes. Un avatar ancien ne
peut pas reprendre la caméra après une nouvelle réapparition. La
participation à la manche et les commandes de jeu restent inchangées.

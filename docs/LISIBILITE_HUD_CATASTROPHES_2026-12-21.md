# Une consigne locale à la fois

Le bandeau de manche conserve l’état global et le chronomètre de survie. La carte contextuelle reprend la place de l’ancienne alerte : **une action**, un symbole contrasté, le nom court du danger si la hauteur le permet et une horloge d’impact séparée. En format bas, l’action et l’horloge ne partagent pas le même texte et ne se redimensionnent pas à chaque dixième. Sur un écran trop étroit pour les deux, l’action garde toute la place.

## Priorité tactile

- Impact local : **ESQUIVE** pour un météore, **ÉCARTE-TOI** pour une bombe. Les symboles reprennent le losange et la barre utilisés au sol. Le dixième affiché est celui du danger nommé ; la priorité face à une onde de choc prend en compte l’impact qui arrive le premier parmi les zones qui couvrent réellement le joueur.
- Onde de choc : **PRÉPARE-TOI**, puis **SAUTE !** dans les 0,42 s prévues par le jeu, sauf si l’impact local est pratiquement simultané ou plus rapide. L’indication utilise l’heure serveur répliquée.
- Storm Harbor : **QUITTE LA VOIE** si le personnage est pris dans le balayage. Le balayage peut passer devant la simple préparation de l’onde, mais laisse passer l’urgence d’un impact ou celle du vrai saut. Lorsque la voie est déjà en train de balayer, plus d’horloge d’impact : elle ne doit pas faire croire qu’il reste du temps.
- Le bandeau inférieur tactile cesse d’afficher une autre consigne tactique et range le badge d’enchaînement pendant l’alerte. Le temps de survie, l’objectif, les commandes tactiles et les états finaux restent accessibles. La libération de la voie restitue l’affichage normal. L’ordre de priorité des dangers sur PC est inchangé.

Les chevrons restent soumis aux vérifications existantes du trajet et du support ; le texte n’attribue jamais de sécurité à une direction. Même cadence de contrôle, pas d’animation supplémentaire ni d’événement réseau. Pas de changement des délais de dégâts, collisions, récompenses ou effets au sol.

## Recette

Compilation Luau et génération de la place Rojo. Contrôles fonctionnels locaux : chronologie des dangers superposés, choix de l’horloge, marges du bandeau et alternance carte active / barre normale. Les profils de dimensions simulés ne remplacent pas une capture Roblox en jeu : à valider en paysage tactile et sur PC, en français et anglais. Aucun déploiement public.

# Property Shift

Jeu solo de puzzle physique 3D construit avec Godot 4.x Standard et GDScript. Le laboratoire utilise des objets à propriétés transférables et des mécanismes qui réagissent à leur comportement physique.

## Ouvrir le projet

1. Ouvrir Godot 4.x.
2. Importer le dossier `property_shift`.
3. Conserver le renderer **Compatibility**.
4. Lancer la scène principale avec F5.

Aucun asset ou service externe n'est requis.

## Commandes

| Action | Contrôle |
|---|---|
| Déplacement | Flèches directionnelles |
| Caméra | Souris |
| Saut | Espace |
| Absorber / transférer | X |
| Décharger la propriété | Z |
| Réinitialiser le laboratoire | R |
| Ouvrir la pause | Échap (pause / reprendre) |

La caméra reste indépendante de l'orientation du personnage. Le joueur peut pousser les objets expérimentaux en marchant contre eux ; la masse influence leur accélération.

## Propriétés physiques

- **REBON** : restitution élevée, rebond exploitable sur les pads.
- **ADHÉRENCE** : friction élevée et amortissement renforcé pour stabiliser un objet.
- **POIDS** : masse augmentée, nécessaire pour activer les plaques de pression.
- **NEUTRE** : paramètres physiques de base.

Une seule propriété peut être transportée. X absorbe ou transfère selon l'état du noyau ; Z décharge le noyau. Un transfert remplace la propriété de la cible.

## Progression guidée

La progression comprend dix étapes : trois transferts d'introduction, un transfert de poids suivi d'une plaque de pression, un transfert de rebond suivi d'un déclencheur temporisé, un transfert d'adhérence suivi d'une zone de stabilisation, puis une épreuve finale qui exige de réactiver les trois mécanismes pour ouvrir la sortie. La réussite dépend de la propriété portée et des conditions physiques observées, pas seulement de la position du joueur.

Les mécanismes sont réutilisables et comprennent :
- plaque de pression avec seuil de masse ;
- porte animée par la plaque ;
- déclencheur de rebond avec impulsion et plateforme temporisée ;
- zone de stabilité qui exige un objet adhérent suffisamment lent ;
- porte associée à la zone de stabilité.

Après les dix étapes, les mécanismes restent accessibles pour l'expérimentation libre. R restaure les objets, leurs propriétés, leurs vitesses, les mécanismes, les animations suivies, l'appareil, le joueur et la progression.

## Feedback et audio

Le HUD affiche l'objectif, la progression, la propriété portée, la cible et les messages d'interaction. Des sons courts sont synthétisés au démarrage à partir de données PCM : aucun fichier audio externe n'est requis.

## Validation

Le plan de vérification distingue les contrôles statiques des essais Godot, gameplay, caméra et performances à réaliser sur la machine cible : [docs/TEST_PLAN.md](docs/TEST_PLAN.md). Les tests moteur et les mesures FPS ne sont pas déclarés réussis sans exécution réelle.

## Structure

- `scenes/main.tscn` : scène principale.
- `scripts/main.gd` : construction du laboratoire, HUD, progression et audio procédural.
- `scripts/player_controller.gd` : déplacement, caméra, interaction physique avec les objets.
- `scripts/menu_input.gd` : gestion globale de la touche Échap, y compris lorsque la simulation est en pause.
- `scripts/physics_object.gd` : propriétés physiques, apparence et reset déterministe.
- `scripts/property_device.gd` : ciblage, absorption, transfert, décharge et feedbacks.
- `scripts/gameplay_mechanism.gd` : plaques, déclencheurs, zones de stabilité, portes et plateformes.

## Contraintes et validation

Le renderer Compatibility est conservé pour le matériel modeste visé. Les matériaux PBR restent simples et les effets sont légers. Le projet n'utilise pas SSAO/SSIL/SSR ni de dépendances externes. Les performances ne sont pas considérées comme validées avant mesure sur la machine cible.

La livraison a fait l'objet d'une revue statique des scripts et de la cohérence des références GitHub. Aucun exécutable Godot n'est disponible dans l'environnement d'édition de cette session : le lancement headless, la compilation GDScript par le moteur, les tests de collision en runtime et la mesure FPS n'ont donc pas été exécutés ici. Ils ne sont pas présentés comme validés.


## Interface et préférences

L'écran titre donne accès à une nouvelle partie, à la reprise d'une sauvegarde, aux paramètres et à la fermeture du jeu. Échap ouvre le menu pause et suspend la simulation ; une seconde pression reprend la partie. Les paramètres persistants comprennent le volume général, la sensibilité de la souris et l'inversion verticale.

## Sauvegarde

La progression est enregistrée dans le répertoire utilisateur Godot, pas dans le dépôt. La sauvegarde versionnée conserve l'étape, les propriétés, les positions, rotations et vitesses des objets expérimentaux, ainsi que les positions des mécanismes mobiles. Elle est actualisée après validation d'une étape et peut être déclenchée depuis le menu pause. Par sécurité, elle est différée si le noyau transporte une propriété : le joueur doit d'abord transférer ou décharger cette propriété. Chaque écriture passe d'abord par un fichier temporaire, puis vérifie le fichier publié. La sauvegarde précédente valide est conservée dans `user://property_shift_save.json.bak`. Si le fichier principal est absent ou invalide, le menu Continuer peut restaurer cette copie de secours. Un fichier temporaire interrompu n'est jamais considéré comme une sauvegarde valide.


## Finition P3

Le laboratoire dispose désormais d'une architecture visuelle structurée : plafond et nervures, trame au sol, panneaux muraux, encadrement de sortie et marquages chromatiques distincts pour les zones REBON, ADHÉRENCE et POIDS. Ces éléments utilisent des meshes et matériaux simples, sans textures externes ni lumières dynamiques supplémentaires.

Les interactions disposent de retours sonores distincts pour l'absorption, le transfert, la décharge, les mécanismes, les erreurs et les actions de menu. Les sons sont synthétisés localement à partir de PCM.

Le menu Paramètres propose trois profils graphiques réellement appliqués :
- **LOW** : glow désactivé et éclairage réduit.
- **MEDIUM** : glow modéré, profil par défaut.
- **HIGH** : glow renforcé.

La préférence graphique est enregistrée dans le fichier de configuration local. Le curseur est libéré lorsque la fenêtre perd le focus et recapturé au retour si le jeu n'est pas en pause. Les contrôles HUD décoratifs ignorent les événements souris afin de ne pas bloquer la caméra.

Le chargement vérifie désormais la version, la structure, les objets attendus, les propriétés, les noms de mécanismes et les vecteurs numériques finis avant de modifier l'état courant. Une sauvegarde malformée est rejetée plutôt que partiellement restaurée.


## Fiabilité des sauvegardes

Le chargement valide le format avant de modifier la scène. Les écritures sont préparées dans un fichier temporaire, promues seulement après contrôle de l'écriture, puis relues et validées. La dernière sauvegarde principale valide est conservée en copie `.bak` ; une copie de secours valide est utilisée si le fichier principal est illisible ou malformé. Les fichiers de sauvegarde restent dans le dossier utilisateur Godot et ne sont pas versionnés dans Git.


## Consolidation finale P5

La consolidation P5 corrige deux cas de cohérence identifiés lors de la revue finale :

- Depuis les paramètres ouverts pendant une pause, Échap revient désormais au menu Pause au lieu de reprendre la simulation derrière l'interface.
- Les nouvelles sauvegardes version 2 enregistrent aussi l'état actif des mécanismes. À la reprise, leurs cibles sont replacées sur leur position canonique active/inactive plutôt que sur une position intermédiaire capturée pendant une animation.

Le champ active_mechanisms est facultatif à la lecture : les sauvegardes version 2 antérieures restent acceptées et conservent leur ancien chemin de restauration. La version du format n'est pas incrémentée et aucune sauvegarde existante n'est migrée ou supprimée.

La validation de livraison reste séparée de l'implémentation : l'import Godot, les essais en jeu, l'export Windows et les mesures sur Intel HD Graphics 4400 doivent être observés sur une machine disposant du moteur et du matériel concernés. Aucun résultat de ce type n'est revendiqué par cette revue statique.


## Consolidation finale P6

La revue P6 corrige trois défauts de cohérence et de robustesse sans modifier le périmètre du jeu :

- Échap depuis les Paramètres ouverts à l’écran titre revient désormais à l’écran titre ; depuis une partie en pause, il revient au menu Pause.
- Une zone ADHÉRENCE se désactive si l’objet qui l’active cesse d’être stable, même s’il reste physiquement dans la zone.
- La validation des sauvegardes version 2 vérifie désormais les identités exactes des objets attendus, présence complète des quatre cibles mobiles et de l’instantané des trois mécanismes lorsqu’il est fourni, ainsi que des bornes physiques plausibles pour les positions, rotations et vitesses. Les fichiers invalides sont rejetés avant toute restauration. Le format v2 et la compatibilité des anciennes sauvegardes sont conservés.
- Les tweens de décharge sont suivis et arrêtés lors du reset de l’appareil, comme les autres effets temporaires.

Les contrôles statiques P6 et les scénarios supplémentaires G-24 à G-27 sont consignés dans [docs/TEST_PLAN.md](docs/TEST_PLAN.md). Aucun import Godot, test runtime, export Windows ou relevé FPS n’est revendiqué : ces validations restent non exécutées dans l’environnement de cette intervention.


## Finalisation P7

La revue finale P7 a renforcé la validation croisée des sauvegardes v2 : la progression déclarée doit désormais correspondre à l'historique des mécanismes terminés et à l'état de l'épreuve finale. Les instantanés facultatifs `active_mechanisms` restent rétrocompatibles ; le format v2 n'est pas modifié.

P7 clôt l'implémentation et la documentation du projet. Cette clôture ne constitue pas une certification d'exécution : l'import Godot, les tests interactifs, l'export Windows et les mesures de performance doivent être effectués avec Godot sur la machine cible. Voir [docs/TEST_PLAN.md](docs/TEST_PLAN.md) pour les statuts précis.

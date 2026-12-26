# PROPERTY SHIFT — MASTER ROADMAP
## Feuille de route maîtresse d'implémentation, de validation et de réalisation — clôture P7

**Version :** 1.2 · **Branche :** `rebuild/property-shift` · **Projet :** `property_shift/`  
**Moteur :** Godot 4.x Standard / GDScript · **Cible :** Windows 10 x64 · **Budget :** 0

---

## 0. Vision et règles de pilotage

### Vision
**Property Shift** est un jeu solo 3D de puzzle et d'expérimentation physique. Le joueur utilise un appareil pour absorber une propriété physique d'un objet, puis la transférer à un autre. Le plaisir vient de la compréhension intuitive des propriétés, de leurs effets visibles, de la découverte de solutions et des conséquences physiques inattendues.

L'identité du jeu ne doit pas devenir un jeu de course générique ni une démonstration technique sans boucle ludique. La mécanique de transfert doit produire des situations amusantes et encourager l'expérimentation.

### Priorité absolue
1. Plaisir et lisibilité de la boucle de jeu.
2. Contrôles précis et feedback immédiat.
3. Stabilité et performances sur le PC cible.
4. Variété de puzzles et possibilités d'expérimentation.
5. Finition visuelle, audio et confort.
6. Partage et retours de joueurs.
7. Commercialisation éventuelle seulement si le jeu est déjà amusant et suscite un intérêt réel.

La commercialisation n'est pas un objectif de conception immédiat. Elle ne doit jamais justifier de sacrifier le gameplay.

### Principes non négociables
- Prototype jouable avant systèmes complexes.
- Le code écrit n'est pas une fonctionnalité validée : il faut l'exécuter et la tester.
- Ne pas ajouter de mécanique sans bénéfice ludique explicite.
- Ne pas multiplier les propriétés avant validation des trois premières.
- Pas de boutique, monnaie, monétisation ou progression artificielle au prototype.
- Pas de photoréalisme ni d'effets coûteux.
- Concevoir pour le matériel réel le plus faible.
- Aucun achat ou abonnement obligatoire ; aucune dépendance en ligne.
- Préserver l'ancien projet C++ du dépôt. Le jeu vit dans `property_shift/` sur sa branche dédiée.

### Méthode
**Concevoir → implémenter → lancer → jouer → observer → mesurer → corriger → documenter.**  
Chaque phase se termine par un critère de sortie vérifiable. En cas d'échec : corriger, simplifier ou abandonner avant d'élargir le périmètre.

---

## 1. Contexte technique et contraintes

### Matériel de référence
| Élément | Configuration |
|---|---|
| CPU | Intel Core i3-4130 |
| GPU | Intel HD Graphics 4400 |
| RAM | 10 Go |
| OS | Windows 10 Pro 22H2, 64 bits |
| Pilote observé | Intel 20.19.15.5126 |
| Résolution initiale | 1280 × 720 |
| Cible de fluidité | 30 FPS minimum, à mesurer |

Le seuil de 30 FPS est un objectif de validation, pas une performance garantie ou déjà mesurée. Toute mesure doit préciser la résolution, la scène et la configuration.

### Stack retenue
- Godot 4.x Standard, GDScript ; version exacte confirmée dans l'éditeur.
- Renderer **Compatibility** pour la compatibilité avec Intel HD 4400.
- Blender facultatif, uniquement si des modèles dédiés deviennent nécessaires.
- Git/GitHub pour le versionnement.
- VS Code et Git Bash sont déjà installés.
- La première salle est générée par code ; aucun asset externe n'est requis.
- Tout asset externe futur doit être gratuit et sa licence vérifiée.

### Budget graphique
Privilégier meshes simples, matériaux StandardMaterial3D, peu de lumières, ombres désactivées au départ, textures modestes, réutilisation des ressources et géométrie modulaire. Éviter au départ SSAO, SSR, GI coûteuse, volumétrie, shaders complexes, grandes scènes ouvertes, transparences nombreuses et trop de corps physiques actifs.

---

## 2. Concept et règles du gameplay

### Boucle fondamentale
1. Le joueur vise un objet compatible avec le réticule central.
2. **X** absorbe sa propriété ; la source devient neutre.
3. Le joueur vise un autre objet compatible.
4. **X** transfère la propriété ; la propriété spéciale existante de la cible est remplacée.
5. **Z** décharge la propriété transportée ; la source reste neutre.
6. **R** réinitialise la salle, les objets, les vitesses, l'énergie et la progression.

Une seule propriété est transportée à la fois. Une source absorbée ne peut pas être sa propre cible.

### Propriétés initiales
| État | Couleur indicative | Effet attendu | Paramètres |
|---|---|---|---|
| Neutre | Bleu/gris | Comportement standard | Valeurs de base |
| REBON | Orange | Rebond plus important | Restitution élevée |
| ADHÉRENCE | Vert | Accroche au sol et arrêt plus rapide | Friction et amortissement élevés |
| POIDS | Violet | Objet nettement plus lourd | Masse augmentée |

Les paramètres physiques actuels sont provisoires. Ils doivent être équilibrés en jeu : une valeur extrême n'est pas nécessairement amusante. ADHÉRENCE ne signifie pas escalade murale ; POIDS ne doit pas rendre l'objet inutilisable ; REBON doit rester maîtrisable.

### Cas limites obligatoires
- Objet neutre : absorption refusée avec explication.
- Cible non compatible ou hors portée : opération refusée.
- Cible masquée par un obstacle : aucun transfert à travers le mur.
- Cible identique à la source : transfert refusé.
- Cible ayant déjà une propriété : remplacement propre.
- Z sans propriété transportée : aucun changement, message informatif.
- Objet supprimé/invalide pendant une opération : annulation propre.
- Reset : restaurer positions, rotations, propriétés, vitesses, état transporté, surlignage et progression.
- Définir des couches de collision explicites pour monde, joueur et objets interactifs.

---

## 3. Contrôles, caméra et ciblage

### Contrôles de référence
| Action | Contrôle |
|---|---|
| Avancer / reculer | Flèches haut / bas |
| Déplacement latéral | Flèches gauche / droite |
| Orienter la caméra | Souris |
| Sauter | Espace |
| Absorber / transférer | X |
| Décharger | Z |
| Reset | R |
| Libérer / reprendre la souris | Échap |

Les commandes doivent être centralisées dans InputMap et identiques dans le jeu, le HUD et la documentation. Ne plus afficher d'anciennes instructions WASD ou clic gauche/droit.

### Caméra
- Caméra troisième personne orbitale.
- Souris : rotation horizontale et verticale du pivot.
- Le personnage peut tourner vers sa direction de déplacement, mais ne doit pas entraîner une rotation parasite de la caméra.
- Déplacement relatif à l'orientation horizontale de la caméra.
- Inclinaison verticale bornée.
- SpringArm pour limiter les pénétrations dans la géométrie.
- Souris capturée au lancement ; Échap libère et permet de reprendre le contrôle.

Tester les déplacements dans toutes les orientations de caméra, notamment le mouvement latéral et le changement rapide de direction.

### Feedback de visée
- Réticule central permanent.
- Rayon énergétique visible, terminé au point d'impact.
- Point d'impact lumineux.
- Cible compatible surlignée et/ou pulsante.
- Texte contextuel près du réticule : objet visé et action possible.
- Couleur du rayon liée à la propriété transportée.
- Messages distincts : cible valide, cible neutre, source absorbée, absence de cible, hors portée et obstacle.

Le ciblage est une exigence P0, pas un embellissement facultatif.

---

## 4. Phases de réalisation et critères de sortie

Les phases sont séquentielles. Ne pas passer à la suivante si les critères de sortie de la phase courante échouent.

### Phase 0 — Fondations
**Objectif :** projet propre, versionné et lançable.

Travail : projet Godot autonome dans `property_shift/`, scène principale, scripts séparés, renderer Compatibility, configuration fenêtre/gravité, README et périmètre, branche dédiée, aucun service payant.

**État :** structure créée ; première scène lancée et observée dans Godot 4.8 Compatibility.  
**Sortie :** projet importé depuis le dépôt, lancé sans erreur bloquante.

### Phase 1 — Prototype mécanique P0
**Objectif :** valider absorption et transfert.

Travail : CharacterBody3D, caméra third-person/SpringArm, déplacement, saut, souris, appareil, raycast, quatre objets physiques, trois propriétés, absorption, transfert, remplacement, décharge, rayon, feedback, reset et HUD.

**État :** code initial implémenté ; une capture en exécution confirme que la salle, le personnage, les objets et le HUD s'affichent. Les contrôles et interactions de la dernière révision doivent être retestés.  
**Sortie :** commandes correctes, caméra indépendante, ciblage fiable, transfert déterministe, pas de transfert à travers un obstacle, reset reproductible, aucune erreur bloquante.

### Phase 2 — Onboarding et défis
**Objectif :** comprendre le jeu en quelques minutes sans explication orale.

Défis :
1. REBON : `BounceCube → TargetCube`.
2. ADHÉRENCE : `GripCube → BounceCube`.
3. POIDS : `HeavyCube → GripCube`.

Travail : objectifs HUD, validation uniquement si source + propriété + cible sont exactes, feedback d'erreur, progression, mode libre après le troisième défi, reset au premier défi, aide de commandes.

**État :** système et validation source/cible/propriété implémentés dans le dernier lot ; validation manuelle en attente.  
**Sortie :** nouveau joueur comprend la visée et le transfert ; aucune fausse validation ; erreurs explicites ; mode libre accessible.

### Phase 3 — Validation du plaisir (vertical slice)
**Objectif :** déterminer si le cœur du jeu est réellement amusant.

Organiser des sessions de 3 à 5 minutes. Observer sans donner immédiatement les solutions. Mesurer le temps de compréhension, les erreurs de ciblage, les essais spontanés et l'envie de recommencer. Ajuster masse, friction, restitution, tailles et positions. Supprimer les règles confuses.

Questions : le joueur comprend-il sa cible ? Le résultat du transfert est-il perceptible ? Les propriétés se distinguent-elles ? Le joueur expérimente-t-il après les défis ? A-t-il envie d'essayer d'autres combinaisons ?

**Sortie :** testeurs comprennent la boucle, terminent les défis sans assistance constante et continuent volontairement à expérimenter. Sinon, corriger le gameplay avant tout nouveau contenu.

### Phase 4 — Robustesse et architecture
**Objectif :** fiabiliser avant d'élargir.

Travail : séparer contrôleur, caméra, appareil, objets, propriétés, défis, HUD et salle ; remplacer nombres/chaînes magiques par enums, constantes et données typées ; centraliser définitions des propriétés (nom, couleur, description, paramètres) ; centraliser règles de ciblage/transfert ; définir couches de collision ; traiter références invalides et durée de vie des objets ; rendre le reset déterministe ; tester les états limites ; isoler la progression du HUD ; ajouter tests de logique quand cela est raisonnable.

Architecture cible indicative, à adopter progressivement :
- `scenes/` : scènes principales et composants.
- `scripts/player/` : contrôleur et caméra.
- `scripts/device/` : ciblage et transfert.
- `scripts/objects/` : objets et propriétés.
- `scripts/gameplay/` : salle, défis et progression.
- `scripts/ui/` : HUD et menus.
- `resources/` : définitions de propriétés et défis.
- `tests/` : scénarios et tests de règles.

Ne pas sur-architecturer un prototype de petite taille.  
**Sortie :** règles métier isolées, cas limites traités, changements locaux sans régression.

### Phase 5 — Optimisation et compatibilité
**Objectif :** expérience stable sur la machine de référence.

Mesurer FPS au repos, en déplacement et pendant les interactions, à 1280×720 puis à d'autres résolutions si pertinent. Tester plusieurs corps physiques et plusieurs minutes de jeu. Mesurer mémoire, chargements, saccades. Réduire ombres, transparences, géométrie et mises à jour inutiles ; éviter allocations répétées dans les boucles fréquentes.

Consigner configuration, pilote, résolution, FPS moyen/minimum observé, nombre d'objets actifs et ressenti.

**Sortie :** objectif initial de 30 FPS minimum atteint dans le scénario de référence, sans défaut bloquant. Si non atteint, optimiser avant d'ajouter des effets.

### Phase 6 — Direction artistique
**Objectif :** identité visuelle forte sans nuire à la lisibilité.

Direction : low-poly stylisé, laboratoire compact et expérimental, palette cohérente cyan/bleu pour appareil/neutre, orange pour rebond, vert pour adhérence, violet pour poids. Silhouette du joueur reconnaissable, objets simples avec noyau/anneau/étiquette, décors guidant le regard.

Travail : mini-charte (palette, matériaux, échelle, typographie), amélioration personnage/appareil/salle, animations discrètes, modèles Blender seulement si valeur ajoutée réelle, contraste suffisant et signification non dépendante uniquement de la couleur.

**Sortie :** propriétés identifiables rapidement, identité cohérente, performances maintenues.

### Phase 7 — Audio
**Objectif :** renforcer la compréhension.

Sons distincts d'absorption, transfert, décharge, cible invalide et réussite. Ambiance légère facultative et désactivable. Volume réglable. Sons originaux ou assets libres avec licences vérifiées.

**Sortie :** audio utile, non intrusif et cohérent.

### Phase 8 — Variété de puzzles
**Objectif :** profondeur sans complexité gratuite.

Ordre : salles courtes avec trois propriétés ; rampes, plateformes et obstacles simples ; défis à plusieurs transferts ; solutions alternatives ; objectifs facultatifs ; bac à sable ; sauvegarde locale uniquement lorsque le contenu la justifie.

Chaque salle doit introduire une décision distincte : timing, ordre des transferts, masse, rebond, adhérence, trajectoire ou interaction. Ne pas produire plusieurs salles qui ne font que déplacer les mêmes cubes.

**Sortie :** chaque salle propose une situation nouvelle sans imposer une règle nouvelle à chaque fois.

### Phase 9 — Mécaniques exploratoires futures
Les idées discutées ne font PAS partie du P0. Elles restent en attente jusqu'à validation du cœur de jeu.

| Piste | Idée | Statut |
|---|---|---|
| Magnétisme directionnel | Attraction/répulsion et direction de l'influence | Prototype isolé ultérieur |
| Monde pliable | Modifier localement géométrie ou connexions spatiales | Recherche exploratoire |
| Réseau élastique | Relier objets par contraintes physiques | À évaluer |
| Morphologie adaptative | Modifier forme/dimensions d'un objet | À évaluer |
| Contrôle temporel local | Modifier la vitesse du temps dans une zone | Recherche exploratoire |

Chaque piste doit d'abord être démontrée dans une scène isolée, avec interaction compréhensible et coût de performance acceptable. Intégrer seulement si elle apporte un plaisir nouveau et mesurable.

### Phase 10 — Finition et distribution
**Objectif :** version Windows autonome partageable.

Travail : menu principal, pause, réglages graphiques/audio, sensibilité souris, résolution, aide et remappage si justifiés, lisibilité/accessibilité, crédits/licences, export Windows x86_64, test sur PC sans éditeur Godot, vérification des fichiers et sauvegardes, versionnement et notes de version.

**Sortie :** export autonome fonctionnel, commandes documentées, aucune dépendance de développement.

### Phase 11 — Partage et décision
Partager une build gratuite à un petit groupe. Donner une consigne neutre, recueillir problèmes de compréhension, bugs et moments amusants, prioriser les observations plutôt que les demandes isolées. Publier des itérations. Décider ensuite si le jeu mérite plus de contenu, une démo publique ou une étude commerciale. La monétisation reste postérieure à la preuve d'intérêt.

---

## 5. Gestion Git et documentation

### Branches
- `main` : branche stable/historique.
- `rebuild/property-shift` : développement du nouveau jeu.
- `prototype/property-shift-p0` : expérimentation historique à préserver.

Ne pas écraser ou mélanger les anciens travaux sans décision explicite.

### Commits
Préfixes : `feat:`, `fix:`, `refactor:`, `perf:`, `docs:`, `test:`. Un commit doit correspondre à un changement cohérent et testable.

Après chaque lot : inspecter les fichiers, vérifier chemins et références Godot, lancer le jeu, lire Output, tester le scénario, documenter le résultat.

### Documents à maintenir
- `README.md` : ouverture, contrôles et aperçu.
- `docs/PROJECT_SCOPE.md` : périmètre et contraintes.
- `docs/MASTER_ROADMAP.md` : vision, phases, priorités et critères.
- `docs/TEST_PLAN.md` : scénarios et résultats de test.
- `CHANGELOG.md` : changements notables à partir des versions distribuables.

---

## 6. Plan de validation détaillé

### Tests fonctionnels P0
| ID | Scénario | Résultat attendu |
|---|---|---|
| F-01 | Lancer Compatibility | Salle visible, pas de crash |
| F-02 | Utiliser les quatre flèches | Déplacement dans les quatre directions |
| F-03 | Déplacer la souris | Caméra orbitale |
| F-04 | Déplacement latéral | Pas de rotation caméra parasite |
| F-05 | Sauter | Saut puis retour au sol |
| F-06 | Viser un cube | Réticule, rayon et surlignage cohérents |
| F-07 | Viser à travers un mur | Aucun ciblage derrière l'obstacle |
| F-08 | X sur source valide | Source neutre, propriété transportée |
| F-09 | X sur seconde cible | Propriété transférée |
| F-10 | Reviser la source | Transfert refusé |
| F-11 | Absorber un objet neutre | Refus expliqué |
| F-12 | Z sans énergie | Aucun changement, message |
| F-13 | Z avec énergie | Décharge, source reste neutre |
| F-14 | Cible déjà spéciale | Ancienne propriété remplacée |
| F-15 | R | Salle, objets, énergie et défi restaurés |
| F-16 | Échap puis reprise | Souris libérée puis recapturée |
| F-17 | Trois défis | Progression exacte, puis mode libre |

### Tests physiques
- Comparer rebond neutre/REBON.
- Comparer glissement neutre/ADHÉRENCE.
- Comparer déplacement/collision neutre/POIDS.
- Vérifier qu'une propriété n'affecte pas les autres objets.
- Vérifier reset sans vitesse résiduelle.
- Tester collisions simultanées et proximité des murs.
- Vérifier absence de traversée du sol/obstacles dans les cas normaux.

### Tests de performance
Mesurer repos, déplacement et interactions pendant plusieurs minutes. Noter résolution, FPS moyen et minimum observé, saccades, mémoire et nombre d'objets actifs. Ne jamais publier un chiffre sans contexte de mesure.

### Test utilisateur
Pour chaque testeur, relever : compréhension sans explication, temps jusqu'au premier ciblage et transfert, erreurs de visée, défi le plus difficile, expérimentations spontanées, envie de rejouer et raison précise. Le signal de réussite principal est l'expérimentation volontaire après les défis.

---

## 7. Validation manuelle avant distribution

Les systèmes ci-dessous sont présents dans le code de la branche. Leur présence ne remplace pas une validation dans Godot sur la machine cible. Exécuter les scénarios du document `docs/TEST_PLAN.md` avant toute diffusion d'un build.

Priorités de validation :
1. Importer le projet avec Godot 4.x Standard et vérifier l'absence d'erreurs GDScript.
2. Lancer la scène principale en renderer Compatibility.
3. Tester la capture souris, la rotation de caméra, l'indépendance caméra/personnage, les menus, la pause et la reprise.
4. Jouer les dix étapes dans l'ordre, tester les trois propriétés, les mécanismes, les resets et le mode expérimentation.
5. Vérifier sauvegarde, reprise, corruption du fichier principal et récupération depuis la copie `.bak`.
6. Mesurer les performances sur la configuration Intel HD Graphics 4400 à 1280 × 720.
7. Tester un export Windows autonome sur une machine sans éditeur Godot.

Aucun résultat runtime ou FPS ne doit être renseigné sans exécution réelle. Les statuts actuels sont récapitulés en section 9 et dans le plan de test.

---

## 8. Définition de « terminé »

Une tâche est terminée uniquement si :
- code intégré dans la bonne branche ;
- projet ouvert dans la version Godot cible ;
- scénario exécuté ;
- erreurs et avertissements importants traités ;
- comportement attendu observé ;
- documentation cohérente ;
- budget et performances respectés.

Une fonctionnalité non testée porte le statut **implémentée — validation en attente**, jamais « terminée ».

---

## 9. État de référence vérifié sur la branche `rebuild/property-shift`

| Élément | Statut vérifiable |
|---|---|
| Projet Godot et scène principale | Présents ; références de fichiers vérifiées statiquement |
| Renderer Compatibility et fenêtre 1280 × 720 | Configurés dans `project.godot` |
| Personnage, déplacement et caméra indépendante | Implémentés ; validation runtime en attente |
| Flèches / souris / Espace / X / Z / R / Échap | Contrôles configurés dans le code ; validation runtime en attente |
| REBON / ADHÉRENCE / POIDS | Trois propriétés implémentées dans `physics_object.gd` |
| Mécanismes PRESSURE / BOUNCE / GRIP_ZONE | Implémentés ; interactions physiques non testées dans cette session |
| Progression | Dix étapes déclarées dans `main.gd` |
| Menus, pause et paramètres | Implémentés ; navigation runtime non testée |
| Sauvegarde versionnée | Implémentée ; écriture temporaire, copie de secours, récupération et instantané des mécanismes en P4/P5 ; compatibilité du format 2 conservée ; tests runtime en attente |
| Environnement procédural, audio et profils graphiques | Implémentés dans le code ; rendu et audio non mesurés |
| Revue statique de la branche | Revue P5 des scripts, scènes, configuration, contrôles de menu et chemins de sauvegarde ; aucune duplication détectée dans les fonctions contrôlées |
| Validation GDScript par Godot | Non exécutée dans l'environnement de cette session |
| Import headless et tests runtime | Non exécutés |
| Tests de progression et de physique | Non exécutés |
| FPS et mémoire sur PC cible | Non mesurés |
| Export Windows autonome | Non réalisé |

Ce tableau distingue explicitement la présence du code, la vérification statique et la validation par exécution. Il doit être actualisé uniquement à partir de tests observés.

---

## 10. Décision directrice

**La réussite de Property Shift ne se mesure pas à sa taille, au nombre de systèmes ou au niveau de détail graphique. Elle se mesure à la qualité de son interaction centrale : viser, absorber, transférer, observer le résultat et avoir envie d'essayer autre chose.**

Tant que cette boucle n'est pas convaincante, le projet doit rester petit, rapide à lancer, facile à modifier et agréable à tester.


---

## 11. P5 — Intervention finale de consolidation et clôture

P5 a consolidé les sauvegardes et la navigation de pause. P6 constitue l'intervention finale de durcissement et de clôture dans le périmètre actuel de Property Shift. Elle ne crée pas de nouveau système de gameplay et ne modifie pas le concept, les dix étapes, les trois propriétés, les trois mécanismes, les contrôles ou les profils graphiques.

### Corrections livrées

- **Navigation des menus :** Échap depuis Paramètres, lorsque ces paramètres ont été ouverts pendant une partie en pause, revient au menu Pause. La simulation ne reprend plus derrière l'écran de paramètres.
- **Persistance des mécanismes :** les nouvelles sauvegardes version 2 contiennent le booléen d'activation des mécanismes. Au chargement, les cibles animées sont replacées sur leur position active ou inactive canonique, au lieu de conserver un point arbitraire d'une animation sauvegardée en cours.
- **Compatibilité :** le champ active_mechanisms est facultatif à la lecture. Les anciennes sauvegardes version 2 restent donc lisibles ; aucun incrément de version ni migration destructive n'est introduit.
- **Validation :** la présence du code et les contrôles statiques sont consignés séparément des tests qui nécessitent le moteur ou la machine cible.

### État de clôture

L'implémentation dans le périmètre convenu est consolidée et publiée. Cela ne constitue pas une certification runtime : aucun import headless, lancement du jeu, test physique, export Windows ou relevé FPS ne peut être déclaré sans exécution effective dans Godot et sur le matériel concerné.

Les scénarios du plan de test restent une procédure de validation de livraison à exécuter sur la machine cible, et non une phase d'implémentation supplémentaire. Les performances à 1280 × 720 et l'objectif de 30 FPS restent non mesurés. La consolidation finale P6 est documentée en section 12 ; aucune phase ultérieure n'est définie dans le périmètre actuel.


---

## 12. P6 — Perfectionnement final, durcissement et clôture

P6 est la dernière intervention d’implémentation du périmètre actuel. Elle n’ajoute aucun système de gameplay et conserve les dix étapes, les trois propriétés, les trois mécanismes, le mode expérimentation, les contrôles, le renderer Compatibility et le format de sauvegarde version 2.

### Défauts corrigés

- **Contexte des menus :** Échap depuis Paramètres retourne à l’écran titre si les paramètres ont été ouverts depuis le titre, ou au menu Pause s’ils ont été ouverts pendant une partie suspendue.
- **Cohérence de GRIP_ZONE :** l’activation est retirée si aucun corps admissible n’est suffisamment lent. Un objet qui accélère dans le volume ne maintient plus indéfiniment la porte ouverte.
- **Validation des sauvegardes :** les identités des objets sont comparées à la liste exacte des objets expérimentaux attendus ; les quatre cibles mobiles sont obligatoires et un instantané P5 présent doit contenir les trois mécanismes. Les positions, rotations et vitesses du joueur, des objets et des cibles mobiles sont contrôlées contre des bornes de sécurité, en complément de la validation numérique finie existante. Une donnée hors limites est rejetée avant la restauration.
- **Cycle de vie des effets :** le tween de décharge est suivi avec les autres effets temporaires et peut être annulé par le reset de l’appareil.

### Compatibilité et périmètre

- Le format de sauvegarde reste en version 2 ; aucun changement de schéma ni migration destructive n’est effectué.
- Le champ facultatif active_mechanisms continue d’accepter les sauvegardes v2 antérieures à P5.
- Aucun asset, service, compte, plugin ou coût externe n’est introduit.
- Aucun fichier hors de property_shift/ n’est modifié.

### Validation et clôture

La revue P6 comprend une inspection des scripts, de la scène principale, de la configuration Godot et des documents. Les corrections sont couvertes par les nouveaux scénarios G-24 à G-27 du plan de test. Ces scénarios restent marqués non exécutés en runtime. L’environnement d’édition ne dispose pas d’un moteur Godot utilisable : aucune compilation GDScript, aucun import headless, aucune session de jeu, aucun export Windows et aucune mesure de performance matérielle ne sont revendiqués.

P6 est close côté implémentation et publication lorsque le commit distant et le périmètre du diff sont vérifiés. La certification runtime reste explicitement distincte et ne peut être déduite de la seule inspection du dépôt.


---

## 5. P7 — Finalisation et clôture définitive

**État :** clôturée côté implémentation et publication sur `rebuild/property-shift`.

### Audit final

La revue P7 a réinspecté les six scripts GDScript, la scène principale, la configuration Godot et les documents de référence. Les responsabilités restent réparties entre orchestration du laboratoire (`main.gd`), contrôleur joueur, appareil de transfert, objets physiques et mécanismes. La scène principale est construite par code ; elle ne référence qu'un script externe dans son fichier .tscn.

Les contrôles ont porté sur les interactions, le cycle de vie des effets et tweens, les transitions titre/pause/paramètres, les entrées AZERTY, les mécanismes, les états de progression, la sauvegarde v2, le renderer Compatibility et les contraintes de performance. Aucun changement visuel, audio ou physique n'a été effectué sans défaut statique suffisamment démontré.

### Correction P7 publiée

La validation des sauvegardes vérifie maintenant la cohérence croisée entre :
- l'index de progression et les mécanismes déclarés terminés ;
- la séquence finale et le stade courant, en préservant le cas transitoire légitime où le troisième mécanisme vient d'être activé avant le passage immédiat à l'étape terminée ;
- les mécanismes actifs et ceux que la progression autorise à activer avant l'épreuve finale.

Le format reste **v2**. Le champ `active_mechanisms` demeure facultatif pour les anciennes sauvegardes v2. Aucune donnée utilisateur n'est migrée ou supprimée par cette correction.

### Clôture

P0 à P6 sont conservées comme historique. P7 est la dernière phase d'implémentation prévue ; aucune P8 n'est définie. La clôture porte sur le code inspecté, la correction P7, la documentation et la publication Git. Elle ne prétend pas certifier le comportement runtime, l'export ou les performances sur Intel HD Graphics 4400 : ces résultats nécessitent une exécution sur la machine cible et sont suivis dans le plan de tests.

# Property Shift — plan de validation final P6

Ce document sépare les contrôles statiques accessibles depuis le dépôt des essais qui nécessitent le moteur Godot ou la machine Windows cible. Une fonctionnalité présente dans le code n'est pas considérée comme validée en runtime.

## Environnement de référence

- Godot 4.x Standard, version exacte à relever au moment du test.
- Renderer Compatibility.
- Windows 10 x64.
- Intel Core i3-4130, Intel HD Graphics 4400, 10 Go RAM.
- Résolution cible : 1280 × 720.
- Cible de performance : 30 FPS, à mesurer et non présumée.

## Contrôles statiques réalisés sur la branche

| Contrôle | Résultat |
|---|---|
| Branche et HEAD | HEAD P5 confirmé avant P6 ; HEAD P6 vérifié sur `rebuild/property-shift` |
| Périmètre du diff P6 | Sept fichiers modifiés ; tous sous `property_shift/`, aucun fichier extérieur |
| Arborescence du projet | Scène, configuration, six scripts, README et documents présents |
| Scène principale | `scenes/main.tscn` référence `scripts/main.gd` |
| Préchargements de scripts | Les scripts gameplay référencés existent dans le dossier du projet |
| Configuration | Main scene, Compatibility et 1280 × 720 présents |
| Progression et propriétés | Dix étapes, trois propriétés et trois modes de mécanismes présents dans le code |
| Caméra et focus | Pivot caméra indépendant, rotation souris et notifications de focus présentes |
| Duplication de fonctions | Aucune fonction dupliquée dans les six scripts inspectés en P6 |
| Délimiteurs source | Parenthèses, crochets et accolades équilibrés dans les six scripts inspectés en P6 |
| Sauvegarde | Transaction .tmp/.bak conservée ; validation P6 des identités, clés complètes, valeurs finies et bornes inspectée statiquement |
| Navigation des menus | Échap depuis Paramètres revient au contexte titre ou Pause selon l'origine ; test interactif non exécuté |
| Restauration des mécanismes | État actif persisté et positions canoniques conservés ; désactivation GRIP_ZONE sur perte de stabilité inspectée ; runtime non exécuté |
| CI GitHub | Aucun workflow run ni statut combiné retourné pour le HEAD P6 contrôlé |

Ces contrôles ne constituent ni une compilation GDScript, ni un import Godot, ni un test de jeu.

## Essais à exécuter dans Godot

| ID | Scénario | Résultat attendu | Statut de cette session |
|---|---|---|---|
| G-01 | Importer le dossier dans Godot 4.x | Import sans erreur ni ressource manquante | Non exécuté |
| G-02 | Lancer la scène en Compatibility | Écran titre affiché, aucun crash | Non exécuté |
| G-03 | Nouvelle partie | Laboratoire et HUD affichés | Non exécuté |
| G-04 | Flèches dans les quatre directions | Déplacement correct | Non exécuté |
| G-05 | Souris et mouvement latéral | Caméra orbitale indépendante du personnage | Non exécuté |
| G-06 | Capture, clic, pause et reprise | Curseur cohérent ; Échap ouvre/ferme la pause | Non exécuté |
| G-07 | Perte puis retour du focus Windows | Curseur libéré puis recapturé uniquement en jeu | Non exécuté |
| G-08 | Saut et collisions | Saut stable, pas de traversée anormale du sol | Non exécuté |
| G-09 | Absorber / transférer / décharger | Propriété et feedback cohérents ; une seule propriété portée | Non exécuté |
| G-10 | REBON, ADHÉRENCE et POIDS | Différences physiques perceptibles et contrôlables | Non exécuté |
| G-11 | Dix étapes | Ordre, conditions et progression corrects | Non exécuté |
| G-12 | Reset R | Objets, vitesses, appareil, mécanismes et progression restaurés | Non exécuté |
| G-13 | Mode expérimentation | Mécanismes disponibles après la progression | Non exécuté |
| G-14 | Pause et audio | Simulation suspendue ; aucun son de gameplay ne continue après l'ouverture de la pause | Non exécuté |
| G-15 | Paramètres | Volume, sensibilité, inversion et qualité persistants après redémarrage | Non exécuté |
| G-16 | Sauvegarde puis Continuer | Progression et état sauvegardés restaurés | Non exécuté |
| G-17 | Fichier principal corrompu avec .bak valide | Récupération depuis la copie de secours | Non exécuté |
| G-18 | Fichier principal et .bak invalides | Chargement refusé sans restauration partielle de la scène | Non exécuté |
| G-19 | Export Windows autonome | Lancement sur machine sans éditeur Godot | Non exécuté |

## Mesures de performance

Effectuer les mesures sur la machine cible, à 1280 × 720, pour chacun des profils LOW, MEDIUM et HIGH. Noter le pilote graphique et la version exacte de Godot.

| Profil | Scénario | FPS moyen | FPS minimum | Mémoire | Statut |
|---|---|---:|---:|---:|---|
| LOW | Laboratoire au repos | À mesurer | À mesurer | À mesurer | Non exécuté |
| LOW | Déplacement et interactions | À mesurer | À mesurer | À mesurer | Non exécuté |
| MEDIUM | Laboratoire au repos | À mesurer | À mesurer | À mesurer | Non exécuté |
| MEDIUM | Déplacement et interactions | À mesurer | À mesurer | À mesurer | Non exécuté |
| HIGH | Laboratoire au repos | À mesurer | À mesurer | À mesurer | Non exécuté |
| HIGH | Déplacement et interactions | À mesurer | À mesurer | À mesurer | Non exécuté |

Ne pas annoncer 30 FPS stables sans mesures répétées dans les scénarios indiqués.

## Commande d'import headless

Depuis Git Bash, avec le chemin Godot installé localement :

```bash
"/d/hakim/Project Godot/Godot/Engine/Godot.exe" --headless --path "/d/hakim/Project Godot/Godot/Projects/HK-3D-Racing-Engine/property_shift" --editor --quit
```

Consigner les erreurs et avertissements du moteur. Un import headless réussi ne remplace pas les tests gameplay, caméra ou performance.


## Contrôles P5 ajoutés

| ID | Scénario | Résultat attendu | Statut de cette session |
|---|---|---|---|
| G-20 | Ouvrir Paramètres depuis Pause puis presser Échap | Retour au menu Pause ; la simulation reste suspendue | Non exécuté en runtime ; chemin de code inspecté |
| G-21 | Sauvegarder pendant l'animation d'un mécanisme puis continuer | La cible retrouve son endpoint actif/inactif canonique et l'état actif est cohérent | Non exécuté en runtime ; sérialisation/restauration inspectée |
| G-22 | Charger une ancienne sauvegarde version 2 sans active_mechanisms | Chargement accepté sans migration destructive | Non exécuté en runtime ; compatibilité facultative inspectée |
| G-23 | Charger un champ active_mechanisms malformé | Sauvegarde rejetée avant toute restauration de scène | Non exécuté en runtime ; validation de type inspectée |

## Résultats de la consolidation P5

- **Implémenté :** retour Échap vers Pause depuis Paramètres en pause ; sérialisation facultative de l'état actif des mécanismes ; restauration sur positions canoniques.
- **Vérifié statiquement :** ancres de code, compatibilité avec l'absence du nouveau champ, contrôle du type dictionnaire et des noms/valeurs booléennes des mécanismes.
- **Non exécuté :** import et analyse GDScript par Godot, tests interactifs G-01 à G-23, essais physiques, export Windows et mesures de FPS/mémoire.
- **CI :** aucun résultat ne doit être interprété comme réussi si GitHub ne fournit aucun workflow run ou statut pour le commit concerné.

Le périmètre P5 est clos côté implémentation. Les scénarios non exécutés sont des preuves de validation matérielle à recueillir, pas des fonctionnalités supplémentaires à développer. Aucune phase P6 n'est prévue.


## Contrôles P6 ajoutés

| ID | Scénario | Résultat attendu | Statut de cette session |
|---|---|---|---|
| G-24 | Depuis l’écran titre, ouvrir Paramètres puis presser Échap | Retour à l’écran titre ; aucune partie n’est démarrée | Non exécuté en runtime ; branche de navigation inspectée |
| G-25 | Activer GRIP_ZONE avec un objet lent, puis lui faire dépasser le seuil sans le sortir de la zone | Le mécanisme se désactive et la porte revient à son état inactif | Non exécuté en runtime ; condition de désactivation inspectée |
| G-26 | Charger une sauvegarde v2 contenant une identité d’objet inattendue, cible mobile manquante, instantané P5 incomplet ou vecteurs hors limites | Sauvegarde rejetée avant toute modification de la scène ; sauvegarde valide de secours préservée | Non exécuté en runtime ; validation statique inspectée |
| G-27 | Déclencher une décharge puis réinitialiser immédiatement l’appareil | Le tween et l’effet temporaire sont annulés sans référence active résiduelle | Non exécuté en runtime ; cycle de vie du tween inspecté |

## Résultats de la consolidation P6

- **Corrections inspectées statiquement :** navigation Échap depuis les Paramètres du titre et de Pause ; désactivation de GRIP_ZONE lorsque la stabilité est perdue ; validation d’identité et bornage des données sauvegardées ; suivi du tween de décharge.
- **Compatibilité :** le format v2 est conservé et active_mechanisms reste facultatif ; G-22 continue de couvrir les sauvegardes v2 antérieures à P5.
- **Tests non exécutés :** G-01 à G-27 n’ont pas été exécutés dans Godot pendant cette intervention. Les vérifications de code ne sont pas assimilées à des résultats runtime.
- **CI :** seuls les runs et statuts réellement retournés par GitHub peuvent être consignés ; aucun statut absent n’est considéré comme une réussite.

P6 est clôturée côté implémentation et publication après vérification du commit distant. Les validations moteur, gameplay, export et performances restent des preuves runtime non exécutées, sans constituer une phase de développement supplémentaire.


## Contrôle P7 — cohérence logique des sauvegardes

| ID | Scénario | Préconditions | Procédure | Résultat attendu | Statut |
|---|---|---|---|---|---|
| G-28 | Progression et historique des mécanismes incohérents | Disposer d'une sauvegarde JSON v2 de test et d'une copie valide de secours | Modifier une copie de test pour combiner un index d'étape avec des mécanismes terminés incompatibles, une séquence finale hors étape 10, ou un mécanisme actif alors qu'il est désactivé par la progression ; tenter Continuer | Le payload incohérent est rejeté avant toute mutation de la scène ; une sauvegarde de secours valide reste chargeable | Non exécuté en runtime ; invariants inspectés statiquement |

## Résultats P7 — audit et correction

- **Audit statique :** six scripts GDScript (`main.gd`, `player_controller.gd`, `property_device.gd`, `physics_object.gd`, `gameplay_mechanism.gd`, `menu_input.gd`), `scenes/main.tscn`, `project.godot`, README, roadmap et scope inspectés.
- **Défaut confirmé :** absence de validation croisée entre l'index de progression et les ensembles `completed_mechanisms` / `final_sequence`, ainsi qu'entre les mécanismes actifs et leur disponibilité selon la progression.
- **Correction :** validation de ces invariants dans `_is_valid_save_payload()`. Le cas transitoire valide de l'activation du troisième mécanisme à l'étape finale est accepté ; le format v2 et la compatibilité des anciennes sauvegardes sont conservés.
- **Contrôles statiques :** références de scripts, scène principale, configuration Compatibility/1280×720, mappings, états des mécanismes et chemins de persistance inspectés.
- **Import/compilation Godot :** non exécutés dans l'environnement de cette intervention, qui ne dispose pas du moteur Godot accessible.
- **Runtime et tests fonctionnels G-01 à G-28 :** non exécutés ici.
- **Performance / matériel cible :** aucun FPS, temps de frame ou usage mémoire mesuré ; l'objectif 30 FPS reste à mesurer sur le PC Intel HD Graphics 4400.
- **CI :** aucun workflow run ni statut de commit ne sera considéré comme réussi en l'absence de résultat GitHub.

P7 est clôturée côté implémentation et publication. Les essais non exécutés restent des validations externes, pas des tâches d'implémentation P7 ouvertes.

# Property Shift — plan de validation P4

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
| Branche et HEAD | Branche `rebuild/property-shift` inspectée ; HEAD de livraison à relever dans GitHub |
| Périmètre du diff P4 | Les changements sont limités à `property_shift/` |
| Arborescence du projet | Scène, configuration, six scripts, README et documents présents |
| Scène principale | `scenes/main.tscn` référence `scripts/main.gd` |
| Préchargements de scripts | Les scripts gameplay référencés existent dans le dossier du projet |
| Configuration | Main scene, Compatibility et 1280 × 720 présents |
| Progression et propriétés | Dix étapes, trois propriétés et trois modes de mécanismes présents dans le code |
| Caméra et focus | Pivot caméra indépendant, rotation souris et notifications de focus présentes |
| Duplication de fonctions | Aucune fonction dupliquée détectée dans `main.gd` |
| Délimiteurs source | Équilibre des parenthèses, crochets et accolades vérifié dans `main.gd` |
| Sauvegarde | Fichier temporaire, vérification après écriture, sauvegarde .bak et récupération statiquement présents |
| CI GitHub | Aucun workflow run ni statut de vérification associé au commit de livraison |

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

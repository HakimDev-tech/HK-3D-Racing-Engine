# Property Shift — périmètre technique et fonctionnel livré

## Objectif

Jeu solo 3D d'expérimentation physique. Le joueur absorbe une propriété d'un objet et la transfère à un autre. Les propriétés influencent réellement les rigid bodies.

## Contraintes

- Godot 4.x Standard, GDScript.
- Renderer Compatibility.
- Windows 10 x64, matériel Intel HD Graphics 4400 ciblé.
- Aucun asset ou service externe obligatoire.
- Budget nul.

## Contrôles

- Flèches : déplacement relatif à l'orientation horizontale de la caméra.
- Souris : caméra indépendante de la rotation du personnage.
- Espace : saut.
- X : absorber ou transférer.
- Z : décharger.
- R : réinitialiser.
- Échap : ouvrir la pause et reprendre la partie depuis le menu.

Le joueur peut pousser les rigid bodies. La force d'interaction est appliquée à partir de la vitesse de déplacement prévue et la masse de l'objet détermine sa réponse.

## Modèle physique

| Propriété | Effet |
|---|---|
| Neutre | Masse 1, friction et restitution standard |
| REBON | Restitution 0,92, friction réduite |
| ADHÉRENCE | Friction maximale, amortissement linéaire et angulaire élevés |
| POIDS | Masse 8, amortissement réduit |

Le changement de propriété remplace les paramètres physiques précédents. Le reset arrête les feedbacks transitoires, remet l'échelle et la propriété initiales, puis restaure position et vélocités.

## Progression

Dix étapes ordonnées :
1. Transférer REBON de BounceCube vers TargetCube.
2. Transférer ADHÉRENCE de GripCube vers BounceCube.
3. Transférer POIDS de HeavyCube vers GripCube.
4. Transférer POIDS de GripCube vers HeavyCube.
5. Placer HeavyCube sur PressurePlate : seuil de masse requis, ouverture de PressureDoor.
6. Transférer REBON de TargetCube vers BounceCube.
7. Déclencher BounceTrigger avec BounceCube en mouvement : impulsion et plateforme temporisée.
8. Transférer ADHÉRENCE de GripReserve vers TargetCube.
9. Stabiliser TargetCube dans GripStabilityZone : vitesse sous le seuil pendant la durée requise, ouverture de GripGate.
10. Réactiver la plaque de pression, le pad de rebond et la zone d'adhérence dans l'épreuve finale pour ouvrir FinalGate.

La validation des étapes de transfert vérifie la source, la cible et la propriété. Les étapes de mécanismes sont validées par les signaux des mécanismes physiques correspondants. Une fois terminée, la progression laisse le laboratoire en mode libre.

## Mécanismes

Le script gameplay_mechanism.gd fournit trois modes :
- PRESSURE : propriété requise et masse minimale, désactivation quand l'objet quitte la zone.
- BOUNCE : propriété requise et vitesse verticale minimale, impulsion vers le haut, désactivation temporisée.
- GRIP_ZONE : propriété requise et vitesse totale inférieure au seuil pendant une durée.

Les mécanismes contrôlent des AnimatableBody3D animés sur le tick physique. Leur activation est synchronisée avec la progression. En mode libre, tous restent activables.

## Reset

Restaure :
- noyau et appareil ;
- effets énergétiques temporaires ;
- objets : position, rotation, vitesses, échelle, feedback et propriétés ;
- mécanismes et cibles mobiles ;
- progression ;
- position, vitesse et orientation du joueur/caméra.

## Vérifications

La revue statique vérifie les références de scripts, les noms d'étapes, les connexions de signaux et l'absence de références à l'ancien tableau de défis. Aucun test de moteur n'a pu être lancé dans l'environnement d'édition de cette session. Le lancement Godot, la validation GDScript au runtime, les collisions réelles et la mesure FPS restent non vérifiés ; aucune affirmation de test runtime n'est faite.


## Interface, paramètres et sauvegarde P2

- Écran titre avec nouvelle partie, continuer, paramètres et quitter.
- Menu pause accessible avec Échap ; la simulation est réellement suspendue pendant l’affichage.
- Paramètres persistants : volume général, sensibilité souris et inversion verticale.
- Sauvegarde locale versionnée dans `user://property_shift_save.json` : progression, propriétés, transformations et vitesses des objets, état de séquence finale et positions des cibles mobiles.
- Les préférences sont stockées dans `user://property_shift_settings.cfg`.
- `scripts/menu_input.gd` assure la gestion de la touche Échap même lorsque le SceneTree est en pause.
- La sauvegarde est refusée lorsque le noyau transporte une propriété : cela évite de perdre la référence à l’objet source neutralisé et de restaurer un état incohérent.
- La sauvegarde est actualisée après chaque étape validée et peut être déclenchée depuis le menu pause.
- Le format de sauvegarde est versionné ; une version inconnue ou un fichier invalide n'est pas chargé.
- Les contrôles de déplacement restent les flèches, la caméra reste indépendante, X absorbe/transfère, Z décharge et Échap ouvre la pause.


## Finition P3

### Direction artistique et environnement
- Architecture du laboratoire enrichie par une dalle de plafond, des nervures, une trame de circulation au sol, des panneaux muraux et un portail de sortie.
- Marquages orange, vert et violet pour identifier les trois zones expérimentales.
- Géométrie et matériaux procéduraux légers ; aucune texture ou ressource externe requise.

### Audio et feedback
- Sons procéduraux distincts pour transfert, décharge, mécanismes et actions de menu, en complément des sons d'absorption, de réussite et d'erreur.
- Volume global conservé via le bus Master.

### Paramètres graphiques
- LOW : désactive le glow et réduit l'énergie de la lumière principale.
- MEDIUM : glow modéré.
- HIGH : glow renforcé.
- Le profil est appliqué immédiatement et persisté dans la configuration locale.

### Robustesse
- Les contrôles HUD purement informatifs ignorent les événements souris.
- La perte de focus libère le curseur ; le retour au focus le recapture uniquement si la simulation n'est pas en pause.
- Le chargement prévalide le format, le nombre et l'identité des objets, les propriétés, les mécanismes, les cibles mobiles et les vecteurs finis avant toute restauration.
- Une sauvegarde invalide est rejetée sans réinitialiser ni modifier l'état courant.


## Fiabilité de sauvegarde — consolidation P4

- Les données sont écrites dans `user://property_shift_save.json.tmp` avant toute promotion vers le fichier principal.
- L'écriture est contrôlée, le fichier temporaire est promu, puis le résultat est relu et validé avant d'annoncer le succès.
- La précédente sauvegarde principale valide est conservée dans `user://property_shift_save.json.bak`.
- Si la sauvegarde principale est absente ou invalide, le chargement tente la copie de secours sans réinitialiser la scène avant validation complète.
- Le bouton Continuer n'est activé que si au moins une sauvegarde principale ou de secours passe la validation du format.
- Une sauvegarde principale invalide n'écrase pas une copie de secours valide lors d'une nouvelle écriture.


## Consolidation finale P5

La portée fonctionnelle demeure inchangée : dix étapes, mode expérimentation, trois propriétés, trois mécanismes, appareil de transfert, menus, paramètres et sauvegarde locale.

Corrections de robustesse intégrées :

- La touche Échap depuis le menu Paramètres ouvert en pause revient au menu Pause ; elle ne reprend plus le jeu de façon inattendue.
- Les sauvegardes nouvellement écrites conservent un instantané booléen de l'état actif des mécanismes PRESSURE, BOUNCE et GRIP_ZONE.
- À la reprise d'une sauvegarde P5, les mécanismes sont restaurés à leur position canonique active ou inactive, ce qui évite de conserver un état visuel intermédiaire d'une animation interrompue.
- Le champ d'état des mécanismes reste facultatif lors de la lecture pour préserver la compatibilité avec les sauvegardes version 2 déjà créées. Le numéro de version reste 2 ; aucune migration destructive n'est effectuée.

Cette consolidation ne change ni les contrôles, ni les paramètres physiques des propriétés, ni les conditions de progression. Les tests moteur, les tests gameplay, l'export Windows et les mesures de performance restent des validations externes à exécuter dans Godot sur le PC cible ; ils ne sont pas assimilés à des défauts d'implémentation statiquement vérifiables.


## Durcissement final P6

P6 conserve les fonctionnalités et les contrôles existants. Les corrections sont limitées à des incohérences démontrables :

- Échap depuis Paramètres retourne au bon contexte d’origine, que les paramètres aient été ouverts depuis l’écran titre ou depuis Pause.
- Le mécanisme GRIP_ZONE perd son activation dès qu’aucun objet admissible n’est encore sous le seuil de vitesse, même si un objet adhérent reste dans le volume en mouvement.
- La validation de sauvegarde v2 exige les cinq objets expérimentaux attendus, les quatre cibles mobiles et, si le champ P5 est présent, les trois états de mécanismes ; elle refuse les identités substituées et applique des bornes plausibles aux positions, rotations et vitesses du joueur, des objets et des cibles mobiles. Les données non finies et hors limites sont rejetées avant la mutation de la scène.
- Les tweens de l’effet de décharge sont enregistrés dans le cycle de vie des effets de l’appareil et sont annulés lors d’un reset.

Aucune nouvelle propriété, étape, commande, dépendance ou fonctionnalité hors scope n’est introduite. Le schéma v2 reste inchangé ; le champ active_mechanisms reste facultatif pour les anciennes sauvegardes.

La clôture P6 est une clôture d’implémentation et de publication, pas une certification runtime. L’import/compilation Godot, les interactions physiques en jeu, les tests de sauvegarde sur disque, l’export Windows et les performances sur Intel HD Graphics 4400 ne sont pas validés tant qu’ils n’ont pas été exécutés sur la machine concernée.


## Clôture P7

P7 est la dernière phase d'implémentation du périmètre actuel. Elle conserve les dix étapes, les trois propriétés, les trois mécanismes, les contrôles de référence, le renderer Compatibility et le format de sauvegarde v2. La validation des sauvegardes a été complétée par des invariants croisés entre progression, historique des mécanismes et séquence finale. Le champ facultatif `active_mechanisms` et les anciennes sauvegardes v2 restent pris en charge.

Aucune nouvelle dépendance, propriété, étape ou mécanique n'a été introduite. La revue statique et la publication sont consignées dans `docs/TEST_PLAN.md`. Les validations Godot/runtime, export et performance restent non exécutées dans l'environnement de cette intervention ; elles ne sont pas présentées comme des défauts d'implémentation ni comme des tests réussis.

# GreenCooling

> Jeu de gestion écologique pour mobile (Godot 4, GDScript) : reverdir le Sahara, boucler le cycle du phosphore et faire coopérer deux camps que tout oppose.

*Prototype v0.2, jouable de bout en bout. Les graphismes sont dessinés par le code ; les deux musiques sont générées par synthèse.*

## Le concept

**GreenCooling** s'appuie sur l'idée du « refroidissement vert » : un sol nu renvoie la lumière et entretient la sécheresse (rétroaction étudiée par Jule Charney en 1975), alors qu'un territoire reverdi relance la vapeur d'eau, la pluie et la fertilité. Le jeu place le joueur dans un futur alternatif où l'on évite les guerres de pénurie de phosphore grâce au **développement agro-écologique du Sahara** et de l'Europe.

Deux camps jouables, une seule planète :

| Camp | Logique | Objectif |
|---|---|---|
| **Tropicaux** | croissance verte, nouveaux territoires de compensation carbone et phosphore | régénérer les terres dégradées, boucler le phosphore (toilettes sèches, compost), atteindre les stades de Charney et la pompe biotique |
| **Septentrionaux** | sobriété, temps libre, souveraineté industrielle | baisser les émissions, rendre la sobriété désirable (vélomobile, culture, vrac, réparabilité) |

**Le cœur du jeu est la coopération.** Beaucoup de tâches exigent un *levier* que seul le camp adverse peut fournir : sans réduction de la pêche côtière, les arganiers n'ont pas assez d'oiseaux marins pour ramener le phosphore de la mer ; sans transfert de compétences, la centrale solaire tombe en panne. On gagne quand les deux camps atteignent leurs objectifs. Les cinq jauges (impôts, ordre public, rébellion, risque de guerre mondiale, capitaux) rappellent qu'une mauvaise décision peut tout faire basculer.

**Chaque échec enseigne.** Quand un chantier échoue, le jeu explique pourquoi (« Vos palmiers dattiers sont morts : il fallait créer un couloir de pompe biotique »). Les réussites débloquent des **notes de découverte** tirées d'une frise du climat et de l'écologie, de 1824 à 2023.

## Ce qui est jouable

- Écran titre avec trois boutons de difficulté **Facile / Moyen / Difficile**, puis choix du camp, du mode (**Libre** : on peut changer de camp en cours de partie et l'IA prend le relais ; **Fixe**) et des indices débutant. La difficulté règle surtout la fréquence et la gravité des événements aléatoires (Facile : 22 % par tour et gravité 1 ; Moyen : 40 % ; Difficile : 62 % et gravité jusqu'à 3). L'arrêt du Gulf Stream n'arrive qu'en Difficile.
- Carte stylisée (Sahara ou Europe) avec 8 territoires octogonaux. Couleur : **rose** = en gestion, **bleu** = stade de Charney atteint, teinte **claire/sombre** = économie, **vert/gris** = qualité des sols.
- Colonne défilante de 10 bots (Maître des Puits, Jardinier des Dunes, Bulldozer Doux, Chef Compost, Bâtisseur Solaire, Diplomate des Sables, Brigade Grenades Vertes, Berger des Arganiers, École du Vent, Vélomobile Factory) ; un appui ouvre la fiche du bot et ses leviers d'action. Les 10 bots sont affichés à égalité, sans mise en avant, dans les deux camps.
- Popup de territoire : valeur Carbon-Hydrix (Tropicaux) ou culturelle (Septentrionaux), vue du relief, 3 emplacements de tâches avec barres de progression, coût en Carbon-Hydrix, moyens techniques mobilisés, durée, ordre d'achèvement et dépendance au camp adverse.
- Bouton **Tour suivant** : avancement des tâches, économie, événements aléatoires classés par gravité selon le niveau du joueur (sécheresse, El Niño, ouragan, incendie, pandémie, conflit sur les ressources fossiles ; positifs : tour d'Europe en vélomobile, baisse des émissions de CO2, mousson), dérive des jauges.
- Bouton **ALERTS** : scénario GIEC suivi (SSP), liste d'alertes colorées, calque de carte en couleurs d'alerte ; un appui sur un territoire affiche un conseil de 3 lignes pendant 3 s ; retour à la carte principale en touchant hors des territoires ou après 5 s d'inactivité.
- Fin : retraite au paradis retrouvé (« Vous voyez, ici avant c'était un désert… ») ou game over si la rébellion ou le risque de guerre atteint 100.

- **Moyens techniques de chantier** : chaque tâche mobilise des moyens adaptés à son camp (foreuses, camions citernes, engins de terrassement, équipes de chantier, pépinières, drones de semis, lanceurs de grenades de graines, ateliers de compostage côté Tropicaux ; robots, ateliers de réparation, camions logistiques, ateliers de vélomobiles, studios numériques, équipes culturelles côté Septentrionaux). Ils sont occupés tant que la tâche tourne ou reste en échec, puis libérés. Listes et stocks : `data/means.json`, besoins par tâche : champ `means` de `data/tasks.json`.
- **Options** (écran titre et en cours de partie) : Enregistrer / Charger la partie (un emplacement, fichier JSON dans `user://`), Musique activée/coupée, retour au menu principal.
- **Musique de fond légère** pendant la partie : harpe celtique pour les Septentrionaux, flûte celtique pour les Tropicaux ; elle change avec le camp.

## Musique

Les deux morceaux (`assets/music/harpe_septentrionaux.wav`, `assets/music/flute_tropicaux.wav`, mono 22 050 Hz, environ 36 à 40 s, bouclés par `AudioStreamPlayer`) sont **générés par synthèse procédurale** avec `tools/generate_music.py` (Python + NumPy) : cordes pincées Karplus-Strong en arpèges de ré dorien pour la harpe, sinusoïdes + souffle et vibrato sur un air en 6/8 pour la flûte. Aucun enregistrement ni asset externe, aucune attribution tierce.

## Lancer le jeu

1. Installer [Godot 4.3+](https://godotengine.org/download) (version standard, pas .NET).
2. Ouvrir le dossier avec Godot (« Importer » -> `project.godot`), puis F5. Ou en ligne de commande : `godot --path .`
3. Vérifications automatiques sans interface :
   ```
   godot --headless --path . --import
   godot --headless --path . --script res://tests/smoke_ui.gd   # écrans et interactions
   godot --headless --path . --script res://tests/simulate.gd   # 200 parties simulées
   ```

## Exporter pour Android

Le préréglage `export_presets.cfg` (Android, arm64-v8a, min SDK 24, target SDK 34, compilation Gradle, portrait) est fourni sans aucun secret de signature. Cible de référence : Xiaomi Redmi Note 9S (Android 10/11, Snapdragon 720G, écran 1080x2400 en 20:9). Le rendu est en `gl_compatibility` (bureau et mobile), l'orientation portrait, l'étirement `canvas_items` avec l'aspect `expand` : sur un écran 20:9, la zone de jeu s'allonge sans couper l'interface. Pour produire un APK :

1. Installer le JDK 17 et le SDK Android, puis les renseigner dans *Éditeur -> Paramètres de l'éditeur -> Export -> Android*.
2. Installer les *modèles d'export* de Godot (*Éditeur -> Gérer les modèles d'export*).
3. *Projet -> Exporter...* : le préréglage Android est déjà présent ; choisir ou créer un keystore de débogage, puis exporter l'APK. L'orientation portrait (720x1280) et le mode d'étirement sont réglés dans `project.godot`.

## Structure du projet

```
project.godot
scenes/main.tscn          scène unique ; les écrans sont construits en code
scripts/
  game_state.gd           logique pure du jeu (tâches, tour, événements, jauges, alertes)
  data_store.gd           chargement des JSON
  main.gd                 enchaînement des écrans
  title_screen.gd  setup_screen.gd  game_screen.gd  end_screen.gd
  map_view.gd             carte et plots octogonaux
  plot_popup.gd  plot_landscape.gd  modal_panel.gd  bot_icon.gd  ui.gd
data/                     tout le contenu est ici, facile à étendre
  bots.json  tasks.json  events.json  lessons.json  notes.json  plots.json  tips.json
  means.json  difficulty.json
assets/music/             musiques générées (WAV)
tools/generate_music.py   générateur des musiques
export_presets.cfg        préréglage d'export Android
tests/                    simulation et test de fumée en headless
```

## Étendre le jeu

Le contenu est piloté par les données : pour ajouter un bot, une tâche ou un événement, il suffit d'éditer le JSON correspondant dans `data/`.

- **Tâche** : `cost` (Carbon-Hydrix), `means` (moyens techniques mobilisés), `duration` (tours), `order` (1 à 3), `prereq` (tâche à terminer avant sur le même territoire), `requires` (levier du camp adverse), `gives` (levier fourni), `effects`, `gauges`, `lessons` (leçon affichée selon la cause de l'échec : `prereq`, `lever`, `coastal`).
- **Événement** : `kind` (negatif / positif), `faction`, `min_level`, `hard_only`, `effects`.

## Feuille de route

- **V1 Android** (ce prototype, v0.2) : boucle de jeu, deux camps, ALERTS, leçons d'échec, notes de découverte, trois difficultés, moyens techniques, sauvegarde, musiques générées.
- **V1.x** : plusieurs emplacements de sauvegarde, événements diplomatiques en QCM, transferts de fonds, unités propres à chaque bot, vidéos courtes de fin, carte détaillée par photogrammétrie, classement par grade.
- **V2** : carte du monde, héros avec métiers et carrière (fin à la retraite avec les petits-enfants).
- **PC et console** : version immersive, puis métavers d'apprentissage de l'écologie.

Note : les valeurs du jeu sont des **ordres de grandeur de gameplay**, pas des projections scientifiques. Les notes de découverte reposent sur des jalons historiques à revérifier avant diffusion publique.

## Licence

MIT, voir [LICENSE](LICENSE). Auteur : zayangrtxu.

---

## English summary

**GreenCooling** is a small portrait mobile management game built with Godot 4 (GDScript, no external assets). Two playable factions share one planet: the **Tropicals** green the Sahara and close the phosphorus loop (dry toilets, compost, biotic-pump water corridors), while the **Northerners** pursue sobriety (free time, repairable devices, bulk shopping, velomobiles, culture). Many tasks need a lever only the opposing faction can provide, so the game is won through cooperation, while five gauges (taxes, public order, rebellion, world-war risk, capital) can end it. Every failure teaches a lesson, and successes unlock discovery cards from a 1824-2023 climate and ecology timeline. Modes: Libre (switch faction mid-game, AI takes over the other) and Fixe. Three difficulty levels (Facile / Moyen / Difficile) change mainly how often and how hard random events hit. Tasks mobilise technical site means (drills, water trucks, earthmoving machines, nurseries, seeding drones, robots, repair workshops...) that stay busy while a task runs. A save/load option and a music on/off switch are available from the title screen and during play; light procedurally generated background music plays during the game (Celtic harp for the Northerners, Celtic flute for the Tropicals). An ALERTS overlay shows the followed IPCC scenario (SSP) and a colour-coded critical-threshold layer.

**Run**: open the folder with Godot 4.3+ and press F5 (or `godot --path .`). **Export**: install the Android SDK, JDK 17 and export templates, then use *Project -> Export -> Android*. **Roadmap**: Android V1 (this prototype), then diplomacy quizzes and detailed maps, V2 world map and hero careers, then PC/console and an educational metaverse. Licensed under MIT.

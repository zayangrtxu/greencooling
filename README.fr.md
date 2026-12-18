# GreenCooling

*English version: [README.md](README.md)*

**[Jouer dans le navigateur](https://zayangrtxu.github.io/greencooling/)** · **[Télécharger l'APK Android (v0.6)](https://github.com/zayangrtxu/greencooling/releases/tag/v0.6)**

**v0.5** : Moteur temps réel continu (10 min réelles = 1 jour en jeu, horloge discrète soleil/lune en haut à droite, bouton « Tour suivant » supprimé, IA temps réel avec délai et coefficient d'erreur) ; 10 jauges par camp (5 stratégiques + 5 économiques/sociales) et panneau adverse rouge affichant les 5 marqueurs stratégiques du camp opposé ; cartes imbriquées en 3 couches (8 octogones primaires → 5 secondaires → 5 terminaux avec topographie, agronomie, pédologie, biotope, hydrologie, puits de pétrole et chars hostiles) + calque ALERTES de 5 s sur les 3 couches ; 10 personnages RG (RoleGame) distincts par camp avec ascenseur fonctionnel ; 100 tâches en 10 catégories texturées (ski sur dune, puits de pétrole, tâches non-écologiques rentables, camions militaires et avions de chasse, échanges CHX ↔ Consumerix CSX) ; file d'attente défilante avec confirmation rouge/verte, dissolution et réutilisation permanente des tâches ; animations migratoires avec transfert de capitaux ; info-bulle singe en mode Facile ; illustrations des deux territoires et radiance solaire à l'écran titre ; traductions françaises complètes sans résidus ; APK signé (arm64-v8a) et version Web.



> Jeu de gestion et de stratégie écologique pour **Android** (Godot 4.3, GDScript) : reverdir le Sahara par l'agro-écologie, boucler le cycle du phosphore face à la crise du phosphore (#phosphoruscrisis) et faire coopérer deux camps que tout oppose. La version Android sert de point de départ (starter) à de futures versions PC et console, plus immersives.

*Prototype v0.2, jouable de bout en bout. Les graphismes sont dessinés par le code ; les deux musiques sont générées par synthèse.*

## Le concept

**GreenCooling** s'appuie sur l'idée du « refroidissement vert » : un sol nu renvoie la lumière et entretient la sécheresse (rétroaction étudiée par Jule Charney en 1975), alors qu'un territoire reverdi relance la vapeur d'eau, la pluie et la fertilité. Le jeu place le joueur dans un futur alternatif où l'on évite les guerres de pénurie de phosphore grâce au **développement agro-écologique du Sahara** et de l'Europe.

C'est un jeu **pédagogique** : il fait apprendre l'écologie par des mises en situation et des paramètres scientifiques simplifiés, face à des menaces climatiques, agricoles, financières et de conflit.

Deux camps jouables, une seule planète :

| Camp | Logique | Objectif |
|---|---|---|
| **Septentrionaux** (Europe) | sobriété, temps libre, souveraineté industrielle | baisser les émissions, rendre la sobriété désirable (vélomobile, culture, vrac, réparabilité) |
| **Tropicaux** (Sahara) | croissance verte, nouveaux territoires de compensation carbone et phosphore | régénérer les terres dégradées, boucler le phosphore (toilettes sèches, compost), atteindre les stades de Charney et la pompe biotique |

La monnaie du jeu s'appelle **Carbon-Hydrix**.

**Le cœur du jeu est la coopération.** Beaucoup de tâches exigent un *levier* que seul le camp adverse peut fournir : sans réduction de la pêche côtière, les arganiers n'ont pas assez d'oiseaux marins pour ramener le phosphore de la mer ; sans transfert de compétences, la centrale solaire tombe en panne. On gagne quand les deux camps atteignent leurs objectifs face au climat et au camp adverse. Les cinq jauges (impôts, ordre public, rébellion, risque de guerre mondiale, capitaux) rappellent qu'une mauvaise décision peut tout faire basculer.

**Chaque échec enseigne.** Quand un chantier échoue, le jeu explique pourquoi (« Vos palmiers dattiers sont morts : il fallait créer un couloir de pompe biotique »). Les réussites débloquent des **notes de découverte** tirées d'une frise du climat et de l'écologie, de 1824 à 2022.

## État actuel : la v0.6

- **Cinématiques vectorielles en boucle & fins ≤ 20 s :** dessins vectoriels animés sur l'écran d'accueil (reverdissement agro-écologique du Sahara et transition culturelle/sobriété au Nord) et pour les deux fins (Félicitations et GAME OVER, avec Revoir/Passer).
- **Arbres de dépendances par faction & guidage Facile :** trame causale optimisée pour Tropicaux (Éco-campement de chantier en prérequis) et Septentrionaux, surbrillance rouge de blocage (info-bulle du prérequis manquant en Facile) et surbrillance prioritaire en mode Facile.
- **Cartographie géographique 3 couches & petits logos rangés :** côtes continentales et méridionales, aperçu des couches inférieures dans les plots primaires, zoom Région → Ville/Géo-parcellaire → Quartier/Zone atmosphérique, tâche « Construire un port » (Commercial) avec logo port côtier, logos uniformes pour tous les aménagements finalisés et info-bulles de migration (cause + conséquence en Facile).
- **Barres de vie des bâtiments & calque ALERTES temps réel :** chaque bâtiment possède une barre de vie (0–100 %) impactée par les rébellions civiles (faible) ou attaques militaires (forte) avec réparation ; le bouton ALERTES active directement le calque temps réel des jauges de vie et marqueurs sur la carte (sans pop-up).
- **Ergonomie, glisser/défiler tactile & traductions globales en 6 langues :** noms propres sans préfixe RG, barre d'horloge horizontale, défilement tactile fluide, renommages « Caravane de scolarisation nomade » et « Bivouac nocturne d'astronomie », et traduction complète des termes scientifiques et notes de découvertes (FR, EN, IT, JA, PT, ES).

## Historique : la v0.2

### Nouveautés de la v0.2

- **Aucun personnage mis en avant.** Les 10 bots du jeu (Maître des Puits, Jardinier des Dunes, Bulldozer Doux, Chef Compost, Bâtisseur Solaire, Diplomate des Sables, Brigade Grenades Vertes, Berger des Arganiers, École du Vent, Vélomobile Factory) apparaissent à égalité dans la colonne défilante de gauche, dans les deux camps.
- **Des moyens techniques de chantier variés.** 16 moyens sont définis dans `data/means.json`, chacun avec un stock :
  - côté Tropicaux : foreuses, camions-citernes, engins de terrassement, équipes de chantier, pépinières, drones de semis, lanceurs de grenades de graines, ateliers de compostage ;
  - côté Septentrionaux : engins de terrassement, équipes de chantier, robots, ateliers de réparation, camions logistiques, ateliers de vélomobiles, studios numériques, équipes culturelles.

  Une tâche ne peut démarrer que si les moyens dont elle a besoin (champ `means` de `data/tasks.json`) sont libres. Ils restent occupés tant que la tâche tourne ou reste en échec, puis sont libérés. La pelleteuse n'était qu'un exemple : le jeu montre toute la gamme des interventions de chantier.
- **Trois niveaux de difficulté sur l'écran titre : Facile / Moyen / Difficile.** Ils règlent surtout la fréquence et la gravité des événements aléatoires :

  | Niveau | Chance d'événement par tour | Gravité maximale |
  |---|---|---|
  | Facile | 22 % | 1 |
  | Moyen | 40 % | 2 |
  | Difficile | 62 % | 3 |

  L'arrêt du Gulf Stream n'arrive qu'en Difficile.
- **Bouton Options** sur l'écran titre et en cours de partie : Enregistrer / Charger la partie (un emplacement, fichier JSON dans `user://`), Musique activée/coupée, retour au menu principal.
- **Musique de fond légère** pendant la partie : **harpe celtique pour les Septentrionaux, flûte celtique pour les Tropicaux**. Elle change avec le camp. Les deux morceaux (`assets/music/harpe_septentrionaux.wav`, `assets/music/flute_tropicaux.wav`, mono 22 050 Hz, environ 36 à 40 s, bouclés) sont **générés par synthèse procédurale** avec `tools/generate_music.py` (Python + NumPy) : cordes pincées Karplus-Strong en arpèges de ré dorien pour la harpe, sinusoïdes + souffle et vibrato sur un air en 6/8 pour la flûte. Aucun enregistrement ni asset externe, aucune attribution tierce.
- **Réglages pour un téléphone d'entrée/milieu de gamme Android**, avec pour référence un Xiaomi Redmi Note 9S (écran 1080x2400 en 20:9) :
  - rendu `gl_compatibility` (bureau et mobile), sobre en ressources ;
  - orientation portrait, étirement `canvas_items` avec l'aspect `expand` : sur un écran 20:9, la zone de jeu s'allonge sans couper l'interface ;
  - grandes zones tactiles ;
  - `export_presets.cfg` : Android, arm64-v8a, min SDK 24, target SDK 34, compilation Gradle, portrait, **sans aucun secret de signature**.

### Base héritée de la v0.1

- Écran titre, puis choix du camp, du mode (**Libre** : on peut changer de camp en cours de partie et l'autre camp est géré automatiquement ; **Fixe**) et des indices débutant.
- Carte stylisée (Sahara ou Europe) avec **2 × 8 territoires octogonaux** (plots). Couleur : **rose** = en gestion, **bleu** = stade de Charney atteint, teinte **claire/sombre** = économie, **vert/gris** = qualité des sols.
- Colonne défilante des 10 bots ; un appui ouvre la fiche du bot et ses leviers d'action.
- Popup de territoire : valeur Carbon-Hydrix (Tropicaux) ou culturelle (Septentrionaux), vue du relief, 3 emplacements de tâches avec barres de progression, coût en Carbon-Hydrix, moyens techniques mobilisés, durée, ordre d'achèvement et dépendance au camp adverse.
- Bouton **Tour suivant** : avancement des tâches, économie, événements aléatoires (sécheresse, El Niño, ouragan, incendie, pandémie, conflit sur les ressources fossiles ; positifs : tour d'Europe en vélomobile, baisse des émissions de CO2, mousson), dérive des jauges.
- Bouton **ALERTS** : scénario GIEC suivi (SSP), liste d'alertes colorées, calque de carte en couleurs d'alerte ; un appui sur un territoire affiche un conseil de 3 lignes pendant 3 s ; retour à la carte principale en touchant hors des territoires ou après 5 s d'inactivité.
- **Leçons d'échec** après chaque tâche perdue.
- Fin : **retraite** au paradis retrouvé (« Vous voyez, ici avant c'était un désert… ») ou **game over** si la rébellion ou le risque de guerre atteint 100.

### Limites connues

- **L'APK installable n'est pas encore généré** : le jeu se lance dans Godot, sur ordinateur.
- **La musique n'a pas encore été écoutée** ; les tests sont automatiques et sans interface.
- **L'équilibrage reste approximatif.** Sur 200 parties simulées automatiquement : 67 victoires, 38 défaites, 95 parties indécises.
- **Pas encore implémentés** : la diplomatie en questions à choix multiples, les transferts de fonds, les unités propres à chaque bot, la carte détaillée d'un territoire par photogrammétrie.

## Synthèse du cahier des charges

### Intention

- Un jeu **Android simple**, point de départ d'un projet **PC et console** plus immersif, puis d'un **métavers d'apprentissage de l'écologie** dans une réalité alternative : une autre façon d'aborder la gestion du climat, des finances et de l'agriculture.
- **Apprendre l'écologie** pour répondre aux menaces planétaires, agricoles, financières et de conflit.
- Imaginer un **futur sans guerres de pénurie de phosphore**, grâce au développement agro-écologique du Sahara et de l'Europe, étendu au monde entier dans la version 2.
- Le joueur incarne un **héros** qui a un métier et mène une carrière jusqu'à la **retraite**.
- Moteur : **Godot**. Monnaie : **Carbon-Hydrix**.

### Lignes fondatrices

- Deux menaces liées : la désertification et l'épuisement de la roche phosphatée (pénurie projetée vers 2045, #phosphoruscrisis : c'est une **projection**, pas un fait historique).
- Côté climat, activer l'effet de Charney (« Green Cooling ») : le couvert végétal fait baisser l'albédo et transforme la chaleur en évapotranspiration, ce qui peut relancer la pluie.
- Côté sols, boucler le phosphore et l'azote dans des villages autonomes : **toilettes sèches**, compost thermophile (monté à 80 °C), légumineuses, mycorhizes.
- Deux trames : **urgence d'abord** (pas de luxe, « la prise en compte de l'urgence nourrit l'espoir »), puis **confort après la crise** (« le luxe nourrit le confort et le bien-être »).
- Construction en **briques de verre**, sans prototype dédié.
- Eau : ni désalinisation ni condensation par puits canadien au cœur du Sahara ; forage, citernes et, sur le long terme, pompes biotiques.
- Ligne **pacifiste** : un rôle militaire limité à l'arrêt d'urgence économique, à la logistique d'approvisionnement et au maintien de l'ordre. Les « **grenades de reforestation** » sont des **boules de graines larguées par voie aérienne**, rien d'autre.
- Rigueur et respect : faits sourcés séparés des projections, aucun stéréotype d'origine ou de religion, aucune polémique coloniale.

### Boucle de jeu

Un tour représente une année, de 2027 à 2045, l'échéance de la pénurie projetée. Chaque tour : lire les attentes du camp adverse → choisir un territoire → assigner des tâches dans le bon ordre → résolution (réussite, ou échec expliqué) → conséquences (jauges, événements) → diplomatie et finances → tour suivant. On ne gagne qu'en coopérant.

### Les deux factions et leurs leviers

- **Septentrionaux** (carte Europe, valeur culturelle) : baisser le CO2 et rendre désirable la sobriété matérielle et énergétique. Leviers : moins de références produits, temps de travail libéré, sobriété énergétique, fusion, robots ; **modularité** des appareils électroniques ; **réparabilité** amateur ; **confort** ; réseau de vente en **vrac** et emballages réutilisables ; **transfert des déchets non recyclables vers les camps de reforestation** du Sahara (chauffage par incinérateur) ; **écoles à distance** ; **campings organisés** ; **culture et talents** ; **sites de production de vélomobiles** ; réduction de la pêche côtière (levier demandé par les Tropicaux pour les arganiers).
- **Tropicaux** (carte Sahara, valeur Carbon-Hydrix) : régénérer les terres dégradées et créer des aires agro-écologiques de compensation phosphore avant 2045. Leviers : **eau** (forages, citernes, pompes biotiques) ; **terrassement** (banquettes, diguettes, mailles) ; **pépinières** (tubes libres, espèces tolérantes au sel) ; **compost** ; **boules de graines larguées par voie aérienne** ; **palmiers dattiers** (dont bioéthanol) ; **arganiers** et pâturage arboricole contrôlé ; **céréales et légumineuses** ; **toilettes sèches** pour récupérer le phosphore.
- Chaque levier a un coût, des effets et une attente en retour de l'autre camp.

### Les bots comme leviers de coopération

Chaque bot a un onglet, une icône dans la colonne défilante de gauche, un problème central, des leviers offerts au camp adverse et, à terme, ses propres unités. Aucun bot n'est mis en avant.

### Territoires, tâches et conséquences

- La carte (Sahara ou Europe) est découpée en **territoires octogonaux**. Un appui ouvre un **popup** : valeur Carbon-Hydrix ou culturelle, conseils débutant, et une file d'**emplacements de tâches**.
- Plusieurs tâches peuvent tourner en parallèle mais doivent **finir dans l'ordre** (ex. forage et maille, haie d'acacias, toilettes sèches, puis plantation). Le coût suit l'ampleur de la tâche.
- Une tâche est perdue si elle ne fournit pas ce qu'attend le camp adverse, ou si elle gêne les chantiers du joueur.
- Jauges de conséquences : impôts, ordre public, rébellion, risque de guerre mondiale, capitaux. Si la rébellion, un conflit civil ou le risque de guerre mondiale atteint le seuil critique, la partie est perdue pour les deux camps.

### Carte, calques et ALERTS

- Calque principal : **rose** (territoire en gestion) et **bleu** (stades de Charney atteints, pompes biotiques, hydrologie régulière). Teintes optionnelles : économie (clair = développée, sombre = faible) et sol (gris = qualité faible, vert = élevée).
- **Calque d'alerte** : mêmes territoires, couleurs selon les seuils critiques non atteints.
- Bouton **ALERTS** : scénario GIEC suivi (SSP) et liste de problèmes climatiques ou culturels codés par couleur. Un appui sur un territoire affiche pendant **3 secondes** un conseil de 3 lignes, fondé sur des études réelles mais qui ne donne jamais la réponse exacte. Retour à la carte en touchant hors des territoires ou après **5 secondes** sans toucher.
- Vue détaillée prévue : relief par photogrammétrie, oueds, points d'eau ; côté Septentrionaux, espaces publics (routes, parkings, forêts, parcelles agricoles) à réaménager par questions à choix multiples.

### Modes, difficulté et événements

- Modes **Libre** (on change de camp en cours de partie, l'autre camp est géré automatiquement) et **Fixe**.
- Difficulté **Facile / Moyen / Difficile**, qui règle la fréquence et la gravité des événements.
- Événements climatiques classés par gravité : sécheresses, inondations, incendies, El Niño et La Niña, ouragans cycliques, pandémies, conflits commerciaux ; **arrêt du Gulf Stream en mode difficile seulement**.
- Événements positifs : **tour d'Europe en vélomobile**, **baisse des émissions de CO2**, mousson généreuse.

### Diplomatie, finances, grades

- **Diplomatie** en questions à choix multiples : choisir le bon arrangement entre décideurs, selon les règles du projet (par exemple, la formation avant le transfert de compétences).
- **Finances** : transferts de fonds dont le montant dépend des gains du projet et du préjudice estimé.
- Score, **grades**, conseils débutant.

### Apprendre par l'échec

Tout échec explique pourquoi, après coup : la cause et ce qu'il fallait faire, avec une note de découverte débloquée. Avant l'action, les indices restent empiriques et ne donnent jamais la réponse. Prévus : bouton « Réessayer avec un indice » et récompenses partielles.

### Héros, métiers et carrière

- Sur mobile : un profil (nom libre, faction, métier choisi au départ), un badge et un niveau.
- Six métiers mobiles : pépiniériste, hydrologue, terrassier, composteur, bâtisseur solaire, diplomate.
- Carrière : apprenti, technicien, chef d'équipe, chef de chantier, retraité.
- Fin à la **retraite** : si les objectifs croisés sont atteints sans rébellion ni guerre, le grand-parent et ses petits-enfants regardent le paysage reverdi : « Vous voyez, ici avant c'était un désert, et voyez le paradis que c'est devenu ! Il faut le protéger. » Sinon, écran de partie perdue avec la liste des leçons.

### Notes de découverte

Petites cartes débloquées par une action réussie ou un échec expliqué, rangées dans un carnet, tirées d'une **frise des découvertes du climat et de l'écologie de 1800 à 2022** (24 jalons, de Fourier en 1824 à Kunming-Montréal en 2022, dont Cordell et al. sur le phosphore en 2009). La frise navigable complète est réservée à PC et console.

### Légèreté sur Android

Le jeu doit rester léger et compatible avec des téléphones Android courants : contenu en fichiers JSON, graphismes dessinés par le code, musiques courtes.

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

Le préréglage `export_presets.cfg` (Android, arm64-v8a, min SDK 24, target SDK 34, compilation Gradle, portrait) est fourni sans aucun secret de signature. Pour produire un APK :

1. Installer le JDK 17 et le SDK Android, puis les renseigner dans *Éditeur -> Paramètres de l'éditeur -> Export -> Android*.
2. Installer les *modèles d'export* de Godot (*Éditeur -> Gérer les modèles d'export*).
3. *Projet -> Exporter...* : choisir ou créer un keystore de débogage, puis exporter l'APK. L'orientation portrait (720x1280) et le mode d'étirement sont réglés dans `project.godot`.

## Structure du projet

```
project.godot
scenes/main.tscn          scène unique ; les écrans sont construits en code
scripts/
  game_state.gd           logique pure du jeu (tâches, tour, événements, jauges, alertes)
  data_store.gd           chargement des JSON
  main.gd                 enchaînement des écrans
  title_screen.gd  setup_screen.gd  game_screen.gd  end_screen.gd
  options_panel.gd        options : sauvegarde, chargement, musique, menu
  save_manager.gd         sauvegarde JSON dans user://
  music.gd                musique de fond selon le camp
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

Le contenu est piloté par les données : pour ajouter un bot, une tâche, un événement ou un moyen technique, il suffit d'éditer le JSON correspondant dans `data/`.

- **Tâche** : `cost` (Carbon-Hydrix), `means` (moyens techniques mobilisés), `duration` (tours), `order` (1 à 3), `prereq` (tâche à terminer avant sur le même territoire), `requires` (levier du camp adverse), `gives` (levier fourni), `effects`, `gauges`, `lessons` (leçon affichée selon la cause de l'échec : `prereq`, `lever`, `coastal`).
- **Événement** : `kind` (negatif / positif), `faction`, `min_level`, `hard_only`, `effects`.
- **Moyen technique** : `id`, `name`, `pool` (camp) ; stocks dans `pools`.

## Feuille de route

- **v0.2 (actuelle)** : boucle de jeu, deux camps, ALERTS, leçons d'échec, notes de découverte, trois difficultés, moyens techniques, sauvegarde, musiques générées.
- **v0.3 et suivantes (Android)** : export de l'APK et tests sur téléphone ; équilibrage ; diplomatie en questions à choix multiples ; transferts de fonds ; unités propres à chaque bot ; plusieurs emplacements de sauvegarde ; carte détaillée par photogrammétrie ; grades ; héros et métiers en version légère ; courtes vidéos de fin.
- **Android V2** : carte du monde, davantage de métiers et de leviers.
- **PC et console** : héros incarné, carrière approfondie, frise complète.
- **Métavers immersif** : réalité alternative, monde entier.

### Prochaines mises à jour

Ce qui n'a pas pu être réalisé dans cette version, faute de moyens économiques pour le projet :

- vidéos ;
- design graphique ;
- petites figurines et miniatures ;
- améliorations du gameplay ;
- tests et corrections de bugs ;
- équilibrage des niveaux de réponse des différentes factions ;
- détails scientifiques affinés, présentés de façon plus ludique et moins textuelle (animations amusantes) ;
- textures ;
- images immersives dans les fenêtres, pop-ups et menus ;
- mode multijoueur ;
- rendre l'ensemble du jeu plus agréable.

Note : les valeurs du jeu sont des **ordres de grandeur de gameplay**, pas des projections scientifiques. Les notes de découverte reposent sur des jalons historiques, dont certains restent à revérifier avant diffusion publique.

## Licence

MIT, voir [LICENSE](LICENSE). Auteur : zayangrtxu.

---

## English summary

**GreenCooling** is a portrait Android management and strategy game built with Godot 4.3 (GDScript, no external assets), designed as a starter for future PC and console versions. It is an educational ecology game about the agro-ecological greening of the Sahara facing the phosphorus crisis (#phosphoruscrisis). Two playable factions share one planet: the **Northerners** (Europe) pursue sobriety (free time, repairable devices, bulk shopping, velomobiles, culture), while the **Tropicals** (Sahara) green the desert and close the phosphorus loop (dry toilets, compost, biotic-pump water corridors). The in-game currency is **Carbon-Hydrix**. Many tasks need a lever only the opposing faction can provide, so the game is won through cooperation, while five gauges (taxes, public order, rebellion, world-war risk, capital) can end it.

**v0.2**: no character is highlighted (10 game bots shown equally); 16 technical site means with availability limits; three difficulty levels (Facile / Moyen / Difficile: 22 / 40 / 62 % event chance per turn, severity caps 1 / 2 / 3, Gulf Stream shutdown only in Difficile); Options menu with save/load and music on/off; procedurally generated Celtic harp (Northerners) and Celtic flute (Tropicals) music; lightweight settings for Android phones such as the Xiaomi Redmi Note 9S (gl_compatibility, portrait, canvas_items + expand, large touch targets, arm64-v8a, min SDK 24, target SDK 34, no secrets in the export preset). Inherited from v0.1: 2×8 octagonal plots, tasks, events, failure lessons, ALERTS overlay with IPCC scenario, retirement ending, game over.

**Limits**: APK not built yet, music not listened to yet, balancing still rough, diplomacy quizzes, fund transfers, per-bot units and detailed plot map not implemented yet.

**Future updates** (not done yet because of the project's economic constraints): video; graphic design; small figurines and miniatures; gameplay improvements; testing and bug fixes; balancing the response levels of the different factions; refined scientific details presented in a more playful, less text-heavy way (funny animations); textures; immersive images in windows, pop-ups and menus; multiplayer mode; making the whole game more pleasant.

**Run**: open the folder with Godot 4.3+ and press F5. Licensed under MIT.

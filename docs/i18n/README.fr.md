# PinDou — Modèles de perles à repasser

[简体中文](../../README.md) | [English](README.en.md) | [日本語](README.ja.md) | [한국어](README.ko.md) | [Deutsch](README.de.md) | **Français** | [Español](README.es.md)

Transformez n'importe quelle image en modèle de perles à repasser.

- Le modèle est conçu pour des mini-perles de 2,6 mm sur des plaques carrées.
- Il est découpé automatiquement par plaque, et chaque perle porte son code couleur.
- Suivez-le à l'écran, ou imprimez-le à l'échelle 1:1 pour le glisser sous la plaque.

Fonctionne sur Android, iOS, macOS, Windows et Linux.

**[⬇ Télécharger la dernière version](https://github.com/fastcode555/pin_dou/releases/latest)**

## Exemples

Chaque image a donné des modèles de 52×52, 78×78 et 104×104 cases. Cliquez sur une image pour l'agrandir.

| Original | 52 × 52 | 78 × 78 | 104 × 104 |
|:---:|:---:|:---:|:---:|
| <img src="../../pictures/1_picture.jpg" width="180"> | <a href="../../pictures/1_52x52.jpg"><img src="../../pictures/1_52x52.jpg" width="180"></a> | <a href="../../pictures/1_78x78.jpg"><img src="../../pictures/1_78x78.jpg" width="180"></a> | <a href="../../pictures/1_104x104.jpg"><img src="../../pictures/1_104x104.jpg" width="180"></a> |
| <img src="../../pictures/2_picture.jpg" width="180"> | <a href="../../pictures/2_52x52.jpg"><img src="../../pictures/2_52x52.jpg" width="180"></a> | <a href="../../pictures/2_78x78.jpg"><img src="../../pictures/2_78x78.jpg" width="180"></a> | <a href="../../pictures/2_104x104.jpg"><img src="../../pictures/2_104x104.jpg" width="180"></a> |

Une image de modèle exportée contient :

- le code couleur de chaque perle ;
- les numéros de lignes et de colonnes sur les bords ;
- un trait épais toutes les 13 cases pour compter facilement ;
- les limites entre les plaques ;
- en bas, la liste des couleurs triée par nombre de perles.

<p align="center"><img src="../../pictures/2_52x52.jpg" width="640"></p>

## Fonctionnalités

### De l'image au modèle

- **Importer** : choisissez une photo dans la photothèque, prenez une photo, ou ouvrez un fichier sur ordinateur. Un premier recadrage grossier est possible.
- **Supprimer le fond** (facultatif) :
  - détourage automatique (sur téléphone, avec la détection de sujet du système) ;
  - suppression d'un fond uni ;
  - baguette magique ;
  - gomme et restauration.
- **Taille et cadrage** :
  - par plaques : type de plaque (52, 78 ou 104 picots) et nombre de plaques en largeur et en hauteur ;
  - par largeur : largeur finale voulue en cm.

  Faites ensuite glisser et zoomez dans l'aperçu pour choisir la zone à garder. Le motif peut être centré ou aligné en haut à gauche.
- **Générer** :
  - palettes MARD 221 et MARD 291 ;
  - préréglages : dessin animé, portrait, animal ;
  - réglages : luminosité, contraste, lissage, tramage, nettoyage des perles isolées, couleur majoritaire par case ;
  - lignes BD : renforce les lignes sombres déjà présentes, comme les yeux et la bouche ;
  - « Seulement mes couleurs » n'utilise que les couleurs de votre stock ;
  - comparaison de l'original et du modèle côte à côte.

### Édition et assemblage

- **Éditeur** :
  - pinceau, gomme, pipette, pot de peinture, remplacement d'une couleur ;
  - annuler et rétablir ;
  - affichage des codes couleur et de la grille à la demande ;
  - raccourcis clavier et zoom à la molette sur ordinateur.
- **Vue des plaques** :
  - les plaques sont nommées A1, A2, B1… (lettres pour les lignes, chiffres pour les colonnes) ;
  - chaque plaque a son propre modèle et son propre décompte de perles ;
  - la comparaison avec votre stock indique les couleurs suffisantes et celles qui manquent.
- **Mode perles** :
  - une plaque occupe tout l'écran ; passez à la plaque précédente ou suivante ;
  - touchez une couleur pour ne mettre qu'elle en évidence ;
  - touchez les cases pour les marquer comme posées ; un appui long sur une couleur marque toutes ses cases d'un coup ;
  - le pourcentage d'avancement s'affiche et la progression est enregistrée automatiquement ;
  - miroir disponible, et l'écran reste allumé pendant le travail.

### Export et impression

- **Images** :
  - modèle entier ou une image par plaque, en PNG ou JPG ;
  - sur téléphone : enregistrer dans la photothèque ou partager ;
  - sur ordinateur : enregistrer dans un fichier.
- **PDF imprimable 1:1** :
  - taille réelle d'après l'écartement des picots que vous avez calibré ;
  - une règle de calibrage de 10 cm sur chaque page ;
  - papier A4 ou A3 ; les plaques trop grandes sont réparties sur plusieurs pages, avec les lignes de raccord marquées ;
  - à la fin, une vignette du modèle entier et la liste des perles.
- **Liste des perles** : copiez-la ou partagez-la pour vos achats.
- **Miroir** : inverse gauche et droite, pour repasser par l'arrière ou placer le modèle sous la plaque.

### Projets et réglages

- **Mes projets** : enregistrés sur l'appareil ; dupliquer, renommer, supprimer.
- **Mes perles** : pour chaque palette, les couleurs que vous possédez et en quelle quantité.
- **Réglages** :
  - palette, plaque et papier d'impression par défaut ;
  - numérotation de l'image entière : recommencer à 1 sur chaque plaque, ou numéroter en continu sur toute l'image ;
  - calibrage de l'écartement des picots : mesurez du 1er au 52e picot d'une plaque de 52 ;
  - rétrécissement au repassage ;
  - corrections de couleurs.

## Téléchargement

Téléchargez le paquet de votre plateforme depuis les [Releases](https://github.com/fastcode555/pin_dou/releases/latest).

- Une nouvelle version est construite à chaque push.
- Le numéro de version est l'heure de construction, à l'heure de Pékin (année, mois, jour, heure, minute).

| Plateforme | Fichier | Remarque |
|---|---|---|
| Android | `*-android.apk` | Installation directe |
| iOS | `*-ios-unsigned.ipa` | Non signé ; à signer vous-même ou à installer avec un outil de sideloading |
| macOS | `*-macos.dmg` | Glisser dans Applications ; si le premier lancement est bloqué : clic droit → Ouvrir |
| Windows | `*-windows-setup.exe` | Programme d'installation |
| Linux | `*-linux-x64.tar.gz` | Extraire puis lancer `pin_dou` |

L'interface de l'application est en chinois simplifié.

## Développement

Construit avec Flutter 3.27. L'interface dépend de [flutter_tailwind](https://github.com/fastcode555/flutter_tailwind) :

- c'est une dépendance par chemin, à cloner à côté de ce dépôt ;
- il faut le commit `b7dfcd4` ou plus récent.

```bash
git clone https://github.com/fastcode555/flutter_tailwind.git ../flutter_tailwind
flutter pub get
dart run build_runner build --delete-conflicting-outputs   # générer le code drift
flutter run
flutter test
```

## Données

Les données de palettes proviennent de [HansBug/pindou-color-data](https://github.com/HansBug/pindou-color-data) (MIT).

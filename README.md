# EventHub Tunisie

Application Flutter d'**agrégateur d'événements culturels et sportifs** (DEVMOB — PROJET 8) :
un membre découvre, réserve et signale ; un organisateur publie et vend ; un administrateur
modère. Toute la démo est locale — aucun backend, aucune API, les données de départ sont
écrites à la main dans `lib/services/seed_data.dart`.

## Démarrer

```bash
flutter pub get
flutter run              # téléphone ou émulateur
flutter run -d chrome    # version web
```

Comptes de démonstration (mot de passe `eventhub2026` pour les trois) :

| Rôle | Identifiant | Ce que l'ouverture de session apporte |
| --- | --- | --- |
| Membre | `moomen@eventhub.tn` | fil, panier, billets, avis, signalements |
| Organisateur | `organisateur@eventhub.tn` | tableau de bord, création / édition (mise en vente après validation admin) |
| Administrateur | `admin@eventhub.tn` | espace d'administration : file de modération et validation du catalogue |

`Continuer en tant qu'invité` donne un accès lecture seule au catalogue (aucun billet).
Le rôle actif se bascule depuis **Profil → Rôle actif** ; le segment *Admin* n'apparaît que
pour un compte déjà administrateur — on ne se promeut pas soi-même.

## Parcours

- **Découverte** : recherche plein texte, filtres par catégorie, **zone géographique** et
  **fenêtre de date** (Aujourd'hui / Cette semaine / Ce mois-ci), tri par date, prix ou popularité.
- **Statut de disponibilité** : `Disponible`, `Presque complet` (≥ 85 % d'occupation),
  `Complet`, `Terminé`, `En attente`. Un événement `En attente` est invisible dans le fil et
  invendable.
- **Carte** : carte de la Tunisie dessinée à la main (`CustomPainter` + `InteractiveViewer`),
  pin par événement géolocalisé, zoom, sélection d'un zone qui filtre réellement la liste.
- **Réservation** : choix de la catégorie de places et du nombre de places, paiement (CB /
  Konnect / GDA / à l'entrée) puis billet avec QR code.
- **Panier** : plusieurs événements ajoutés depuis le fil, lignes fusionnées par (événement,
  catégorie), un seul paiement qui produit **une commande** regroupant N billets.
- **Avis** : après l'événement, note en étoiles + thèmes ; la moyenne du catalogue est recalculée.
- **Signalement** : depuis le détail d'un événement, un membre connecté ouvre une fiche (motif + message
  d'au moins 12 caractères) qui atterrit dans la file d'administration.
- **Administration** : trois onglets — signalements à traiter (Résolu / Abusif), événements en
  attente de validation (Valider / Refuser) et chiffres de la plateforme.

## Architecture

L'application suit une séparation **Modèles → Services → Providers → Vues** (variante MVC /
Clean Architecture sans package tiers) :

```
lib/
  main.dart                 MaterialApp (locale fr) + Nav, le routeur nommé central
  theme/app_theme.dart      palette, typographie, ombres, ThemeData complet
  models/                   entités pures : AppEvent, Booking/CartLine/Order, Review,
                            EventReport, UserAccount, GeoPoint/Zone, formatters
  services/                 règles métier en Dart pur, sans Flutter :
                            AuthService, EventService, BookingService, ReviewService,
                            ReportService, MapService, PaymentService,
                            DemoDatabase (tables en mémoire), seed_data.dart
  providers/                un ChangeNotifier par domaine + AppProviders (racine de
                            composition) diffusé par AppScope (InheritedNotifier)
  views/
    auth/                   onboarding, connexion, inscription
    home/                   fil, détail, calendrier, carte des événements
    reservation/            tunnel, panier, mes réservations, billet
    organizer/              tableau de bord, mes événements, création / gestion
    user/                   profil, mes avis, espace administration
    shell/                  navigation (barre en bas, rail sur desktop)
  widgets/                  EventCard, EventFilter, StarRating, MapPicker, TunisiaMap,
                            ReportSheet, common.dart (AppCard, Tag, StatCard, boutons…),
                            responsive.dart (points de rupture)
test/
  providers_test.dart       services + providers (statuts, panier, filtres, modération…)
  widget_test.dart          parcours complets, du onboarding à l'administration
```

Le sens des dépendances est strict : les vues lisent les providers, les providers appellent les
services, les services manipulent la `DemoDatabase`. Les services n'importent jamais Flutter, ce
qui permet de tester toute la logique sans widget.

## Ce que vérifient les règles métier

- **Places** : une réservation confirmée vend la place, une réservation `pending` la retient
  (`held`) ; dans les deux cas elle quitte le stock de l'événement et de sa catégorie, et y revient
  à l'annulation. `book()` et `checkout()` refusent ce qui dépasse le stock, avant tout paiement.
- **Paiement à l'entrée** : l'organisateur l'encaisse depuis la page de gestion ; sans règlement,
  les places sont remises en vente 30 minutes avant le début.
- **Avis** : chaque avis s'ajoute à la moyenne et porte le prénom et l'initiale de son auteur.
- **Gratuit** : une commande à 0 DT est confirmée sans paiement ni frais.
- **Connexion** : seul le bon mot de passe ouvre un compte ; un invité qui se connecte pour
  réserver reprend là où il en était.
- **Publication** : tout nouvel événement attend la validation d'un administrateur.
- **Propriété** : billets, commandes et avis portent l'email du compte (`ownerEmail`) ; chacun ne
  voit et n'annule que les siens. Les favoris sont aussi rangés par compte. Un invité peut remplir son panier mais doit se connecter pour
  payer ; son panier et ses favoris le suivent. Le panier est vidé à la déconnexion.
- **Commande** : `checkout()` transforme chaque ligne du panier en un `Booking` rattaché à un
  même `orderId` et une référence `CMD-AAAA-N`.
- **Paiement** : `PaymentService` renvoie `approved`, `declined` (carte sandbox
  `4000 0000 0000 0002`, code Konnect de moins de 8 chiffres) ou `awaitingOnSite`, qui crée une
  réservation `pending`.
- **Gardes de rôle** : `EventService.canModify` n'accepte que l'organisateur propriétaire ;
  `EventService.validate/rejectEvent` et `ReportService._close` exigent `UserRole.admin`.
  L'écran d'administration refuse lui-même de s'afficher sans ce rôle.
- **Géographie** : projection équirectangulaire bornée à la Tunisie (7,33 → 11,61 E,
  30,23 → 37,55 N) partagée entre la carte, le `MapPicker` et les zones de filtre, donc une
  épingle posée dans le formulaire tombe exactement dans la zone du fil.

## Responsive

`lib/widgets/responsive.dart` centralise les points de rupture :

- ≥ 700 px : le fil passe en grille 2 colonnes (3 au-delà de 1024, 4 au-delà de 1500) ;
- ≥ 1024 px : la barre de navigation devient un `NavigationRail` et la page active est
  centrée dans une colonne lisible.

## Tests

```bash
flutter analyze
flutter test
```

93 tests (unitaires et widget) couvrent l'authentification, les statuts, les places, le panier
et les commandes, les filtres de date et de zone, la carte, les avis, la modération et les gardes
de rôle, ainsi que les parcours complets : ajout au panier puis paiement, signalement depuis le
détail d'un événement, validation d'un événement en attente, et vérification qu'un membre n'a
aucun accès à l'administration. Les tests widget détectent aussi les `RenderFlex overflowed`.

## Build

```bash
flutter build web --release    # ~42 Mo dans build/web, prêt à publier tel quel
                               # (GitHub Pages : pousser build/web sur gh-pages)
flutter build apk --release    # nécessite un Android SDK (ANDROID_HOME)
```

La démo rendue sur ce poste est le bundle web (`build/web`, compilé sans erreur) ; l'APK n'a pas
pu être produit ici faute de SDK Android installé. Un serveur local suffit pour retrouver
l'application :

```bash
python -m http.server 8765 --bind 0.0.0.0 --directory build/web
```

| Lien | URL | Ce qu'il affiche |
| --- | --- | --- |
| Web | `http://127.0.0.1:8765/` | fenêtre pleine, rail de navigation et grille dès 1024 px |
| Mobile (cadre) | `http://127.0.0.1:8765/phone.html` | l'app dans un cadre 390 × 844 **sur ordinateur** ; sous 700 px le cadre disparaît et l'app passe en plein écran |
| Téléphone réel | `http://192.168.1.18:8765/` (même Wi-Fi) | version installable en PWA (« Ajouter à l'écran d'accueil ») |

`--bind 0.0.0.0` expose le serveur statique sur le réseau local le temps de la démo : aucune
donnée sensible, tout est en mémoire, mais n'utilisez pas ce drapeau sur un réseau partagé.

Le chargeur Flutter web impose son propre viewport (`width=device-width, maximum-scale=5.0`, il
écrase celui du `index.html`) : un pincement peut donc dézoomer toute la page et l'affichage paraît
alors minuscule. Rétablir le zoom du navigateur à 100 %, ou passer par le PWA installé.

## Choix et limites

- **Zéro package métier** : pas de Riverpod/Bloc, pas de Google Maps, pas d'`http`. Les seuls
  paquets sont `flutter_localizations` (locale fr), `qr_flutter` (billet scannable) et `intl`.
- La **carte de Tunisie est dessinée par `CustomPainter`** — pas de tuiles réseau, donc la démo
  fonctionne hors ligne, mais ce n'est pas un fond de carte réaliste.
- Les bonus **PDF de billet** et **session persistée** sont volontairement écartés : ils
  imposeraient `printing`/`pdf` et `flutter_secure_storage`, ce qui casserait la contrainte
  zéro dépendance.
- Les données vivent en mémoire : redémarrer l'application rejoue le jeu de données de départ.
- L'historique Git suit une étape du cahier des charges par commit.

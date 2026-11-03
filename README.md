# EventHub Tunisie

Application Flutter de billetterie culturelle et sportive, reproduisant les 11 maquettes produit :
onboarding, authentification, fil d'événements, détail, tunnel de paiement en 3 étapes, billets QR,
avis et espace organisateur.

Démo 100 % locale : aucune API, toutes les données sont écrites à la main dans `lib/data/mock_data.dart`.

## Lancer l'application

```bash
flutter pub get
flutter run                 # device / émulateur
flutter run -d chrome       # version web
```

Comptes de démonstration pré-remplis sur l'écran de connexion :
`moomen@eventhub.tn` / `eventhub2026`. Le rôle (Utilisateur ou Organisateur) se choisit à l'inscription
et se bascule depuis Profil.

## Test et analyse

```bash
flutter analyze
flutter test
```

## Architecture

```
lib/
  main.dart                  MaterialApp (locale fr), routeur statique Nav
  theme/app_theme.dart       palette, typographie, ombres, ThemeData
  models/models.dart         AppEvent, Booking, Review, SeatTier, helpers de formatage
  data/mock_data.dart        catalogue, réservations et avis de démonstration
  data/app_state.dart        AppState (ChangeNotifier) : source unique de vérité
  widgets/common.dart        AppCard, Tag, StatCard, FieldLabel, boutons, Avatar,
                             EventHero (visuels procéduraux — aucune photo dans le projet)
  screens/                   un fichier par parcours (auth, shell, fil, détail, paiement, réservations, avis, organisateur)
```

`AppState` est diffusé par `AppStateScope` (un `InheritedNotifier`) et lu partout via
`AppStateScope.of(context)`. Les réservations, avis et publications d'événements modifient cet état ;
les écrans se reconstruisent sans couche de persistence.

## Choix notables

- Zéro dépendance de state management : `ChangeNotifier` + `InheritedNotifier`.
- `qr_flutter` pour le billet scannable, `intl` et un formatage de dates français écrit à la main.
- Les bannières d'événement sont dessinées par `CustomPainter` en fonction de la catégorie.
- Les dates du jeu de données sont relatives à `DateTime.now()`, donc le fil reste crédible après clonage.

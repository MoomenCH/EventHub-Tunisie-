import 'package:eventhub_tunisie/main.dart';
import 'package:eventhub_tunisie/models/models.dart' show BookingStatus;
import 'package:eventhub_tunisie/providers/app_providers.dart';
import 'package:eventhub_tunisie/widgets/common.dart' show AppBottomNav;
import 'package:eventhub_tunisie/widgets/event_card.dart' show EventCard;
import 'package:eventhub_tunisie/views/home/event_detail_page.dart'
    show EventDetailPage;
import 'package:eventhub_tunisie/views/organizer/organizer_pages.dart'
    show CreateEventPage, ManageEventPage;
import 'package:eventhub_tunisie/views/user/profile_page.dart' show ProfilePage;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Future<AppProviders> bootApp(
    WidgetTester tester, {
    Size logicalSize = const Size(390, 844),
  }) async {
    tester.view.devicePixelRatio = 3;
    tester.view.physicalSize = logicalSize * 3;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final providers = AppProviders();
    await tester.pumpWidget(EventHubApp(providers: providers));
    await tester.pumpAndSettle();
    return providers;
  }

  Future<void> tapAt(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  testWidgets('onboarding offers the three entry points', (tester) async {
    await bootApp(tester);

    expect(
      find.text(
        'Découvrez les événements culturels et sportifs près de chez vous',
      ),
      findsOneWidget,
    );
    expect(find.text('Se connecter'), findsOneWidget);
    expect(find.text('Créer un compte'), findsOneWidget);
    expect(find.text("Continuer en tant qu'invité"), findsOneWidget);
  });

  testWidgets('logging in lands on the events feed', (tester) async {
    final state = await bootApp(tester);

    await tapAt(tester, find.text('Se connecter'));
    expect(find.textContaining('Ravi de vous revoir !'), findsOneWidget);

    await tapAt(tester, find.widgetWithText(InkWell, 'Se connecter'));

    expect(state.auth.isSignedIn, isTrue);
    expect(state.auth.user?.fullName, 'Yassine Ben Salem');
    expect(find.byIcon(Icons.home_rounded), findsWidgets);
    expect(find.text('Rechercher un événement...'), findsOneWidget);
  });

  testWidgets('a wrong password is refused and can be corrected', (
    tester,
  ) async {
    final state = await bootApp(tester);
    await tapAt(tester, find.text('Se connecter'));
    final password = find.byType(TextFormField).last;

    await tester.enterText(password, 'mauvais-mdp');
    await tapAt(tester, find.widgetWithText(InkWell, 'Se connecter'));
    expect(find.text('Email ou mot de passe incorrect'), findsOneWidget);
    expect(state.auth.isSignedIn, isFalse);

    await tester.enterText(password, 'eventhub2026');
    await tapAt(tester, find.widgetWithText(InkWell, 'Se connecter'));
    expect(state.auth.isSignedIn, isTrue);
  });

  testWidgets('guest mode reaches the feed without an account', (tester) async {
    final state = await bootApp(tester);

    await tapAt(tester, find.text("Continuer en tant qu'invité"));

    expect(state.auth.isSignedIn, isTrue);
    expect(state.auth.user?.fullName, 'Invité');
    expect(find.text('Accueil'), findsOneWidget);
    expect(find.text('Réservations'), findsOneWidget);
  });

  testWidgets('registering as organiser exposes the organiser workspace', (
    tester,
  ) async {
    final state = await bootApp(tester);

    await tapAt(tester, find.text('Créer un compte'));
    await tapAt(tester, find.text('Organisateur'));

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Ex: Yassine Ben Salem'),
      'Amel Trabelsi',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'nom@exemple.tn'),
      'amel@eventhub.tn',
    );
    final passwords = find.widgetWithText(TextFormField, '••••••••');
    await tester.enterText(passwords.first, 'eventhub2026');
    await tester.enterText(passwords.last, 'eventhub2026');

    await tapAt(tester, find.textContaining("J'accepte les"));
    await tapAt(tester, find.text("S'inscrire"));

    expect(state.auth.isOrganizer, isTrue);
    expect(find.text('APERÇU ORGANISATEUR'), findsOneWidget);
    expect(find.text('Recettes nettes'), findsOneWidget);
    expect(find.byIcon(Icons.add_circle_outline_rounded), findsOneWidget);
  });

  testWidgets('the category filter narrows the feed to sport', (tester) async {
    await bootApp(tester);
    await tapAt(tester, find.text("Continuer en tant qu'invité"));

    await tapAt(tester, find.byKey(const ValueKey('category-filter-sportif')));

    expect(find.textContaining('Derby de Tunis'), findsWidgets);
    expect(find.textContaining('Caligula'), findsNothing);
  });

  testWidgets('searching for a venue filters the list', (tester) async {
    await bootApp(tester);
    await tapAt(tester, find.text("Continuer en tant qu'invité"));

    await tester.enterText(
      find.widgetWithText(TextField, 'Rechercher un événement...'),
      'Amphithéâtre',
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('Carthage'), findsWidgets);
    expect(find.textContaining('Derby de Tunis'), findsNothing);
  });

  testWidgets('the feed labels each event with its availability status', (
    tester,
  ) async {
    await bootApp(tester);
    await tapAt(tester, find.text("Continuer en tant qu'invité"));

    expect(find.text('Disponible'), findsWidgets);

    await tester.enterText(
      find.widgetWithText(TextField, 'Rechercher un événement...'),
      'Derby',
    );
    await tester.pumpAndSettle();

    expect(find.text('Presque complet'), findsWidgets);
  });

  testWidgets('the map opens from the feed and filters by zone', (
    tester,
  ) async {
    await bootApp(tester);
    await tapAt(tester, find.text("Continuer en tant qu'invité"));

    await tapAt(tester, find.byTooltip('Voir la carte'));

    expect(find.text('Carte des événements'), findsOneWidget);
    expect(find.textContaining('événements géolocalisés'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('zone-filter-grand-tunis')),
      findsOneWidget,
    );
    expect(find.text('Toute la Tunisie'), findsOneWidget);

    String counter() => tester
        .widget<Text>(find.textContaining('événements géolocalisés'))
        .data!;
    final countryWide = counter();

    await tapAt(tester, find.byKey(const ValueKey('zone-filter-grand-tunis')));

    expect(counter(), isNot(countryWide));
    expect(find.textContaining('Pincez pour zoomer'), findsOneWidget);
  });

  testWidgets('the quick filters narrow the feed by zone and date', (
    tester,
  ) async {
    await bootApp(tester);
    await tapAt(tester, find.text("Continuer en tant qu'invité"));

    await tester.enterText(
      find.widgetWithText(TextField, 'Rechercher un événement...'),
      'Derby',
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('Derby de Tunis'), findsWidgets);

    await tapAt(tester, find.byKey(const ValueKey('zone-filter-sahel')));
    expect(find.textContaining('Derby de Tunis'), findsNothing);

    await tapAt(tester, find.byKey(const ValueKey('zone-filter-grand-tunis')));
    expect(find.textContaining('Derby de Tunis'), findsWidgets);

    await tapAt(tester, find.text('Aujourd’hui'));
    expect(find.textContaining('Derby de Tunis'), findsNothing);

    await tapAt(tester, find.text('Toutes les dates'));
    expect(find.textContaining('Derby de Tunis'), findsWidgets);
  });

  testWidgets('the creation form pins the venue with the map picker', (
    tester,
  ) async {
    await bootApp(tester);

    await tapAt(tester, find.text('Créer un compte'));
    await tapAt(tester, find.text('Organisateur'));
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Ex: Yassine Ben Salem'),
      'Amel Trabelsi',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'nom@exemple.tn'),
      'amel@eventhub.tn',
    );
    final passwords = find.widgetWithText(TextFormField, '••••••••');
    await tester.enterText(passwords.first, 'eventhub2026');
    await tester.enterText(passwords.last, 'eventhub2026');
    await tapAt(tester, find.textContaining("J'accepte les"));
    await tapAt(tester, find.text("S'inscrire"));

    await tapAt(tester, find.widgetWithText(FloatingActionButton, 'Créer'));

    final geoRow = find.text('Géolocaliser sur la carte');
    final form = find.descendant(
      of: find.byType(CreateEventPage),
      matching: find.byType(ListView),
    );
    await tester.dragUntilVisible(geoRow, form, const Offset(0, -200));
    await tester.pumpAndSettle();
    expect(geoRow, findsOneWidget);

    await tapAt(tester, geoRow);
    expect(find.text("Emplacement de l'événement"), findsOneWidget);

    final mapRect = tester.getRect(find.byType(InteractiveViewer));
    await tester.tapAt(Offset(mapRect.center.dx, mapRect.bottom - 40));
    await tester.pumpAndSettle();
    await tapAt(tester, find.text('Valider le lieu'));

    expect(find.text('Géolocaliser sur la carte'), findsNothing);
    expect(find.textContaining('Lat '), findsOneWidget);
  });

  testWidgets('the cart checks out several events in one order', (
    tester,
  ) async {
    final state = await bootApp(tester);
    await tapAt(tester, find.text("Continuer en tant qu'invité"));

    await tapAt(tester, find.byType(EventCard).first);
    await tapAt(tester, find.byKey(const ValueKey('add-to-cart')));
    expect(find.textContaining('ajouté au panier'), findsOneWidget);

    await tapAt(tester, find.widgetWithText(TextButton, 'Voir'));

    expect(find.text('Mon Panier'), findsOneWidget);
    expect(find.byKey(const ValueKey('cart-checkout')), findsOneWidget);

    // Tickets belong to an account: the guest signs in and keeps the cart.
    await tapAt(tester, find.byKey(const ValueKey('cart-checkout')));
    expect(find.text('Connectez-vous pour réserver'), findsOneWidget);
    await tapAt(tester, find.widgetWithText(FilledButton, 'Se connecter'));
    await tapAt(tester, find.widgetWithText(InkWell, 'Se connecter'));
    expect(state.auth.isGuest, isFalse);
    expect(state.reservations.cart, hasLength(1));

    // Back in the basket, straight to the payment, under the member's name.
    expect(find.text('Paiement groupé'), findsOneWidget);
    expect(
      find.widgetWithText(TextFormField, 'Yassine Ben Salem'),
      findsOneWidget,
    );

    await tester.enterText(
      find.widgetWithText(TextFormField, '•••• •••• •••• ••••'),
      '4111 1111 1111 1111',
    );
    await tester.enterText(find.widgetWithText(TextFormField, 'MM/AA'), '1230');
    await tester.enterText(find.widgetWithText(TextFormField, '•••'), '123');
    await tester.pumpAndSettle();

    await tapAt(tester, find.byKey(const ValueKey('cart-checkout')));

    expect(state.reservations.orders, hasLength(1));
    expect(find.text('Commande confirmée'), findsOneWidget);
    expect(find.textContaining('CMD-'), findsWidgets);
    expect(state.reservations.cart, isEmpty);
  });

  testWidgets('a guest is asked to sign in before booking', (tester) async {
    final state = await bootApp(tester);
    await tapAt(tester, find.text("Continuer en tant qu'invité"));
    await tapAt(tester, find.text('Réservations'));
    expect(
      find.text('Connectez-vous pour retrouver vos billets.'),
      findsOneWidget,
    );

    await tapAt(tester, find.text('Accueil'));
    await tapAt(tester, find.byType(EventCard).first);
    await tapAt(tester, find.text('Réserver'));
    expect(find.text('Connectez-vous pour réserver'), findsOneWidget);

    await tapAt(tester, find.text('Plus tard'));
    expect(find.byType(EventDetailPage), findsOneWidget);
    expect(state.auth.isGuest, isTrue);
  });

  testWidgets('an organiser collects a payment made at the gate', (
    tester,
  ) async {
    final state = await bootApp(tester);
    state.auth.signIn(
      email: 'organisateur@eventhub.tn',
      password: 'eventhub2026',
    );
    final event = state.events.eventById('ev-gala')!;
    tester
        .state<NavigatorState>(find.byType(Navigator).first)
        .push(
          MaterialPageRoute<void>(
            builder: (_) => ManageEventPage(event: event),
          ),
        );
    await tester.pumpAndSettle();

    final collect = find.byKey(const ValueKey('collect-bk-gala'));
    await tester.dragUntilVisible(
      collect,
      find.byType(ListView).last,
      const Offset(0, -200),
    );
    await tapAt(tester, collect);
    await tapAt(tester, find.text('Paiement reçu'));

    expect(collect, findsNothing);
    expect(
      state.reservations.bookingById('bk-gala')!.status,
      BookingStatus.confirmed,
    );
    expect(state.events.eventById('ev-gala')!.sold, event.sold + 2);
  });

  testWidgets('a member flags an event from its detail page', (tester) async {
    final state = await bootApp(tester);
    await tapAt(tester, find.text("Continuer en tant qu'invité"));
    final pendingBefore = state.reports.pendingReports.length;

    await tapAt(tester, find.byType(EventCard).first);

    final trigger = find.byKey(const ValueKey('report-event'));
    await tester.dragUntilVisible(
      trigger,
      find.descendant(
        of: find.byType(EventDetailPage),
        matching: find.byType(CustomScrollView),
      ),
      const Offset(0, -200),
    );
    await tapAt(tester, trigger);

    // A guest signs in first, then lands on the report sheet.
    expect(find.text('Connectez-vous pour signaler'), findsOneWidget);
    expect(find.text('Signaler une erreur'), findsNothing);
    await tapAt(tester, find.text('Se connecter').last);
    await tapAt(tester, find.text('Se connecter').last);
    expect(state.auth.isGuest, isFalse);

    expect(find.text('Signaler une erreur'), findsOneWidget);
    await tapAt(tester, find.text('Horaires incorrects'));

    await tester.enterText(
      find.byKey(const ValueKey('report-message')),
      'Trop court',
    );
    await tapAt(tester, find.byKey(const ValueKey('report-submit')));
    expect(find.textContaining('Décrivez le problème'), findsOneWidget);
    expect(state.reports.pendingReports.length, pendingBefore);

    await tester.enterText(
      find.byKey(const ValueKey('report-message')),
      'La pièce démarre à 20h30, l\'affiche indique 21h00.',
    );
    await tapAt(tester, find.byKey(const ValueKey('report-submit')));

    expect(find.text('Signaler une erreur'), findsNothing);
    expect(find.textContaining('Signalement transmis'), findsOneWidget);
    expect(state.reports.pendingReports.length, pendingBefore + 1);
    expect(state.reports.pendingReports.first.reason, 'Horaires incorrects');
  });

  testWidgets('the admin space moderates reports and validates events', (
    tester,
  ) async {
    final state = await bootApp(tester);

    await tapAt(tester, find.text('Se connecter'));
    await tester.enterText(
      find.widgetWithText(TextFormField, 'nom@exemple.tn'),
      'admin@eventhub.tn',
    );
    await tapAt(tester, find.widgetWithText(InkWell, 'Se connecter'));
    expect(state.auth.isAdmin, isTrue);

    await tapAt(tester, find.text('Profil'));
    final adminTile = find.text('Espace administration');
    await tester.dragUntilVisible(
      adminTile,
      find.descendant(
        of: find.byType(ProfilePage),
        matching: find.byType(ListView),
      ),
      const Offset(0, -150),
    );
    await tester.pumpAndSettle();
    await tapAt(tester, adminTile);

    expect(find.text('Sonia Trabelsi'), findsOneWidget);
    expect(find.textContaining('à traiter'), findsWidgets);

    await tapAt(tester, find.text('Événements'));
    expect(
      find.byKey(const ValueKey('validate-event-ev-spectacle-souk')),
      findsOneWidget,
    );
    await tapAt(
      tester,
      find.byKey(const ValueKey('validate-event-ev-spectacle-souk')),
    );

    expect(find.textContaining('Événement validé'), findsOneWidget);
    expect(
      state.events.eventById('ev-spectacle-souk')!.availabilityLabel,
      'Disponible',
    );

    await tapAt(tester, find.text('Signalements'));
    final firstId = state.reports.pendingReports.first.id;
    await dragUntilInSheet(tester, find.byKey(ValueKey('resolve-$firstId')));
    await tapAt(tester, find.byKey(ValueKey('resolve-$firstId')));

    expect(find.textContaining('Signalement archivé'), findsOneWidget);
    expect(
      state.reports.pendingReports.map((r) => r.id),
      isNot(contains(firstId)),
    );
    expect(state.reports.closedReports.map((r) => r.id), contains(firstId));
  });

  testWidgets('a member never sees the administration entry point', (
    tester,
  ) async {
    final state = await bootApp(tester);
    await tapAt(tester, find.text("Continuer en tant qu'invité"));

    await tapAt(tester, find.text('Profil'));
    await tester.dragUntilVisible(
      find.text('Aide & support'),
      find.descendant(
        of: find.byType(ProfilePage),
        matching: find.byType(ListView),
      ),
      const Offset(0, -150),
    );
    await tester.pumpAndSettle();

    expect(state.auth.isAdmin, isFalse);
    expect(find.text('Aide & support'), findsOneWidget);
    expect(find.text('Espace administration'), findsNothing);
  });

  testWidgets('a phone width keeps one column and stacks the map card', (
    tester,
  ) async {
    await bootApp(tester);
    await tapAt(tester, find.text("Continuer en tant qu'invité"));

    expect(find.byType(AppBottomNav), findsOneWidget);
    expect(find.byKey(const ValueKey('event-grid')), findsNothing);

    final first = tester.getRect(find.byType(EventCard).first);
    final second = tester.getRect(find.byType(EventCard).at(1));
    expect(second.left, closeTo(first.left, 1));
    expect(second.top, greaterThan(first.bottom));

    await tapAt(tester, find.byTooltip('Voir la carte'));

    final mapRect = tester.getRect(find.byType(InteractiveViewer));
    final hintRect = tester.getRect(find.textContaining('Pincez pour zoomer'));
    expect(hintRect.top, greaterThan(mapRect.bottom));
    expect(hintRect.left, lessThan(mapRect.right));
  });

  testWidgets('a desktop window swaps the bottom bar for a rail and a grid', (
    tester,
  ) async {
    await bootApp(tester, logicalSize: const Size(1440, 900));
    await tapAt(tester, find.text("Continuer en tant qu'invité"));

    expect(find.byType(NavigationRail), findsOneWidget);
    expect(find.byType(AppBottomNav), findsNothing);
    expect(find.byKey(const ValueKey('event-grid')), findsOneWidget);
    expect(find.byType(EventCard).evaluate().length, greaterThan(2));

    await tapAt(tester, find.text('Profil'));
    expect(find.text('Mon Profil'), findsOneWidget);
  });

  testWidgets('a tablet width shows the feed as a two column grid', (
    tester,
  ) async {
    await bootApp(tester, logicalSize: const Size(800, 1000));
    await tapAt(tester, find.text("Continuer en tant qu'invité"));

    expect(find.byType(AppBottomNav), findsOneWidget);
    expect(find.byKey(const ValueKey('event-grid')), findsOneWidget);

    final first = tester.getRect(find.byType(EventCard).first);
    final second = tester.getRect(find.byType(EventCard).at(1));
    expect(second.left, greaterThan(first.left));
    expect(second.top, closeTo(first.top, 1));
  });

  testWidgets('the map puts the selected event beside it on a wide window', (
    tester,
  ) async {
    await bootApp(tester, logicalSize: const Size(1200, 900));
    await tapAt(tester, find.text("Continuer en tant qu'invité"));
    await tapAt(tester, find.byTooltip('Voir la carte'));

    expect(find.text('Carte des événements'), findsOneWidget);

    final mapRect = tester.getRect(find.byType(InteractiveViewer));
    final hintRect = tester.getRect(find.textContaining('Pincez pour zoomer'));
    // Side panel, not a column under the map: the help text sits to the right.
    expect(hintRect.left, greaterThan(mapRect.right));
    expect(hintRect.top, lessThan(mapRect.bottom));
  });
}

Future<void> dragUntilInSheet(WidgetTester tester, Finder target) async {
  if (target.evaluate().isNotEmpty) return;
  await tester.dragUntilVisible(
    target,
    find.descendant(
      of: find.byType(TabBarView),
      matching: find.byType(ListView),
    ),
    const Offset(0, -200),
  );
  await tester.pumpAndSettle();
}

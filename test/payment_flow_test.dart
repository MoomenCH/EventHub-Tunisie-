import 'package:eventhub_tunisie/models/models.dart';
import 'package:eventhub_tunisie/providers/app_providers.dart';
import 'package:eventhub_tunisie/services/auth_service.dart';
import 'package:eventhub_tunisie/views/reservation/booking_page.dart';
import 'package:eventhub_tunisie/views/reservation/cart_page.dart';
import 'package:eventhub_tunisie/widgets/common.dart' show PrimaryButton;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

AppProviders _memberState() {
  final state = AppProviders();
  state.auth.signIn(
    email: AuthService.demoEmail,
    password: AuthService.demoPassword,
  );
  return state;
}

void main() {
  Future<void> open(
    WidgetTester tester,
    AppProviders state,
    Widget page, {
    Size size = const Size(390, 844),
  }) async {
    tester.view.devicePixelRatio = 3;
    tester.view.physicalSize = size * 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      AppScope(
        providers: state,
        child: MaterialApp(home: page),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> tapAt(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  Future<void> next(WidgetTester tester) =>
      tapAt(tester, find.byType(PrimaryButton).last);

  Future<void> fill(WidgetTester tester, String hint, String text) =>
      tester.enterText(find.widgetWithText(TextFormField, hint), text);

  Future<void> pickCarrier(WidgetTester tester) async {
    await tapAt(tester, find.byKey(const ValueKey('mobile-carrier')));
    await tester.tap(find.text('Ooredoo').last);
    await tester.pumpAndSettle();
  }

  /// A free event, submitted then validated by the admin.
  AppEvent freeEvent(AppProviders state) {
    final draft = state.events.publishEvent(
      title: 'Concert gratuit',
      tagline: '',
      categoryKey: 'culturel',
      city: 'Tunis',
      venue: 'Avenue Bourguiba',
      startsAt: DateTime.now().add(const Duration(days: 5)),
      price: 0,
      capacity: 50,
      description: 'Entrée libre.',
    );
    final password = AuthService.demoPassword;
    state.auth.signIn(email: 'admin@eventhub.tn', password: password);
    state.events.validateEvent(draft.id);
    state.auth.signIn(email: AuthService.demoEmail, password: password);
    return state.events.eventById(draft.id)!;
  }

  /// Opens the single-event tunnel on its payment step.
  Future<(AppProviders, AppEvent, int)> startBooking(
    WidgetTester tester, {
    bool free = false,
  }) async {
    final state = _memberState();
    final event = free ? freeEvent(state) : state.events.eventById('ev-derby')!;
    final before = state.reservations.allBookings.length;
    // The test font is wider than Roboto and overflows the tunnel's header at
    // phone width, so these flows run on a tablet-sized window.
    await open(
      tester,
      state,
      BookingPage(event: event),
      size: const Size(800, 1200),
    );
    await next(tester);
    await fill(tester, 'Ex: Yassine Ben Salem', 'Yassine Ben Salem');
    return (state, event, before);
  }

  Future<void> fillCard(WidgetTester tester, String number) async {
    await fill(tester, '•••• •••• •••• ••••', number);
    await fill(tester, 'MM / AA', '1235');
    await fill(tester, '•••', '123');
  }

  int sold(AppProviders state, AppEvent event) =>
      state.events.eventById(event.id)!.sold;

  testWidgets('a refused card creates no booking', (tester) async {
    final (state, event, before) = await startBooking(tester);
    await fillCard(tester, '4000000000000002');
    await next(tester);

    expect(find.text('Carte refusée par la banque'), findsOneWidget);
    expect(state.reservations.allBookings, hasLength(before));
    expect(sold(state, event), event.sold);
  });

  testWidgets('an accepted card confirms the booking', (tester) async {
    final (state, event, before) = await startBooking(tester);
    await fillCard(tester, '4242424242424242');
    await next(tester);

    expect(find.text('Paiement accepté'), findsOneWidget);
    expect(state.reservations.allBookings, hasLength(before + 1));
    expect(state.reservations.allBookings.last.status, BookingStatus.confirmed);
    expect(sold(state, event), event.sold + 1);
  });

  testWidgets('paying at the gate leaves the booking pending', (tester) async {
    final (state, event, _) = await startBooking(tester);
    await tapAt(tester, find.text("Paiement à l'entrée"));
    expect(find.byKey(const ValueKey('mobile-carrier')), findsNothing);
    await fill(tester, 'XX XXX XXX', '20123456');
    await next(tester);

    expect(find.text('Paiement à régler sur place'), findsOneWidget);
    expect(find.text('Paiement accepté'), findsNothing);
    expect(state.reservations.allBookings.last.status, BookingStatus.pending);
    expect(sold(state, event), event.sold);
  });

  testWidgets('a mobile booking needs an operator', (tester) async {
    final (state, _, before) = await startBooking(tester);
    await tapAt(tester, find.text('Konnect'));
    await fill(tester, 'XX XXX XXX', '20123456');
    await next(tester);
    expect(find.text('Opérateur mobile requis'), findsOneWidget);
    expect(state.reservations.allBookings, hasLength(before));

    await pickCarrier(tester);
    await next(tester);
    expect(state.reservations.allBookings.last.status, BookingStatus.confirmed);
    expect(state.reservations.allBookings, hasLength(before + 1));
  });

  testWidgets('a free event is booked without any payment', (tester) async {
    final (state, _, before) = await startBooking(tester, free: true);
    expect(find.text('Konnect'), findsNothing);
    expect(find.text('Confirmer la réservation'), findsOneWidget);
    await next(tester);

    expect(find.text('Réservation gratuite confirmée'), findsOneWidget);
    expect(state.reservations.allBookings, hasLength(before + 1));
    expect(state.reservations.allBookings.last.total, 0);
  });

  testWidgets('a free cart is confirmed without any payment', (tester) async {
    final state = _memberState();
    final event = freeEvent(state);
    state.reservations.addToCart(event, event.defaultOffer);
    await open(tester, state, const CartPage());
    await next(tester);
    expect(find.text('Konnect'), findsNothing);
    await next(tester);

    expect(find.text('Commande confirmée'), findsOneWidget);
    expect(state.reservations.orders.single.total, 0);
  });

  testWidgets('nobody is charged for seats that are gone', (tester) async {
    final (state, event, before) = await startBooking(tester);
    await fillCard(tester, '4242424242424242');
    for (final tier in event.seatTiers.where((t) => t.remaining > 0)) {
      state.reservations.book(
        event: event,
        tier: tier,
        seats: tier.remaining,
        attendeeName: 'Groupe',
      );
    }
    final count = state.reservations.allBookings.length;
    expect(count, greaterThan(before));
    await tester.pumpAndSettle();
    await next(tester);

    expect(find.text('Paiement accepté'), findsNothing);
    expect(state.reservations.allBookings, hasLength(count));
  });

  for (final method in ['Konnect', 'GDA']) {
    testWidgets('the cart can be paid with $method', (tester) async {
      final state = _memberState();
      final event = state.events.eventById('ev-derby')!;
      state.reservations.addToCart(event, event.seatTiers.first);
      await open(tester, state, const CartPage());
      await next(tester);
      await tapAt(tester, find.text(method));
      await fill(tester, 'Ex: Yassine Ben Salem', 'Yassine Ben Salem');
      await fill(tester, 'XX XXX XXX', '20123456');
      await pickCarrier(tester);
      await next(tester);

      expect(find.text('Commande confirmée'), findsOneWidget);
      expect(state.reservations.orders.single.paymentMethod, method);
      expect(state.reservations.cart, isEmpty);
    });
  }
}

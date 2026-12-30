import 'package:flutter/foundation.dart';

import '../models/models.dart';
import '../services/event_service.dart';
import './auth_provider.dart';

/// Catalogue queries plus the organiser's own events.
class EventProvider extends ChangeNotifier {
  EventProvider(this._service, {required this.auth}) {
    auth.addListener(_onSessionChanged);
  }

  final EventService _service;
  final AuthProvider auth;

  EventService get service => _service;

  void _onSessionChanged() {
    if (auth.isSignedIn && auth.isGuest) return;
    _service.closeGuestFavourites(owner: auth.accountEmail);
  }

  @override
  void dispose() {
    auth.removeListener(_onSessionChanged);
    super.dispose();
  }

  String _city = 'Tunis';
  String _category = 'tous';
  String _zone = 'toutes';
  DateWindow _window = DateWindow.all;
  String _query = '';
  SortLabel _sort = SortLabel.byDate;

  String get city => _city;
  String get category => _category;
  String get zone => _zone;
  DateWindow get window => _window;
  String get query => _query;
  SortLabel get sort => _sort;

  List<AppEvent> get allEvents => _service.all;
  List<AppEvent> get upcomingEvents => _service.upcoming;
  List<AppEvent> get pastEvents => _service.past;
  List<AppEvent> get featuredEvents => _service.featured();
  List<AppEvent> get visibleEvents => _service.feed(
    city: _city,
    category: _category,
    query: _query,
    sort: _sort,
    zone: _zone,
    window: _window,
  );

  AppEvent? eventById(String id) => _service.byId(id);

  Set<String> get favourites => _service.favouritesOf(auth.accountEmail);

  bool isFavourite(String eventId) =>
      _service.isFavourite(eventId, owner: auth.accountEmail);

  void toggleFavourite(String eventId) {
    _service.toggleFavourite(eventId, owner: auth.accountEmail);
    notifyListeners();
  }

  void setCity(String value) {
    if (_city == value) return;
    _city = value;
    notifyListeners();
  }

  void setCategory(String value) {
    if (_category == value) return;
    _category = value;
    notifyListeners();
  }

  void setQuery(String value) {
    if (_query == value) return;
    _query = value;
    notifyListeners();
  }

  void setZone(String value) {
    if (_zone == value) return;
    _zone = value;
    notifyListeners();
  }

  void setWindow(DateWindow value) {
    if (_window == value) return;
    _window = value;
    notifyListeners();
  }

  void setSort(SortLabel value) {
    if (_sort == value) return;
    _sort = value;
    notifyListeners();
  }

  void resetFilters() {
    _category = 'tous';
    _zone = 'toutes';
    _window = DateWindow.all;
    _query = '';
    _sort = SortLabel.byDate;
    notifyListeners();
  }

  // ------------------------------------------------------------- organiser

  List<AppEvent> get organizerEvents => _service.managedEvents;

  int get organizerTicketsSold => _service.ticketsSold;

  double get organizerRevenue => _service.revenue;

  bool canManage(String eventId) => _service.canModify(eventId, auth.user);

  AppEvent publishEvent({
    required String title,
    required String tagline,
    required String categoryKey,
    required String city,
    required String venue,
    required DateTime startsAt,
    required double price,
    required int capacity,
    required String description,
    GeoPoint? point,
    bool onSale = true,
  }) {
    final event = _service.publish(
      title: title,
      tagline: tagline,
      categoryKey: categoryKey,
      city: city,
      venue: venue,
      startsAt: startsAt,
      price: price,
      capacity: capacity,
      description: description,
      point: point,
      onSale: onSale,
    );
    notifyListeners();
    return event;
  }

  bool updateEvent(AppEvent event) {
    final changed = _service.update(event, auth.user);
    if (changed) notifyListeners();
    return changed;
  }

  bool archiveEvent(String eventId) {
    final changed = _service.archive(eventId, auth.user);
    if (changed) notifyListeners();
    return changed;
  }

  bool openSales(String eventId) {
    final changed = _service.openSales(eventId, auth.user);
    if (changed) notifyListeners();
    return changed;
  }

  // ---------------------------------------------------------------- admin

  List<AppEvent> get eventsAwaitingValidation => _service.awaitingValidation;

  bool validateEvent(String eventId) {
    final changed = _service.validate(eventId, auth.user);
    if (changed) notifyListeners();
    return changed;
  }

  bool rejectEvent(String eventId) {
    final changed = _service.rejectEvent(eventId, auth.user);
    if (changed) notifyListeners();
    return changed;
  }

  double ratingOf(AppEvent event) => _service.ratingOf(event);

  int reviewCountOf(AppEvent event) => _service.reviewCountOf(event);
}

import '../models/models.dart';

/// Demo dataset for EventHub Tunisie.
///
/// Dates are anchored to `DateTime.now()` so the "à venir" / "passées"
/// split, the countdowns and the occupancy gauges stay meaningful no
/// matter when the app is launched.
DateTime _at(int daysFromNow, int hour, int minute) {
  final base = DateTime.now();
  return DateTime(base.year, base.month, base.day + daysFromNow, hour, minute);
}

const _carthageDesc =
    'Le légendaire Festival International de Carthage célèbre sa 59e édition '
    'au cœur des pierres millénaires de l\'Amphithéâtre Romain de Carthage. '
    'Venez vivre une soirée symphonique et culturelle mémorable, orchestrée '
    'par l\'Orchestre Philharmonique Méditerranéen sous la direction de '
    'Salah Baraket. Un programme inédit mêlant œuvres classiques, créations '
    'contemporaines et invitées surprises, dans un cadre classé au '
    'patrimoine mondial de l\'UNESCO.';

const _derbyDesc =
    'Le choc des deux géants de la capitale. Espérance Sportive de Tunis '
    'reçoit le Club Africain dans un Stade Olympique de Radès attendu '
    'comble. Billetterie nominative, ouverture des portes trois heures '
    'avant le coup d\'envoi et dispositif de sécurité renforcé.';

const _caligulaDesc =
    'Une relecture engagée de la pièce d\'Albert Camus par la compagnie '
    'Le Quatrième Art. Cent minutes sans entracte, neuf comédiens sur un '
    'plateau nu, et une question toujours ouverte : jusqu\'où peut aller '
    'le pouvoir quand il se croit au-dessus des hommes.';

const _beachDesc =
    'Le rendez-vous estival du sable tunisien : douze équipes, trois '
    'jours de matches et une finale en soirée face au coucher de soleil. '
    'Village partenaires, restauration sur la plage et tribune couverte '
    'pour les phases finales.';

const _maloufDesc =
    'Soirée de musique andalouse et malouf au Palais Ennejma Ezzahra, '
    'avec l\'Ensemble El Felleja. Un parcours musical du 17e siècle à '
    'nos jours, dans le cadre exceptionnel des jardins du palais.';

const _oasisDesc =
    'Semi-marathon homologué FTA au pied des chotts, avec départ au '
    'Chemin de Sel. Trois parcours (21,1 km, 10 km, 5 km familial), '
    'ravitaillements tous les 5 km et navettes depuis le centre-ville.';

const _galaDesc =
    'Dîner de gala caritatif au profit des écoles rurales du Kef. '
    'Enchères solidaires, concert de hawazi et table ronde avec les '
    'associations partenaires. Tenue de soirée recommandée.';

const _expoDesc =
    'Quarante artisans du Sahel réunis sous les voûtes du Riad El Kanti : '
    'tapisserie de Gabès, poterie de Sejnane, cuivre de Kairouan et '
    'créateurs contemporains. Entrée libre, démonstrations en continu.';

/// Account that manages the four seed events of the demo organiser.
const _demoOrganizer = 'organisateur@eventhub.tn';

final kSeedEvents = <AppEvent>[
  AppEvent(
    id: 'ev-carthage',
    organizerId: _demoOrganizer,
    title: 'Festival International de Carthage - Soirée Symphonique',
    tagline: 'Concert Symphonique Méditerranéen',
    categoryKey: 'culturel',
    city: 'Carthage',
    venue: 'Amphithéâtre Romain',
    address: 'Amphithéâtre Romain, Carthage, Tunisie',
    startsAt: _at(6, 21, 0),
    timeLabel: '21:00',
    price: 35,
    capacity: 126,
    sold: 85,
    rating: 4.9,
    reviewCount: 128,
    description: _carthageDesc,
    headliner: 'Orchestre Philharmonique Méditerranéen',
    highlights: [
      'Ouverture des portes 19:30',
      'Durée 2h15',
      'Placements numérotés',
    ],
    seatTiers: [
      SeatTier(label: 'Parterre', price: 55, remaining: 12),
      SeatTier(label: 'Grande Scène - Tribune', price: 35, remaining: 26),
      SeatTier(label: 'Loge VIP', price: 120, remaining: 3),
    ],
    isFeatured: true,
    gateLabel: 'Porte C - Tribune Sud',
  ),
  AppEvent(
    id: 'ev-derby',
    title: 'Derby de Tunis : EST vs CA',
    tagline: 'Championnat de Ligue 1 - Journée 14',
    categoryKey: 'sportif',
    city: 'Radès',
    venue: 'Stade Olympique de Radès',
    address: 'Stade Olympique de Radès, La Radès',
    startsAt: _at(9, 17, 30),
    timeLabel: '17:30',
    price: 20,
    capacity: 800,
    sold: 742,
    rating: 4.7,
    reviewCount: 342,
    description: _derbyDesc,
    headliner: 'Espérance ST vs Club Africain',
    highlights: [
      'Billetterie nominative',
      'Portes à 14:30',
      'Pièce d\'identité obligatoire',
    ],
    seatTiers: [
      SeatTier(label: 'Enceinte basse', price: 20, remaining: 40),
      SeatTier(label: 'Enceinte haute', price: 35, remaining: 18),
      SeatTier(label: 'Tribune centrale', price: 60, remaining: 0),
    ],
    isFeatured: true,
    gateLabel: 'Porte 4 - Virage Nord',
  ),
  AppEvent(
    id: 'ev-caligula',
    title: 'Pièce de Théâtre : Caligula',
    tagline: 'Théâtre Le Quatrième Art',
    categoryKey: 'divertissement',
    city: 'Tunis',
    venue: 'Théâtre Le Quatrième Art',
    address: 'Avenue de Paris, Tunis Ville',
    startsAt: _at(13, 20, 30),
    timeLabel: '20:30',
    price: 15,
    capacity: 90,
    sold: 61,
    rating: 4.8,
    reviewCount: 64,
    description: _caligulaDesc,
    headliner: 'Compagnie Le Quatrième Art',
    highlights: [
      '100 minutes sans entracte',
      'Salle numérotée',
      'Rencontre avec la troupe',
    ],
    seatTiers: [
      SeatTier(label: 'Orchestre', price: 15, remaining: 22),
      SeatTier(label: 'Balcon', price: 25, remaining: 7),
    ],
    gateLabel: 'Entrée artistes, avenue Habib Bourguiba',
  ),
  AppEvent(
    id: 'ev-beach',
    organizerId: _demoOrganizer,
    title: "Tournoi d'Été de Beach Soccer - Marsa Classic",
    tagline: '12 équipes · 3 jours de matches',
    categoryKey: 'sportif',
    city: 'La Marsa',
    venue: 'Plage De La Marsa',
    address: 'Plage De La Marsa, Tunis',
    startsAt: _at(17, 14, 0),
    timeLabel: '14:00',
    price: 20,
    capacity: 220,
    sold: 190,
    rating: 4.6,
    reviewCount: 212,
    description: _beachDesc,
    highlights: [
      'Village partenaires',
      'Tribune couverte',
      'Finale au coucher du soleil',
    ],
    seatTiers: [
      SeatTier(label: 'Accès grand public', price: 20, remaining: 24),
      SeatTier(label: 'Accès VIP Lounge', price: 45, remaining: 6),
    ],
    isFeatured: true,
    gateLabel: 'Accès plage, promenade Kennedy',
  ),
  AppEvent(
    id: 'ev-malouf',
    organizerId: _demoOrganizer,
    title: 'Concert de Musique Andalousoue & Malouf',
    tagline: 'Ensemble El Felleja',
    categoryKey: 'traditionnel',
    city: 'Sidi Bou Saïd',
    venue: 'Palais Ennejma Ezzahra',
    address: 'Palais Ennejma Ezzahra, Sidi Bou Saïd',
    startsAt: _at(24, 20, 0),
    timeLabel: '20:00',
    price: 30,
    capacity: 80,
    sold: 45,
    rating: 4.9,
    reviewCount: 96,
    description: _maloufDesc,
    headliner: 'Ensemble El Felleja',
    highlights: [
      'Jardins du palais',
      'Nouba du 17e siècle',
      'Places assises en plein air',
    ],
    seatTiers: [
      SeatTier(label: 'Jardin', price: 30, remaining: 30),
      SeatTier(label: 'Balcon du palais', price: 50, remaining: 5),
    ],
    gateLabel: 'Porte du palais, route du couvent',
  ),
  AppEvent(
    id: 'ev-oasis',
    title: 'Semi-Marathon des Oasis',
    tagline: 'Parcours homologué FTA · 21,1 km',
    categoryKey: 'plein-air',
    city: 'Tozeur',
    venue: 'Chemin de Sel',
    address: 'Chemin de Sel, Tozeur',
    startsAt: _at(31, 6, 30),
    timeLabel: '06:30',
    price: 25,
    capacity: 600,
    sold: 488,
    rating: 4.6,
    reviewCount: 89,
    description: _oasisDesc,
    highlights: [
      '3 parcours',
      'Ravitaillement tous les 5 km',
      'Navettes gratuites',
    ],
    seatTiers: [
      SeatTier(label: '21,1 km', price: 25, remaining: 80),
      SeatTier(label: '10 km', price: 15, remaining: 40),
      SeatTier(label: '5 km familial', price: 8, remaining: 0),
    ],
    gateLabel: 'Retrait dossards, esplanade du Chemin de Sel',
  ),
  AppEvent(
    id: 'ev-gala',
    organizerId: _demoOrganizer,
    title: "Gala Caritatif de l'Espoir",
    tagline: 'Dîner solidaire au profit des écoles du Kef',
    categoryKey: 'divertissement',
    city: 'Tunis',
    venue: "Hôtel du Lac",
    address: 'Les Berges du Lac 1, Tunis',
    startsAt: _at(38, 19, 30),
    timeLabel: '19:30',
    price: 60,
    capacity: 260,
    sold: 100,
    held: 2,
    rating: 4.7,
    reviewCount: 41,
    description: _galaDesc,
    highlights: ['Enchères solidaires', 'Concert de hawazi', 'Table de 8'],
    seatTiers: [
      SeatTier(label: 'Table', price: 60, remaining: 120),
      SeatTier(label: 'Table partenaire', price: 120, remaining: 18),
    ],
    gateLabel: 'Hall principal, Hôtel du Lac',
  ),
  AppEvent(
    id: 'ev-expo',
    title: 'Exposition : Artisans du Sahel',
    tagline: '40 artisans · 5 savoir-faire',
    categoryKey: 'traditionnel',
    city: 'Sousse',
    venue: 'Riad El Kanti',
    address: 'Medina de Sousse, Sousse',
    startsAt: _at(4, 10, 0),
    timeLabel: '10:00',
    price: 12,
    capacity: 150,
    sold: 148,
    rating: 4.4,
    reviewCount: 37,
    description: _expoDesc,
    highlights: ['Démonstrations', 'Entrée libre enfants', 'Boutique artisans'],
    seatTiers: [
      SeatTier(label: 'Visite libre', price: 12, remaining: 2),
      SeatTier(label: 'Visite guidée', price: 20, remaining: 0),
    ],
    gateLabel: 'Porte de la Medina',
  ),
  // ---- Past editions, kept so "Passées" tabs and reviews have history. ----
  AppEvent(
    id: 'ev-nuit-du-sahel',
    title: 'Nuit du Sahel - Édition 2025',
    tagline: 'Soirée clôturée',
    categoryKey: 'culturel',
    city: 'Kairouan',
    venue: 'Cité Aggadès',
    address: 'Cité Aggadès, Kairouan',
    startsAt: _at(-22, 21, 0),
    timeLabel: '21:00',
    price: 28,
    capacity: 300,
    sold: 268,
    rating: 4.5,
    reviewCount: 73,
    description:
        'Une nuit de azzikra et de poésie soufie dans les ruelles de la cité '
        'Aggadès, avec les confréries de Sidi Sahbi et un final choral.',
    highlights: ['Azzikra', 'Final choral', 'Circuit guidé inclus'],
    seatTiers: [SeatTier(label: 'Accès libre', price: 28, remaining: 0)],
  ),
  AppEvent(
    id: 'ev-trail-dorsale',
    title: 'Trail de la Dorsale - Cap Bon',
    tagline: 'Course terminée',
    categoryKey: 'plein-air',
    city: 'Nabeul',
    venue: 'Forêt de Behairi',
    address: 'Forêt de Behairi, Haouaria',
    startsAt: _at(-45, 7, 0),
    timeLabel: '07:00',
    price: 35,
    capacity: 400,
    sold: 400,
    rating: 4.3,
    reviewCount: 58,
    description:
        'Trois boucles entre pin d\'Alep et falaises, du 12 km découverte au '
        '42 km engagé. Ravitaillements bio et consigne écologique obligatoire.',
    highlights: ['12 / 24 / 42 km', 'Ravitaillement bio', 'Chronométrage puce'],
    seatTiers: [SeatTier(label: '42 km', price: 35, remaining: 0)],
  ),
  AppEvent(
    id: 'ev-spectacle-souk',
    title: 'Spectacle équestre du Souk El Had',
    tagline: 'Attente de validation',
    categoryKey: 'divertissement',
    city: 'El Kef',
    venue: 'Manège du Souk El Had',
    address: 'Manège du Souk El Had, Le Kef',
    startsAt: _at(21, 18, 0),
    timeLabel: '18:00',
    price: 15,
    capacity: 220,
    sold: 0,
    rating: 0,
    reviewCount: 0,
    description:
        'Fantasia commentée et tableau équestre nocturne par la compagnie '
        'El Barqa. Soixante cavaliers, vingt chevaux et un final aux '
        'flambeaux dans l\'arène couverte du manège.',
    highlights: ['60 cavaliers', 'Final aux flambeaux', 'Gradins couverts'],
    seatTiers: [SeatTier(label: 'Gradin', price: 15, remaining: 220)],
    status: EventStatus.draft,
  ),
];

/// Owner of the seed tickets, reviews and favourites: the demo member account.
const _demoMember = 'moomen@eventhub.tn';

/// Favourite event ids by account email.
const kSeedFavourites = <String, Set<String>>{
  _demoMember: {'ev-malouf'},
};

final kSeedBookings = <Booking>[
  Booking(
    id: 'bk-carthage',
    ref: 'EVN-2026-CART',
    ownerEmail: _demoMember,
    eventId: 'ev-carthage',
    tierLabel: '2 places (Grande Supérieure)',
    seats: 2,
    total: 70,
    status: BookingStatus.confirmed,
    purchasedAt: _at(-11, 12, 40),
    seatLabel: 'Porte C - Tribune Sud',
    attendeeName: 'Yassine Ben Salem',
  ),
  Booking(
    id: 'bk-beach',
    ref: 'EVN-2026-MARS',
    ownerEmail: _demoMember,
    eventId: 'ev-beach',
    tierLabel: '1 place (Accès VIP Lounge)',
    tier: 'Accès VIP Lounge',
    seats: 1,
    total: 45,
    status: BookingStatus.validated,
    purchasedAt: _at(-4, 9, 15),
    seatLabel: 'Accès plage, promenade Kennedy',
    attendeeName: 'Yassine Ben Salem',
  ),
  Booking(
    id: 'bk-gala',
    ref: 'EVN-2026-GALA',
    ownerEmail: _demoMember,
    eventId: 'ev-gala',
    tierLabel: '2 places (Table partenaire)',
    tier: 'Table partenaire',
    seats: 2,
    total: 240,
    status: BookingStatus.pending,
    purchasedAt: _at(-1, 18, 5),
    seatLabel: 'Hall principal, Hôtel du Lac',
    attendeeName: 'Yassine Ben Salem',
  ),
  Booking(
    id: 'bk-malouf-past',
    ref: 'EVN-2025-MALOUF',
    ownerEmail: _demoMember,
    eventId: 'ev-malouf',
    tierLabel: '2 places (Jardin)',
    tier: 'Jardin',
    seats: 2,
    total: 60,
    status: BookingStatus.validated,
    purchasedAt: _at(-140, 20, 30),
    seatLabel: 'Porte du palais',
    attendeeName: 'Yassine Ben Salem',
  ),
  Booking(
    id: 'bk-sahel-past',
    ref: 'EVN-2025-SAH3L',
    ownerEmail: _demoMember,
    eventId: 'ev-nuit-du-sahel',
    tierLabel: '3 places (Accès libre)',
    seats: 3,
    total: 84,
    status: BookingStatus.validated,
    purchasedAt: _at(-30, 11, 0),
    seatLabel: 'Cité Aggadès',
    attendeeName: 'Yassine Ben Salem',
  ),
  Booking(
    id: 'bk-trail-past',
    ref: 'EVN-2025-TRA1L',
    ownerEmail: _demoMember,
    eventId: 'ev-trail-dorsale',
    tierLabel: '1 place (42 km)',
    seats: 1,
    total: 35,
    status: BookingStatus.cancelled,
    purchasedAt: _at(-60, 8, 45),
    seatLabel: 'Forêt de Behairi',
    attendeeName: 'Yassine Ben Salem',
  ),
];

final kSeedReviews = <Review>[
  Review(
    id: 'rv-amine',
    eventId: 'ev-carthage',
    author: 'Amine T.',
    rating: 5,
    body:
        'Une acoustique magique dans l\'Amphithéâtre Romain. Organisation '
        'irréprochable et ambiance unique.',
    createdAt: _at(-3, 22, 10),
    themes: ['Son & Acoustique', 'Organisation parfaite'],
    helpful: 24,
  ),
  Review(
    id: 'rv-salma',
    eventId: 'ev-carthage',
    author: 'Salma B.',
    rating: 5,
    body:
        'Spectacle grandiose, énergie folle avec la QR code EventHub. Je '
        'recommande vivement !',
    createdAt: _at(-6, 19, 45),
    themes: ['Facilité de parking'],
    helpful: 11,
  ),
  Review(
    id: 'rv-karim',
    eventId: 'ev-carthage',
    author: 'Karim H.',
    rating: 4,
    body:
        'Le programme était dense et les invités surprises valaient le '
        'déplacement. La tribune sud manque un peu d\'ombre en début de soirée.',
    createdAt: _at(-9, 21, 30),
    themes: ['Programmation'],
    helpful: 6,
  ),
  Review(
    id: 'rv-mine-beach',
    eventId: 'ev-beach',
    author: 'Yassine S.',
    rating: 4,
    body:
        'Superbe ambiance estivale au bord de l\'eau ! Les matchs étaient '
        'intenses. Seul bémol : un peu d\'attente aux buvettes et tribunes '
        'pas assez considérables. J\'espère qu\'ils prévoient des emplacements '
        'supplémentaires.',
    createdAt: _at(-2, 16, 20),
    themes: ['Ambiance', 'Accès & Logistique'],
    helpful: 9,
    ownerEmail: _demoMember,
  ),
  Review(
    id: 'rv-mine-malouf',
    eventId: 'ev-malouf',
    author: 'Yassine S.',
    rating: 5,
    body:
        'Le rendez-vous d\'El Felleja Ezzahra à Sidi Bou Saïd est magique au '
        'coucher du soleil. Un voyage musical inoubliable.',
    createdAt: _at(-132, 23, 5),
    themes: ['Son & Acoustique', 'Lieu d\'exception'],
    helpful: 31,
    ownerEmail: _demoMember,
  ),
  Review(
    id: 'rv-derby',
    eventId: 'ev-derby',
    author: 'Hassen M.',
    rating: 5,
    body:
        'Contrôle aux portes fluide malgré 60 000 spectateurs. Place correcte '
        'et visibilité parfaite en enceinte basse.',
    createdAt: _at(-1, 12, 0),
    themes: ['Accès & Logistique'],
    helpful: 17,
  ),
  Review(
    id: 'rv-caligula-1',
    eventId: 'ev-caligula',
    author: 'Nour Eddine K.',
    rating: 5,
    body:
        'Une mise en scène dépouillée qui laisse toute la place au texte. '
        'Le jeu du rôle principal est bouleversant, la salle était électrique.',
    createdAt: _at(-4, 22, 40),
    themes: ['Programmation', 'Lieu d\'exception'],
    helpful: 14,
  ),
  Review(
    id: 'rv-caligula-2',
    eventId: 'ev-caligula',
    author: 'Ines G.',
    rating: 4,
    body:
        'Excellente soirée au Quatrième Art. Les places sont très proches de '
        'la scène, prévoyez d\'arriver tôt pour la meilleure vue.',
    createdAt: _at(-11, 21, 15),
    themes: ['Rapport qualité-prix'],
    helpful: 5,
  ),
  Review(
    id: 'rv-oasis-1',
    eventId: 'ev-oasis',
    author: 'Mehdi Z.',
    rating: 5,
    body:
        'Ravitaillement au bord du chemin de sel, chronométrage impeccable et '
        'décor lunaire. La meilleure course du Sud, sans hésiter.',
    createdAt: _at(-20, 9, 30),
    themes: ['Organisation parfaite', 'Accès & Logistique'],
    helpful: 22,
  ),
  Review(
    id: 'rv-oasis-2',
    eventId: 'ev-oasis',
    author: 'Rania S.',
    rating: 4,
    body:
        'Parcours magnifique mais le sable soufflait sur le 15e kilomètre. '
        'Prévoyez une casquette et beaucoup d\'eau.',
    createdAt: _at(-21, 11, 5),
    themes: ['Ambiance'],
    helpful: 8,
  ),
  Review(
    id: 'rv-gala-1',
    eventId: 'ev-gala',
    author: 'Fatma L.',
    rating: 5,
    body:
        'Soirée élégante et généreuse : les enchères ont doublé la recette '
        'prévue pour les écoles. Service impeccable au bord du lac.',
    createdAt: _at(-30, 23, 20),
    themes: ['Organisation parfaite', 'Rapport qualité-prix'],
    helpful: 19,
  ),
  Review(
    id: 'rv-gala-2',
    eventId: 'ev-gala',
    author: 'Sami B.',
    rating: 4,
    body:
        'Le concert de hawazi valait à lui seul le déplacement. Le dîner était '
        'un peu servi tard, mais l\'ambiance était au rendez-vous.',
    createdAt: _at(-31, 22, 50),
    themes: ['Programmation'],
    helpful: 7,
  ),
  Review(
    id: 'rv-expo-1',
    eventId: 'ev-expo',
    author: 'Leila M.',
    rating: 5,
    body:
        'Les tisserands du Sahel expliquent leur geste devant vous. J\'ai '
        'acheté une mosaïque de Chebika et le transport jusqu\'à Sousse était '
        'organisé par l\'association.',
    createdAt: _at(-15, 17, 25),
    themes: ['Lieu d\'exception', 'Programmation'],
    helpful: 12,
  ),
  Review(
    id: 'rv-expo-2',
    eventId: 'ev-expo',
    author: 'Ahmed R.',
    rating: 4,
    body:
        'Riad El Kanti est un cadre superbe. Petite foule le samedi, '
        'préférez le matin pour discuter tranquillement avec les artisans.',
    createdAt: _at(-18, 10, 40),
    themes: ['Facilité de parking'],
    helpful: 4,
  ),
  Review(
    id: 'rv-sahel-1',
    eventId: 'ev-nuit-du-sahel',
    author: 'Hamza T.',
    rating: 5,
    body:
        'Nochda sous les étoiles à la Cité Aggadès : une soirée inoubliable, '
        'le public chantait avec les artistes.',
    createdAt: _at(-64, 22, 15),
    themes: ['Ambiance', 'Son & Acoustique'],
    helpful: 26,
  ),
  Review(
    id: 'rv-sahel-2',
    eventId: 'ev-nuit-du-sahel',
    author: 'Sonia C.',
    rating: 4,
    body:
        'Belle programmation mais le son de la deuxième scène couvrait la '
        'première. Rien d\'empêcher le plaisir.',
    createdAt: _at(-65, 20, 55),
    themes: ['Son & Acoustique'],
    helpful: 9,
  ),
  Review(
    id: 'rv-trail-1',
    eventId: 'ev-trail-dorsale',
    author: 'Walid N.',
    rating: 5,
    body:
        'Sentiers balisés au cordeau dans la forêt de Behairi, ravitaillements '
        'copieux et arrivée dans le centre de Nabeul. Je reviens l\'an prochain.',
    createdAt: _at(-48, 15, 10),
    themes: ['Accès & Logistique', 'Organisation parfaite'],
    helpful: 15,
  ),
  Review(
    id: 'rv-trail-2',
    eventId: 'ev-trail-dorsale',
    author: 'Amal F.',
    rating: 4,
    body:
        'Dénivelé plus corsé que sur le profil, mais la vue sur le Cap Bon '
        'payera chaque mètre. Les navettes étaient ponctuelles.',
    createdAt: _at(-49, 16, 45),
    themes: ['Rapport qualité-prix'],
    helpful: 6,
  ),
];

const kReviewThemes = <String>[
  'Organisation parfaite',
  'Son & Acoustique',
  'Facilité de parking',
  'Accès & Logistique',
  'Rapport qualité-prix',
  'Lieu d\'exception',
  'Programmation',
  'Ambiance',
];

const kPaymentMethods = <String>[
  'Carte bancaire',
  'Konnect',
  'GDA',
  'Paiement à l\'entrée',
];

/// Operators accepted by the mobile payments (Konnect, GDA).
const kMobileCarriers = <String>['Ooredoo', 'Orange', 'Tunisie Telecom'];

const kTicketTypes = <String>[
  'Plein tarif',
  'Étudiant',
  'Enfant (-12 ans)',
  'PMR',
];

final kSeedReports = <EventReport>[
  EventReport(
    id: 'rp-101',
    eventId: 'ev-derby',
    author: 'Amine T.',
    reason: 'Adresse du lieu inexacte',
    message:
        'Le guichet indiqué est fermé le soir du match, l\'entrée se fait '
        'par la porte nord du stade.',
    status: ReportStatus.pending,
    sentAt: _at(-2, 18, 30),
  ),
  EventReport(
    id: 'rp-102',
    eventId: 'ev-carthage',
    author: 'Salma B.',
    reason: 'Horaires incorrects',
    message:
        'La page annonce 20h00 mais la confirmation du billet indique 21h30.',
    status: ReportStatus.pending,
    sentAt: _at(-1, 9, 5),
  ),
  EventReport(
    id: 'rp-103',
    eventId: 'ev-malouf',
    author: 'Nour H.',
    reason: 'Description trompeuse',
    message:
        'Le concert est annoncé assis alors que la salle est debout. Merci '
        'de corriger la fiche.',
    status: ReportStatus.resolved,
    sentAt: _at(-9, 14, 0),
  ),
];

import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../providers/app_providers.dart';
import '../../services/payment_service.dart';
import '../../services/seed_data.dart';
import '../../main.dart';
import '../../models/models.dart';
import '../../theme/app_theme.dart';
import '../../widgets/carrier_field.dart';
import '../../widgets/common.dart';
import '../shell/main_shell.dart' show goTab;
import '../../widgets/page_header.dart';

/// Flat booking service fee, as shown on the "Détail du paiement" mockup.
const double kServiceFee = 10;

class BookingPage extends StatefulWidget {
  const BookingPage({super.key, required this.event});

  final AppEvent event;

  @override
  State<BookingPage> createState() => _PaymentScreenState();
}

class _PaymentScreenState extends State<BookingPage> {
  final _form = GlobalKey<FormState>();
  final _holder = TextEditingController();
  final _card = TextEditingController();
  final _expiry = TextEditingController();
  final _cvc = TextEditingController();
  final _phone = TextEditingController();

  late SeatTier _tier = widget.event.defaultOffer;
  int _seats = 1;
  int _step = 0;
  String _method = kPaymentMethods.first;
  String _carrier = '';
  bool _paying = false;
  bool _holderPrefilled = false;
  Booking? _result;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_holderPrefilled) return;
    _holderPrefilled = true;
    _holder.text = AppScope.of(context).auth.user?.fullName ?? '';
  }

  @override
  void dispose() {
    _holder.dispose();
    _card.dispose();
    _expiry.dispose();
    _cvc.dispose();
    _phone.dispose();
    super.dispose();
  }

  bool get _isCard => _method == kPaymentMethods.first;

  double get _subtotal => _tier.price * _seats;
  bool get _isFree => _subtotal <= 0;
  double get _total =>
      _isCard && !_isFree ? _subtotal + kServiceFee : _subtotal;

  AppEvent get _live =>
      AppScope.of(context).events.eventById(widget.event.id) ?? widget.event;
  int get _available => _live.availableIn(_tier.label);
  int get _maxSeats => _available.clamp(1, kMaxSeatsPerLine);

  void _next() {
    if (_step == 1) {
      if (!(_form.currentState?.validate() ?? false)) return;
      _confirm();
      return;
    }
    setState(() => _step += 1);
  }

  void _fail(String message) {
    setState(() => _paying = false);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(message), backgroundColor: AppColors.danger),
      );
  }

  Future<void> _confirm() async {
    final state = AppScope.of(context);
    // Checked before charging: nobody pays for a seat that is gone.
    final problem = state.reservations.seatProblem(
      widget.event.id,
      _tier.label,
      _seats,
      atGate: !_isFree && PaymentService.isAtGate(_method),
    );
    if (problem != null) return _fail(problem);
    setState(() => _paying = true);
    final tier = _tier;
    final seats = _seats;
    final attendee = _holder.text.trim().isEmpty
        ? state.auth.displayName
        : _holder.text.trim();

    var status = BookingStatus.confirmed;
    if (!_isFree) {
      final outcome = await state.payment.pay(
        method: _method,
        amount: _total,
        cardNumber: _card.text,
        cardHolder: _holder.text,
        phone: _phone.text,
        carrier: _carrier,
      );
      if (!mounted) return;
      if (!outcome.isApproved && !outcome.isAwaitingOnSite) {
        return _fail(outcome.message);
      }
      if (outcome.isAwaitingOnSite) status = BookingStatus.pending;
    }

    final booking = state.reservations.book(
      event: widget.event,
      tier: tier,
      seats: seats,
      attendeeName: attendee,
      status: status,
    );
    if (booking == null) {
      return _fail('Ces places ne sont plus disponibles.');
    }
    setState(() {
      _paying = false;
      _result = booking;
      _step = 2;
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final live = state.events.eventById(widget.event.id) ?? widget.event;
    final booking = _result;

    return Scaffold(
      backgroundColor: AppColors.canvas,
      body: Column(
        children: [
          PageHeader(
            title: _step == 2 ? 'Réservation Confirmée' : 'Mode De Paiement',
            actions: [
              Avatar(initials: state.auth.user?.initials ?? 'E', size: 32),
              const SizedBox(width: 8),
            ],
          ),
          _StepBar(step: _step),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
              children: [
                EventSummaryCard(event: live, tier: _tier, seats: _seats),
                const SizedBox(height: 14),
                if (_step == 0)
                  _SeatStep(
                    event: live,
                    tier: _tier,
                    seats: _seats,
                    maxSeats: _maxSeats,
                    onTier: (tier) => setState(() {
                      _tier = tier;
                      _seats = _seats.clamp(1, _maxSeats);
                    }),
                    onSeats: (value) => setState(() => _seats = value),
                    subtotal: _subtotal,
                  )
                else if (_step == 1)
                  Form(
                    key: _form,
                    child: _PaymentStep(
                      holder: _holder,
                      card: _card,
                      expiry: _expiry,
                      cvc: _cvc,
                      phone: _phone,
                      method: _method,
                      onMethod: (value) => setState(() => _method = value),
                      carrier: _carrier,
                      onCarrier: (value) => setState(() => _carrier = value),
                      subtotal: _subtotal,
                      total: _total,
                      isCard: _isCard,
                      seats: _seats,
                      unitPrice: _tier.price,
                    ),
                  )
                else
                  _SuccessStep(
                    booking: booking!,
                    event: live,
                    onTicket: () => Nav.toTicket(context, booking),
                  ),
                const SizedBox(height: 10),
              ],
            ),
          ),
          _PaymentFooter(
            step: _step,
            total: _total,
            busy: _paying,
            canAdvance: _step == 2 || _available > 0,
            onBack: _step == 1 ? () => setState(() => _step -= 1) : null,
            onNext: _step == 2
                ? () {
                    Navigator.of(context).pop(booking);
                    goTab(context, forAttendee: 2);
                  }
                : _next,
          ),
        ],
      ),
    );
  }
}

class _StepBar extends StatelessWidget {
  const _StepBar({required this.step});

  final int step;

  @override
  Widget build(BuildContext context) {
    const labels = ['Place', 'Paiement', 'Confirmation'];
    return Padding(
      padding: const EdgeInsets.fromLTRB(26, 2, 26, 10),
      child: Row(
        children: [
          for (var i = 0; i < labels.length; i++) ...[
            Column(
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  height: 26,
                  width: 26,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: i <= step ? AppColors.primary : AppColors.surface,
                    border: Border.all(
                      color: i <= step ? AppColors.primary : AppColors.hairline,
                    ),
                  ),
                  child: i < step
                      ? const Icon(
                          Icons.check_rounded,
                          size: 15,
                          color: Colors.white,
                        )
                      : Text(
                          '${i + 1}',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: i <= step
                                ? Colors.white
                                : AppColors.inkFaint,
                          ),
                        ),
                ),
                const SizedBox(height: 4),
                Text(
                  labels[i],
                  style: TextStyle(
                    fontSize: 9.5,
                    fontWeight: FontWeight.w700,
                    color: i <= step ? AppColors.primary : AppColors.inkFaint,
                  ),
                ),
              ],
            ),
            if (i < labels.length - 1)
              Expanded(
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 260),
                  height: 2.5,
                  margin: const EdgeInsets.only(bottom: 14, top: 12),
                  color: i < step ? AppColors.primary : AppColors.hairline,
                ),
              ),
          ],
        ],
      ),
    );
  }
}

class EventSummaryCard extends StatelessWidget {
  const EventSummaryCard({
    super.key,
    required this.event,
    required this.tier,
    required this.seats,
  });

  final AppEvent event;
  final SeatTier tier;
  final int seats;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Stack(
            children: [
              EventHero(event: event, height: 118, badges: false),
              Positioned(
                left: 8,
                top: 8,
                child: Row(
                  children: [
                    CategoryTag(categoryKey: event.categoryKey, dense: true),
                    const SizedBox(width: 6),
                    Tag(label: tier.label, dense: true),
                  ],
                ),
              ),
              Positioned(
                right: 8,
                bottom: 8,
                child: Tag(
                  label: event.isFree
                      ? 'Gratuit'
                      : '${dt(tier.price)} / billet',
                  dense: true,
                  solid: true,
                  foreground: AppColors.primary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 11),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  event.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    height: 1.25,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  event.tagline,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(height: 8),
                _MiniMeta(
                  icon: Icons.calendar_today_rounded,
                  text:
                      '${eventDateLabel(event.startsAt)} • ${event.timeLabel}',
                ),
                const SizedBox(height: 4),
                _MiniMeta(
                  icon: Icons.place_rounded,
                  text: '${event.venue}, ${event.city}',
                ),
                const SizedBox(height: 4),
                _MiniMeta(
                  icon: Icons.confirmation_number_rounded,
                  text: '$seats place${seats > 1 ? 's' : ''} • ${tier.label}',
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MiniMeta extends StatelessWidget {
  const _MiniMeta({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 12, color: AppColors.inkFaint),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 11, color: AppColors.inkSoft),
          ),
        ),
      ],
    );
  }
}

class _SeatStep extends StatelessWidget {
  const _SeatStep({
    required this.event,
    required this.tier,
    required this.seats,
    required this.maxSeats,
    required this.onTier,
    required this.onSeats,
    required this.subtotal,
  });

  final AppEvent event;
  final SeatTier tier;
  final int seats;
  final int maxSeats;
  final ValueChanged<SeatTier> onTier;
  final ValueChanged<int> onSeats;
  final double subtotal;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const FieldLabel(label: 'Catégorie de place'),
              if (event.seatTiers.isEmpty)
                const Text(
                  'Tarif unique pour cet événement.',
                  style: TextStyle(fontSize: 12.5, color: AppColors.inkSoft),
                )
              else
                for (final option in event.seatTiers)
                  _TierRow(
                    option: option,
                    available: event.availableIn(option.label),
                    selected: option.label == tier.label,
                    onSelect: () => onTier(option),
                  ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        AppCard(
          child: Row(
            children: [
              Expanded(
                child: FieldLabel(
                  label: 'Nombre de places',
                  hint:
                      '$seats ${seats > 1 ? 'places' : 'place'} (${tier.label})',
                ),
              ),
              _Stepper(value: seats, min: 1, max: maxSeats, onChanged: onSeats),
            ],
          ),
        ),
        const SizedBox(height: 12),
        AppCard(
          color: AppColors.primarySofter,
          border: Border.all(color: AppColors.hairline),
          shadows: null,
          child: Row(
            children: [
              const Icon(
                Icons.receipt_long_rounded,
                size: 18,
                color: AppColors.primary,
              ),
              const SizedBox(width: 9),
              const Text(
                'Sous-total billets',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
              ),
              const Spacer(),
              Text(
                dt(subtotal),
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: AppColors.primary,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Text(
          'Maximum $kMaxSeatsPerLine places par commande. Les billets sont nominatifs et '
          'contrôlés à ${event.gateLabel.isEmpty ? 'la billetterie' : event.gateLabel}.',
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    );
  }
}

class _TierRow extends StatelessWidget {
  const _TierRow({
    required this.option,
    required this.available,
    required this.selected,
    required this.onSelect,
  });

  final SeatTier option;
  final int available;
  final bool selected;
  final VoidCallback onSelect;

  bool get _soldOut => available == 0;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: _soldOut ? null : onSelect,
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 3),
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 10),
        decoration: BoxDecoration(
          color: selected ? AppColors.primarySofter : AppColors.surface,
          borderRadius: BorderRadius.circular(AppRadius.md),
          border: Border.all(
            color: selected ? AppColors.primary : AppColors.hairline,
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            Icon(
              selected
                  ? Icons.radio_button_checked_rounded
                  : Icons.radio_button_unchecked_rounded,
              size: 19,
              color: _soldOut
                  ? AppColors.inkFaint
                  : (selected ? AppColors.primary : AppColors.inkFaint),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    option.label,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    _soldOut
                        ? 'Complet'
                        : '${dt(option.price)} • $available restantes',
                    style: TextStyle(
                      fontSize: 11,
                      color: _soldOut ? AppColors.danger : AppColors.inkSoft,
                    ),
                  ),
                ],
              ),
            ),
            if (_soldOut)
              const Tag(
                label: 'Épuisé',
                dense: true,
                foreground: AppColors.danger,
                background: AppColors.dangerSoft,
              ),
          ],
        ),
      ),
    );
  }
}

class _Stepper extends StatelessWidget {
  const _Stepper({
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
  });

  final int value;
  final int min;
  final int max;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.primarySofter,
        borderRadius: BorderRadius.circular(AppRadius.pill),
        border: Border.all(color: AppColors.hairline),
      ),
      child: Row(
        children: [
          _StepButton(
            icon: Icons.remove_rounded,
            enabled: value > min,
            onTap: () => onChanged(value - 1),
          ),
          SizedBox(
            width: 34,
            child: Text(
              '$value',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
            ),
          ),
          _StepButton(
            icon: Icons.add_rounded,
            filled: true,
            enabled: value < max,
            onTap: () => onChanged(value + 1),
          ),
        ],
      ),
    );
  }
}

class _StepButton extends StatelessWidget {
  const _StepButton({
    required this.icon,
    required this.enabled,
    required this.onTap,
    this.filled = false,
  });

  final IconData icon;
  final bool enabled;
  final VoidCallback onTap;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(3),
      child: Material(
        color: enabled
            ? (filled ? AppColors.primary : Colors.transparent)
            : Colors.transparent,
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: enabled ? onTap : null,
          child: Padding(
            padding: const EdgeInsets.all(7),
            child: Icon(
              icon,
              size: 17,
              color: enabled
                  ? (filled ? Colors.white : AppColors.primary)
                  : AppColors.inkFaint,
            ),
          ),
        ),
      ),
    );
  }
}

class _PaymentStep extends StatelessWidget {
  const _PaymentStep({
    required this.holder,
    required this.card,
    required this.expiry,
    required this.cvc,
    required this.phone,
    required this.method,
    required this.onMethod,
    required this.carrier,
    required this.onCarrier,
    required this.subtotal,
    required this.total,
    required this.isCard,
    required this.seats,
    required this.unitPrice,
  });

  final TextEditingController holder;
  final TextEditingController card;
  final TextEditingController expiry;
  final TextEditingController cvc;
  final TextEditingController phone;
  final String method;
  final ValueChanged<String> onMethod;
  final String carrier;
  final ValueChanged<String> onCarrier;
  final double subtotal;
  final double total;
  final bool isCard;
  final int seats;
  final double unitPrice;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Text(
                    'Coordonnées & Paiement',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
                  ),
                  const Spacer(),
                  const Tag(
                    label: 'Chiffré SSL',
                    icon: Icons.lock_rounded,
                    dense: true,
                    foreground: AppColors.success,
                    background: AppColors.successSoft,
                  ),
                ],
              ),
              const SizedBox(height: 14),
              if (subtotal > 0)
                Wrap(
                  spacing: 7,
                  runSpacing: 7,
                  children: [
                    for (final option in kPaymentMethods)
                      GestureDetector(
                        onTap: () => onMethod(option),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 160),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 11,
                            vertical: 7,
                          ),
                          decoration: BoxDecoration(
                            color: method == option
                                ? AppColors.primary
                                : AppColors.surface,
                            borderRadius: BorderRadius.circular(AppRadius.pill),
                            border: Border.all(
                              color: method == option
                                  ? AppColors.primary
                                  : AppColors.hairline,
                            ),
                          ),
                          child: Text(
                            option,
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: method == option
                                  ? Colors.white
                                  : AppColors.ink,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              const SizedBox(height: 16),
              const FieldLabel(
                label: 'Nom complet du titulaire',
                required: true,
              ),
              TextFormField(
                controller: holder,
                textCapitalization: TextCapitalization.words,
                validator: (v) => (v == null || v.trim().length < 3)
                    ? 'Nom du titulaire requis'
                    : null,
                decoration: const InputDecoration(
                  prefixIcon: Icon(Icons.person_rounded, size: 19),
                  hintText: 'Ex: Yassine Ben Salem',
                ),
              ),
              const SizedBox(height: 16),
              if (subtotal <= 0)
                Text(
                  'Événement gratuit : aucun paiement n\'est demandé.',
                  style: Theme.of(context).textTheme.bodySmall,
                )
              else if (isCard) ...[
                const FieldLabel(
                  label: 'Numéro de carte',
                  required: true,
                  hint: 'Environnement de test',
                ),
                TextFormField(
                  controller: card,
                  keyboardType: TextInputType.number,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    _CardGroupingFormatter(),
                  ],
                  validator: (v) => (v ?? '').replaceAll(' ', '').length != 16
                      ? '16 chiffres attendus'
                      : null,
                  decoration: const InputDecoration(
                    prefixIcon: Icon(Icons.credit_card_rounded, size: 19),
                    hintText: '•••• •••• •••• ••••',
                    suffixIcon: Icon(Icons.visibility_rounded, size: 18),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const FieldLabel(label: 'Expiration', required: true),
                          TextFormField(
                            controller: expiry,
                            keyboardType: TextInputType.datetime,
                            inputFormatters: [
                              FilteringTextInputFormatter.digitsOnly,
                              LengthLimitingTextInputFormatter(4),
                              _ExpiryFormatter(),
                            ],
                            validator: validateExpiry,
                            decoration: const InputDecoration(
                              hintText: 'MM / AA',
                              prefixIcon: Icon(
                                Icons.schedule_rounded,
                                size: 18,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const FieldLabel(label: 'CVV / CVC', required: true),
                          TextFormField(
                            controller: cvc,
                            keyboardType: TextInputType.number,
                            obscureText: true,
                            inputFormatters: [
                              FilteringTextInputFormatter.digitsOnly,
                              LengthLimitingTextInputFormatter(3),
                            ],
                            validator: (v) =>
                                (v ?? '').length != 3 ? '3 chiffres' : null,
                            decoration: const InputDecoration(
                              hintText: '•••',
                              prefixIcon: Icon(Icons.shield_rounded, size: 18),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ] else ...[
                const FieldLabel(
                  label: 'Numéro de téléphone',
                  required: true,
                  hint: '+216',
                ),
                TextFormField(
                  controller: phone,
                  keyboardType: TextInputType.phone,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(8),
                  ],
                  validator: (v) => (v ?? '').length != 8
                      ? '8 chiffres après l\'indicatif +216'
                      : null,
                  decoration: const InputDecoration(
                    prefixText: '+216  ',
                    prefixIcon: Icon(Icons.phone_iphone_rounded, size: 19),
                    hintText: 'XX XXX XXX',
                  ),
                ),
                if (PaymentService.isMobileMethod(method)) ...[
                  const SizedBox(height: 16),
                  CarrierField(value: carrier, onChanged: onCarrier),
                ],
                const SizedBox(height: 12),
                Text(
                  method == 'Paiement à l\'entrée'
                      ? 'Vous réglerez sur place au contrôle, au plus tard '
                            '${kGateHoldMargin.inMinutes} minutes avant le début. '
                            'Passé ce délai, les places sont remises en vente.'
                      : 'Vous recevrez une demande de confirmation sur votre '
                            'compte $method pour valider le paiement.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 12),
        AppCard(
          child: Column(
            children: [
              _TotalRow(
                label: 'Billets ($seats × ${dt(unitPrice)})',
                value: dt(subtotal),
              ),
              _TotalRow(
                label: 'Frais de service & billetterie',
                value: total > subtotal ? dt(kServiceFee) : 'Offerts',
                info: true,
              ),
              _TotalRow(label: 'TVA & taxes incluses (19%)', value: 'Inclus'),
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 10),
                child: Divider(height: 1),
              ),
              Row(
                children: [
                  const Text(
                    'Total à régler',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
                  ),
                  const Spacer(),
                  Text(
                    dt(total),
                    style: const TextStyle(
                      fontSize: 21,
                      fontWeight: FontWeight.w800,
                      color: AppColors.primary,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            const Icon(
              Icons.verified_user_rounded,
              size: 15,
              color: AppColors.success,
            ),
            const SizedBox(width: 7),
            Expanded(
              child: Text(
                'Paiement 100% sécurisé en Dinars Tunisiens',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

String? validateExpiry(String? value) {
  final raw = (value ?? '').replaceAll(RegExp(r'[^0-9]'), '');
  if (raw.length != 4) return 'MM / AA';
  final month = int.tryParse(raw.substring(0, 2)) ?? 0;
  final year = int.tryParse(raw.substring(2)) ?? 0;
  if (month < 1 || month > 12) return 'Mois invalide';
  final now = DateTime.now();
  final expiry = DateTime(2000 + year, month + 1, 0);
  if (expiry.isBefore(DateTime(now.year, now.month, 1))) return 'Carte expirée';
  return null;
}

class _TotalRow extends StatelessWidget {
  const _TotalRow({
    required this.label,
    required this.value,
    this.info = false,
  });

  final String label;
  final String value;
  final bool info;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(
            child: Row(
              children: [
                Flexible(
                  child: Text(
                    label,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.inkSoft,
                    ),
                  ),
                ),
                if (info) ...[
                  const SizedBox(width: 4),
                  Tooltip(
                    message: 'Frais EventHub : impression, contrôle QR et support client.',
                    child: Icon(
                      Icons.info_outline_rounded,
                      size: 13,
                      color: AppColors.inkFaint,
                    ),
                  ),
                ],
              ],
            ),
          ),
          Text(
            value,
            style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }
}

class _CardGroupingFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final digits = newValue.text.replaceAll(RegExp(r'\D'), '');
    final buffer = StringBuffer();
    for (var i = 0; i < digits.length && i < 16; i++) {
      if (i > 0 && i % 4 == 0) buffer.write(' ');
      buffer.write(digits[i]);
    }
    final formatted = buffer.toString();
    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
}

class _ExpiryFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final digits = newValue.text.replaceAll(RegExp(r'\D'), '');
    final tail = digits.length > 4 ? digits.substring(0, 4) : digits;
    final formatted = tail.length <= 2
        ? tail
        : '${tail.substring(0, 2)} / ${tail.substring(2)}';
    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
}

class _SuccessStep extends StatelessWidget {
  const _SuccessStep({
    required this.booking,
    required this.event,
    required this.onTicket,
  });

  final Booking booking;
  final AppEvent event;
  final VoidCallback onTicket;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        AppCard(
          color: AppColors.successSoft,
          border: Border.all(color: AppColors.success.withValues(alpha: 0.35)),
          shadows: null,
          child: Column(
            children: [
              Container(
                padding: const EdgeInsets.all(14),
                decoration: const BoxDecoration(
                  color: AppColors.success,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.check_rounded,
                  color: Colors.white,
                  size: 30,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                booking.total <= 0
                    ? 'Réservation gratuite confirmée'
                    : booking.status == BookingStatus.pending
                    ? 'Paiement à régler sur place'
                    : 'Paiement accepté',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                '${booking.seats} billet${booking.seats > 1 ? 's' : ''} réservé'
                '${booking.seats > 1 ? 's' : ''} pour ${event.venue}. '
                'Présentez le QR code à ${event.gateLabel.isEmpty ? 'l\'entrée' : event.gateLabel}.',
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 12, height: 1.45),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        TicketCard(
          booking: booking,
          event: event,
          compact: true,
          onTap: onTicket,
        ),
      ],
    );
  }
}

class _PaymentFooter extends StatelessWidget {
  const _PaymentFooter({
    required this.step,
    required this.total,
    required this.busy,
    required this.canAdvance,
    required this.onNext,
    this.onBack,
  });

  final int step;
  final double total;
  final bool busy;
  final bool canAdvance;
  final VoidCallback onNext;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    final label = switch (step) {
      0 => 'Continuer vers le paiement',
      1 => total <= 0 ? 'Confirmer la réservation' : 'Payer ${dt(total)}',
      _ => 'Voir mes billets',
    };

    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.hairline)),
        boxShadow: AppShadows.floating,
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  if (onBack != null) ...[
                    Padding(
                      padding: const EdgeInsets.only(right: 10),
                      child: GhostButton(
                        label: 'Retour',
                        icon: Icons.arrow_back_rounded,
                        expand: false,
                        onPressed: onBack!,
                      ),
                    ),
                    const SizedBox(width: 10),
                  ],
                  Expanded(
                    child: PrimaryButton(
                      label: label,
                      icon: step == 1
                          ? Icons.lock_rounded
                          : step == 2
                          ? Icons.confirmation_number_rounded
                          : Icons.arrow_forward_rounded,
                      loading: busy,
                      onPressed: canAdvance ? onNext : null,
                    ),
                  ),
                ],
              ),
              if (step == 1) ...[
                const SizedBox(height: 8),
                Text(
                  'En confirmant, vous acceptez les conditions de vente de cet événement.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 9.5,
                    color: AppColors.inkFaint,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Full e-ticket with the scannable QR code.
class TicketPage extends StatelessWidget {
  const TicketPage({super.key, required this.booking});

  final Booking booking;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final event = state.events.eventById(booking.eventId);
    if (event == null) {
      return const Scaffold(body: Center(child: Text('Billet introuvable')));
    }

    return Scaffold(
      backgroundColor: AppColors.canvas,
      appBar: AppBar(
        title: const Text('Mon Billet'),
        leading: IconButton(
          onPressed: () => Navigator.of(context).maybePop(),
          icon: const Icon(Icons.arrow_back_rounded),
        ),
        actions: [
          IconButton(
            onPressed: () => ScaffoldMessenger.of(context)
              ..hideCurrentSnackBar()
              ..showSnackBar(
                const SnackBar(content: Text('Billet partagé par SMS.')),
              ),
            icon: const Icon(Icons.ios_share_rounded, size: 20),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 6, 16, 28),
        children: [
          TicketCard(booking: booking, event: event),
          const SizedBox(height: 14),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SectionHeader(title: 'Consignes d\'accès'),
                const SizedBox(height: 8),
                for (final tip in [
                  'Arrivez 45 minutes avant l\'ouverture des portes.',
                  'Une pièce d\'identité peut être demandée au contrôle.',
                  'Les billets sont nominatifs et non transférables.',
                  'Le QR code est régénéré à chaque consultation.',
                ])
                  Padding(
                    padding: const EdgeInsets.only(bottom: 7),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          Icons.check_circle_rounded,
                          size: 15,
                          color: AppColors.success,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            tip,
                            style: const TextStyle(
                              fontSize: 12,
                              height: 1.4,
                              color: AppColors.inkSoft,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'Un souci ? Contactez le support EventHub au +216 71 000 000.',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}

/// The perforated ticket visual, reused by the reservation list and the
/// payment confirmation.
class TicketCard extends StatelessWidget {
  const TicketCard({
    super.key,
    required this.booking,
    required this.event,
    this.compact = false,
    this.onTap,
  });

  final Booking booking;
  final AppEvent event;
  final bool compact;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final qrData = 'EVENTHUB|${booking.ref}|${event.id}|${booking.seats}';

    return AppCard(
      padding: EdgeInsets.zero,
      onTap: onTap,
      child: Column(
        children: [
          EventHero(event: event, height: compact ? 74 : 108, badges: false),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 0),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    event.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      height: 1.25,
                    ),
                  ),
                ),
                BookingStatusTag(status: booking.status),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Row(
              children: [
                for (final entry in {
                  'Date':
                      '${eventDateLabel(event.startsAt)} • ${event.timeLabel}',
                  'Lieu': event.venue,
                  'Place': booking.tierLabel,
                }.entries)
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          entry.key.toUpperCase(),
                          style: const TextStyle(
                            fontSize: 8.5,
                            letterSpacing: 0.6,
                            fontWeight: FontWeight.w800,
                            color: AppColors.inkFaint,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          entry.value,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          CustomPaint(
            size: const Size(double.infinity, 1),
            painter: _PerforationPainter(),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
            child: Row(
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'RÉFÉRENCE',
                      style: TextStyle(
                        fontSize: 8.5,
                        letterSpacing: 0.6,
                        fontWeight: FontWeight.w800,
                        color: AppColors.inkFaint,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      booking.ref,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.4,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      booking.total <= 0
                          ? 'Gratuit'
                          : booking.status == BookingStatus.pending
                          ? 'À régler ${dt(booking.total)}'
                          : 'Payé ${dt(booking.total)}',
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primary,
                      ),
                    ),
                    if (booking.status == BookingStatus.pending) ...[
                      const SizedBox(height: 3),
                      Text(
                        'avant ${timeLabel(event.gateDeadline)}, le jour même',
                        style: const TextStyle(
                          fontSize: 10.5,
                          color: AppColors.warning,
                        ),
                      ),
                    ],
                    const SizedBox(height: 3),
                    Text(
                      booking.attendeeName,
                      style: const TextStyle(
                        fontSize: 10.5,
                        color: AppColors.inkSoft,
                      ),
                    ),
                  ],
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(AppRadius.md),
                    border: Border.all(color: AppColors.hairline),
                  ),
                  child: QrImageView(
                    data: qrData,
                    size: compact ? 72 : 104,
                    version: QrVersions.auto,
                    gapless: true,
                    eyeStyle: const QrEyeStyle(
                      eyeShape: QrEyeShape.square,
                      color: AppColors.primaryDark,
                    ),
                    dataModuleStyle: const QrDataModuleStyle(
                      dataModuleShape: QrDataModuleShape.square,
                      color: AppColors.ink,
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (state.auth.isOrganizer)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: const BoxDecoration(
                border: Border(top: BorderSide(color: AppColors.hairline)),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.storefront_rounded,
                    size: 14,
                    color: AppColors.primary,
                  ),
                  const SizedBox(width: 7),
                  Text(
                    'Contrôle spectateur : ${booking.seats} place(s)',
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppColors.inkSoft,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _PerforationPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawLine(
      Offset.zero,
      Offset(size.width, 0),
      Paint()
        ..color = AppColors.hairline
        ..strokeWidth = 1.4
        ..shader = null
        ..strokeCap = StrokeCap.round,
    );
    const dash = 6.0;
    for (var x = 0.0; x < size.width; x += dash * 2) {
      canvas.drawLine(
        Offset(x, 0),
        Offset(math.min(x + dash, size.width), 0),
        Paint()
          ..color = AppColors.inkFaint
          ..strokeWidth = 1.4
          ..strokeCap = StrokeCap.round,
      );
    }
  }

  @override
  bool shouldRepaint(_PerforationPainter old) => false;
}

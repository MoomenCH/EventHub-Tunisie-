import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../main.dart';
import '../../models/models.dart';
import '../../providers/app_providers.dart';
import '../../services/payment_service.dart';
import '../../services/seed_data.dart';
import '../../theme/app_theme.dart';
import '../../widgets/carrier_field.dart';
import '../../widgets/common.dart';
import '../../widgets/page_header.dart';
import '../shell/main_shell.dart' show goTab;
import 'booking_page.dart' show kServiceFee, validateExpiry;

/// Multi-event basket: several venues, one payment, one order reference.
class CartPage extends StatefulWidget {
  const CartPage({super.key});

  @override
  State<CartPage> createState() => _CartPageState();
}

class _CartPageState extends State<CartPage> {
  final _form = GlobalKey<FormState>();
  final _holder = TextEditingController();
  final _card = TextEditingController();
  final _expiry = TextEditingController();
  final _cvc = TextEditingController();
  final _phone = TextEditingController();

  String _method = kPaymentMethods.first;
  String _carrier = '';
  int _step = 0;
  bool _paying = false;
  Order? _order;

  bool _holderPrefilled = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_holderPrefilled) return;
    _holderPrefilled = true;
    _holder.text = AppScope.of(context).auth.displayName;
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

  double _subtotalOf(AppProviders state) => state.reservations.cartTotal;

  bool _isFree(AppProviders state) => _subtotalOf(state) <= 0;

  double _feeOf(AppProviders state) =>
      _isCard && !_isFree(state) ? kServiceFee : 0;

  double _totalOf(AppProviders state) => _subtotalOf(state) + _feeOf(state);

  void _fail(String message) {
    setState(() => _paying = false);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(message), backgroundColor: AppColors.danger),
      );
  }

  Future<void> _pay() async {
    if (!(_form.currentState?.validate() ?? false)) return;
    final state = AppScope.of(context);
    // Checked before charging: nobody pays for a seat that is gone.
    final problem = state.reservations.cartProblem(
      atGate: !_isFree(state) && PaymentService.isAtGate(_method),
    );
    if (problem != null) return _fail(problem);
    setState(() => _paying = true);

    final free = _isFree(state);
    final method = _method;
    var status = BookingStatus.confirmed;
    if (!free) {
      final outcome = await state.payment.pay(
        method: method,
        amount: _totalOf(state),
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

    final order = state.reservations.checkoutCart(
      attendeeName: _holder.text.trim(),
      paymentMethod: free ? 'Gratuit' : method,
      status: status,
    );
    if (order == null) return _fail('Ces places ne sont plus disponibles.');
    setState(() {
      _paying = false;
      _order = order;
      _step = 2;
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final cart = state.reservations.cart;
    final order = _order;

    return Scaffold(
      backgroundColor: AppColors.canvas,
      body: Column(
        children: [
          PageHeader(
            title: order == null ? 'Mon Panier' : 'Commande confirmée',
            subtitle: order == null
                ? '${cart.length} emplacement${cart.length > 1 ? 's' : ''}'
                : '${order.ref} • ${dt(order.total)}',
            actions: [
              if (order == null && cart.isNotEmpty)
                IconButton(
                  onPressed: () => state.reservations.clearCart(),
                  tooltip: 'Vider le panier',
                  icon: const Icon(Icons.delete_outline_rounded, size: 21),
                ),
            ],
          ),
          Expanded(
            child: switch (_step) {
              0 =>
                cart.isEmpty
                    ? const _EmptyCart()
                    : ListView(
                        padding: const EdgeInsets.fromLTRB(16, 6, 16, 18),
                        children: [
                          for (final line in cart)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: _CartLineCard(
                                line: line,
                                event: state.events.eventById(line.eventId),
                              ),
                            ),
                          _TotalsCard(
                            subtotal: _subtotalOf(state),
                            fee: _feeOf(state),
                            total: _totalOf(state),
                            seats: state.reservations.cartSeats,
                          ),
                        ],
                      ),
              1 => _PaymentForm(
                form: _form,
                holder: _holder,
                card: _card,
                expiry: _expiry,
                cvc: _cvc,
                phone: _phone,
                method: _method,
                isCard: _isCard,
                isFree: _isFree(state),
                onMethod: (value) => setState(() => _method = value),
                carrier: _carrier,
                onCarrier: (value) => setState(() => _carrier = value),
              ),
              _ => _OrderReceipt(order: order!, state: state),
            },
          ),
          _CartFooter(
            step: _step,
            seats: state.reservations.cartSeats,
            total: _totalOf(state),
            busy: _paying,
            enabled: _step != 0 || cart.isNotEmpty,
            onBack: _step == 1 ? () => setState(() => _step = 0) : null,
            onNext: () async {
              if (_step == 0) {
                final wasGuest = state.auth.isGuest;
                if (!await Nav.requireAccount(context) || !mounted) return;
                if (wasGuest) _holder.text = state.auth.displayName;
                final problem = state.reservations.cartProblem();
                if (problem != null) return _fail(problem);
                setState(() => _step = 1);
              } else if (_step == 1) {
                _pay();
              } else {
                Navigator.of(context).pop();
                goTab(context, forAttendee: 2);
              }
            },
          ),
        ],
      ),
    );
  }
}

class _CartLineCard extends StatelessWidget {
  const _CartLineCard({required this.line, required this.event});

  final CartLine line;
  final AppEvent? event;

  @override
  Widget build(BuildContext context) {
    final live = event;
    final state = AppScope.of(context);
    if (live == null) return const SizedBox.shrink();

    return AppCard(
      padding: const EdgeInsets.all(10),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(AppRadius.md),
                child: SizedBox(
                  height: 64,
                  width: 64,
                  child: EventHero(event: live, height: 64, badges: false),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      live.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                        height: 1.25,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${live.venue}, ${live.city}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.inkSoft,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Tag(label: line.tierLabel, dense: true),
                  ],
                ),
              ),
              IconButton(
                onPressed: () =>
                    state.reservations.removeFromCart(live.id, line.tierLabel),
                tooltip: "Retirer du panier",
                icon: const Icon(Icons.close_rounded, size: 18),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Text(
                dt(line.unitPrice),
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w800,
                  color: AppColors.primary,
                ),
              ),
              const Spacer(),
              _SeatStepper(
                line: line,
                maxSeats: _maxSeats(live),
                onChanged: (seats) => state.reservations.setCartSeats(
                  live.id,
                  line.tierLabel,
                  seats,
                ),
              ),
              const SizedBox(width: 10),
              SizedBox(
                width: 66,
                child: Text(
                  dt(line.total),
                  textAlign: TextAlign.end,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  int _maxSeats(AppEvent event) =>
      event.availableIn(line.tierLabel).clamp(1, kMaxSeatsPerLine);
}

class _SeatStepper extends StatelessWidget {
  const _SeatStepper({
    required this.line,
    required this.maxSeats,
    required this.onChanged,
  });

  final CartLine line;
  final int maxSeats;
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
            enabled: true,
            onTap: () => onChanged(line.seats - 1),
          ),
          SizedBox(
            width: 30,
            child: Text(
              '${line.seats}',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
            ),
          ),
          _StepButton(
            icon: Icons.add_rounded,
            filled: true,
            enabled: line.seats < maxSeats,
            onTap: () => onChanged(line.seats + 1),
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
            padding: const EdgeInsets.all(6),
            child: Icon(
              icon,
              size: 16,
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

class _TotalsCard extends StatelessWidget {
  const _TotalsCard({
    required this.subtotal,
    required this.fee,
    required this.total,
    required this.seats,
  });

  final double subtotal;
  final double fee;
  final double total;
  final int seats;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(
        children: [
          _TotalRow(
            label: '$seats billet${seats > 1 ? 's' : ''} dans le panier',
            value: dt(subtotal),
          ),
          _TotalRow(
            label: 'Frais de service',
            value: fee == 0 ? 'Offerts' : dt(fee),
          ),
          _TotalRow(label: 'TVA 19% incluse', value: 'Inclus'),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 10),
            child: Divider(height: 1),
          ),
          Row(
            children: [
              const Text(
                'Total',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
              ),
              const Spacer(),
              Text(
                dt(total),
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: AppColors.primary,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _TotalRow extends StatelessWidget {
  const _TotalRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(fontSize: 12, color: AppColors.inkSoft),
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

class _PaymentForm extends StatelessWidget {
  const _PaymentForm({
    required this.form,
    required this.holder,
    required this.card,
    required this.expiry,
    required this.cvc,
    required this.phone,
    required this.method,
    required this.isCard,
    required this.isFree,
    required this.onMethod,
    required this.carrier,
    required this.onCarrier,
  });

  final GlobalKey<FormState> form;
  final TextEditingController holder;
  final TextEditingController card;
  final TextEditingController expiry;
  final TextEditingController cvc;
  final TextEditingController phone;
  final String method;
  final bool isCard;
  final bool isFree;
  final ValueChanged<String> onMethod;
  final String carrier;
  final ValueChanged<String> onCarrier;

  @override
  Widget build(BuildContext context) {
    return Form(
      key: form,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 6, 16, 18),
        children: [
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Paiement groupé',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 12),
                if (!isFree)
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
                              borderRadius: BorderRadius.circular(
                                AppRadius.pill,
                              ),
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
                const FieldLabel(label: 'Titulaire', required: true),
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
                if (isFree) ...[
                  const SizedBox(height: 12),
                  Text(
                    'Panier gratuit : aucun paiement n\'est demandé.',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ] else if (isCard) ...[
                  const SizedBox(height: 16),
                  const FieldLabel(label: 'Numéro de carte', required: true),
                  TextFormField(
                    controller: card,
                    keyboardType: TextInputType.number,
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                      LengthLimitingTextInputFormatter(16),
                    ],
                    validator: (v) =>
                        (v ?? '').length != 16 ? '16 chiffres attendus' : null,
                    decoration: const InputDecoration(
                      prefixIcon: Icon(Icons.credit_card_rounded, size: 19),
                      hintText: '•••• •••• •••• ••••',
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
                            const FieldLabel(
                              label: 'Expiration',
                              required: true,
                            ),
                            TextFormField(
                              controller: expiry,
                              keyboardType: TextInputType.datetime,
                              inputFormatters: [
                                FilteringTextInputFormatter.digitsOnly,
                                LengthLimitingTextInputFormatter(4),
                              ],
                              validator: validateExpiry,
                              decoration: const InputDecoration(
                                hintText: 'MM/AA',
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
                            const FieldLabel(label: 'CVV', required: true),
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
                                prefixIcon: Icon(
                                  Icons.shield_rounded,
                                  size: 18,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ] else ...[
                  const SizedBox(height: 16),
                  const FieldLabel(
                    label: 'Numéro de téléphone',
                    required: true,
                  ),
                  TextFormField(
                    controller: phone,
                    keyboardType: TextInputType.phone,
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                      LengthLimitingTextInputFormatter(8),
                    ],
                    validator: (v) =>
                        (v ?? '').length != 8 ? '8 chiffres après +216' : null,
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
                ],
              ],
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'Un seul prélèvement pour tout le panier. Chaque événement reçoit '
            'son propre billet, regroupé sous la même référence de commande.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}

class _OrderReceipt extends StatelessWidget {
  const _OrderReceipt({required this.order, required this.state});

  final Order order;
  final AppProviders state;

  @override
  Widget build(BuildContext context) {
    final bookings = order.bookingIds
        .map(state.reservations.bookingById)
        .whereType<Booking>()
        .toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 18),
      children: [
        AppCard(
          color: AppColors.successSoft,
          border: Border.all(color: AppColors.success.withValues(alpha: 0.35)),
          shadows: null,
          child: Row(
            children: [
              const Icon(
                Icons.check_circle_rounded,
                size: 26,
                color: AppColors.success,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Commande ${order.ref}',
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${bookings.length} événement(s) • '
                      '${order.total <= 0
                          ? 'gratuit'
                          : bookings.any((b) => b.status == BookingStatus.pending)
                          ? '${dt(order.total)} à régler sur place'
                          : '${dt(order.total)} réglés par ${order.paymentMethod}'}',
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: AppColors.inkSoft,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        for (final booking in bookings)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: _ReceiptRow(booking: booking),
          ),
      ],
    );
  }
}

class _ReceiptRow extends StatelessWidget {
  const _ReceiptRow({required this.booking});

  final Booking booking;

  @override
  Widget build(BuildContext context) {
    final event = AppScope.of(context).events.eventById(booking.eventId);
    if (event == null) return const SizedBox.shrink();

    return AppCard(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      onTap: () => Nav.toTicket(context, booking),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  event.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  '${booking.seats} place${booking.seats > 1 ? 's' : ''} • ${booking.ref}',
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.inkSoft,
                  ),
                ),
              ],
            ),
          ),
          Text(
            dt(booking.total),
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w800,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(width: 6),
          const Icon(Icons.chevron_right_rounded, size: 20),
        ],
      ),
    );
  }
}

class _EmptyCart extends StatelessWidget {
  const _EmptyCart();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(30),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(18),
              decoration: const BoxDecoration(
                color: AppColors.primarySoft,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.shopping_bag_outlined,
                size: 32,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Votre panier est vide',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 6),
            Text(
              'Ajoutez des événements depuis le fil pour régler plusieurs '
              'billets en une seule commande.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}

class _CartFooter extends StatelessWidget {
  const _CartFooter({
    required this.step,
    required this.seats,
    required this.total,
    required this.busy,
    required this.enabled,
    required this.onNext,
    this.onBack,
  });

  final int step;
  final int seats;
  final double total;
  final bool busy;
  final bool enabled;
  final VoidCallback onNext;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    final label = switch (step) {
      0 => 'Passer au paiement',
      1 => total <= 0 ? 'Confirmer la commande' : 'Payer ${dt(total)}',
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
          child: Row(
            children: [
              if (onBack != null) ...[
                Padding(
                  padding: const EdgeInsets.only(right: 10),
                  child: GhostButton(
                    label: 'Retour',
                    icon: Icons.arrow_back_rounded,
                    expand: false,
                    compact: true,
                    onPressed: onBack!,
                  ),
                ),
              ],
              if (step == 0 && seats > 0)
                Padding(
                  padding: const EdgeInsets.only(right: 10),
                  child: Text(
                    dt(total),
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: AppColors.primary,
                    ),
                  ),
                ),
              Expanded(
                child: PrimaryButton(
                  key: const ValueKey('cart-checkout'),
                  label: label,
                  icon: step == 1
                      ? Icons.lock_rounded
                      : step == 2
                      ? Icons.confirmation_number_rounded
                      : Icons.arrow_forward_rounded,
                  loading: busy,
                  compact: true,
                  onPressed: enabled && !busy ? onNext : null,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

enum PaymentStatus { approved, declined, awaitingOnSite }

class PaymentResult {
  const PaymentResult({
    required this.status,
    required this.reference,
    required this.message,
  });

  final PaymentStatus status;
  final String reference;
  final String message;

  bool get isApproved => status == PaymentStatus.approved;
  bool get isAwaitingOnSite => status == PaymentStatus.awaitingOnSite;
}

/// Simulated gateway: no Stripe/PayPal sandbox in this demo, but the same
/// rules (validation, refusal, reference, latency) are exercised here.
class PaymentService {
  const PaymentService();

  /// Test card that always fails, mirroring the usual sandbox convention.
  static const declinedCard = '4000000000000002';

  static String digits(String value) => value.replaceAll(RegExp(r'\D'), '');

  static bool isCardUsable(String number, String holder) =>
      digits(number).length == 16 && holder.trim().length >= 3;

  static bool isMobileUsable(String phone) => digits(phone).length == 8;

  /// Methods that go through a phone number and its operator.
  static bool isMobileMethod(String method) =>
      method == 'Konnect' || method == 'GDA';

  static bool isAtGate(String method) => method == 'Paiement à l\'entrée';

  Future<PaymentResult> pay({
    required String method,
    required double amount,
    String cardNumber = '',
    String cardHolder = '',
    String phone = '',
    String carrier = '',
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 700));

    if (amount <= 0) {
      return const PaymentResult(
        status: PaymentStatus.declined,
        reference: '',
        message: 'Montant de la commande invalide',
      );
    }

    if (isAtGate(method)) {
      return PaymentResult(
        status: PaymentStatus.awaitingOnSite,
        reference: _reference('SUR'),
        message:
            'Règlement à effectuer à l\'entrée sur présentation du QR code.',
      );
    }

    if (isMobileMethod(method)) {
      if (carrier.isEmpty) {
        return const PaymentResult(
          status: PaymentStatus.declined,
          reference: '',
          message: 'Opérateur mobile requis',
        );
      }
      if (!isMobileUsable(phone)) {
        return const PaymentResult(
          status: PaymentStatus.declined,
          reference: '',
          message: 'Numéro mobile invalide (8 chiffres)',
        );
      }
      return PaymentResult(
        status: PaymentStatus.approved,
        reference: _reference(method == 'Konnect' ? 'KNT' : 'GDA'),
        message: 'Paiement $method confirmé',
      );
    }

    if (!isCardUsable(cardNumber, cardHolder)) {
      return const PaymentResult(
        status: PaymentStatus.declined,
        reference: '',
        message: 'Carte ou titulaire invalide',
      );
    }
    if (digits(cardNumber) == declinedCard) {
      return const PaymentResult(
        status: PaymentStatus.declined,
        reference: '',
        message: 'Carte refusée par la banque',
      );
    }
    return PaymentResult(
      status: PaymentStatus.approved,
      reference: _reference('CB'),
      message: 'Paiement par carte accepté',
    );
  }

  String _reference(String prefix) {
    final tail = (DateTime.now().millisecondsSinceEpoch % 1000000)
        .toString()
        .padLeft(6, '0');
    return '$prefix-$tail';
  }
}

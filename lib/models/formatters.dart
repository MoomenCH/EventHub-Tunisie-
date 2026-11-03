/// French formatting helpers shared across the app.
String dt(double amount) =>
    amount == amount.roundToDouble()
    ? '${amount.toStringAsFixed(0)} DT'
    : '${amount.toStringAsFixed(2).replaceAll('.', ',')} DT';

String eventDateLabel(DateTime d) {
  const days = ['Lun', 'Mar', 'Mer', 'Jeu', 'Ven', 'Sam', 'Dim'];
  const months = [
    'Jan',
    'Fév',
    'Mar',
    'Avr',
    'Mai',
    'Juin',
    'Juil',
    'Août',
    'Sep',
    'Oct',
    'Nov',
    'Déc',
  ];
  return '${days[d.weekday - 1]} ${d.day} ${months[d.month - 1]} ${d.year}';
}

String timeLabel(DateTime d) {
  final hour = d.hour.toString().padLeft(2, '0');
  final minute = d.minute.toString().padLeft(2, '0');
  return '$hour:$minute';
}

String relativeDays(DateTime d) {
  final diff = d.difference(DateTime.now()).inDays;
  if (diff < 0) return 'Terminé';
  if (diff == 0) return "Aujourd'hui";
  if (diff == 1) return 'Demain';
  return 'Dans $diff jours';
}

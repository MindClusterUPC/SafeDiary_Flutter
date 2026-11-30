import 'package:intl/intl.dart';

/// Agenda civil dates are always in America/Lima (UTC-5), regardless of device timezone.
DateTime inLima(DateTime instant) =>
    instant.toUtc().subtract(const Duration(hours: 5));
DateTime limaToday([DateTime? now]) {
  final d = inLima(now ?? DateTime.now());
  return DateTime(d.year, d.month, d.day);
}

DateTime limaInstant(DateTime date, [int hour = 0, int minute = 0]) =>
    DateTime.utc(date.year, date.month, date.day, hour + 5, minute);
bool sameLimaDay(DateTime instant, DateTime date) {
  final d = inLima(instant);
  return d.year == date.year && d.month == date.month && d.day == date.day;
}

String isoDay(DateTime date) => DateFormat('yyyy-MM-dd').format(date);
String dayLabel(DateTime date) => DateFormat('EEEE d', 'es').format(date);
String fullDay(DateTime date) =>
    DateFormat("EEEE d 'de' MMMM", 'es').format(date);
String hourLabel(DateTime instant) =>
    DateFormat('HH:mm').format(inLima(instant));
String appointmentLabel(DateTime instant) =>
    '${DateFormat('d MMM', 'es').format(inLima(instant))} · ${hourLabel(instant)}';
String money(double amount, [String currency = 'PEN']) =>
    '${currency == 'PEN' ? 'S/' : currency} ${NumberFormat('#,##0.00', 'es_PE').format(amount)}';

String statusLabel(String status) =>
    const {
      'PENDING': 'Pendiente',
      'ACCEPTED': 'Contacto abierto',
      'REJECTED': 'No aceptada',
      'CLOSED': 'Cerrada',
      'REQUESTED': 'Horario propuesto',
      'HELD': 'Reserva temporal',
      'CONFIRMED': 'Cita confirmada',
      'CANCELLED': 'Cancelada',
      'EXPIRED': 'Reserva vencida',
      'COMPLETED': 'Completada',
      'IN_PROGRESS': 'En atención',
      'SCHEDULED': 'Programada',
      'NOT_STARTED': 'Por iniciar',
      'NO_SHOW': 'No asistió',
      'FREE': 'Libre',
      'UNAVAILABLE': 'No disponible',
      'APPROVED': 'Verificada',
      'DRAFT': 'Borrador',
      'PUBLISHED': 'Publicada',
      'HIDDEN': 'Oculta',
    }[status] ??
    status;

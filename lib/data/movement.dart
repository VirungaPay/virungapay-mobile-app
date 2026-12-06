import 'models/models.dart';

class TransactionRow {
  const TransactionRow({
    required this.id,
    required this.kind,
    this.invoice,
    required this.when,
    required this.what,
    required this.between,
    required this.amount,
    required this.at,
  });

  final String id;
  final String kind;
  final String? invoice;
  final String when;
  final String what;
  final String between;
  final String amount;
  final int at;
}

List<TransactionRow> transactionRows(List<Payment> payments) {
  final used = <String>{};
  final rows = <TransactionRow>[];
  final sorted = [...payments]
    ..sort((a, b) {
      final aAt = DateTime.tryParse(a.createdAt)?.millisecondsSinceEpoch ?? 0;
      final bAt = DateTime.tryParse(b.createdAt)?.millisecondsSinceEpoch ?? 0;
      return bAt.compareTo(aAt);
    });

  for (final payment in sorted) {
    if (used.contains(payment.id)) continue;
    if (payment.kind == 'conversion' && payment.direction == 'out') {
      Payment? arrived;
      for (final other in sorted) {
        if (used.contains(other.id) || other.id == payment.id) continue;
        if (other.kind != 'conversion' || other.direction != 'in' || other.currency == payment.currency) {
          continue;
        }
        final a = DateTime.tryParse(other.createdAt);
        final b = DateTime.tryParse(payment.createdAt);
        if (a == null || b == null) continue;
        if (a.difference(b).inMilliseconds.abs() <= 5000) {
          arrived = other;
          break;
        }
      }
      if (arrived != null) {
        used
          ..add(arrived.id)
          ..add(payment.id);
        rows.add(
          TransactionRow(
            id: payment.id,
            kind: 'conversion',
            when: _when(payment.createdAt),
            what: 'Exchange',
            between: '${payment.currency} wallet to ${arrived.currency} wallet',
            amount: '${payment.currency} ${payment.amount} → ${arrived.currency} ${arrived.amount}',
            at: DateTime.tryParse(payment.createdAt)?.millisecondsSinceEpoch ?? 0,
          ),
        );
        continue;
      }
    }
    used.add(payment.id);
    final inbound = payment.direction == 'in';
    rows.add(
      TransactionRow(
        id: payment.id,
        kind: payment.kind,
        invoice: payment.invoiceNumber,
        when: _when(payment.createdAt),
        what: _label(payment.kind, payment.direction),
        between: inbound
            ? '${payment.counterparty ?? 'Someone'} to ${payment.currency} wallet'
            : '${payment.currency} wallet to ${payment.counterparty ?? 'Someone'}',
        amount: '${inbound ? 'In' : 'Out'} ${payment.currency} ${payment.amount}',
        at: DateTime.tryParse(payment.createdAt)?.millisecondsSinceEpoch ?? 0,
      ),
    );
  }
  rows.sort((a, b) => b.at.compareTo(a.at));
  return rows;
}

String _label(String kind, String direction) {
  if (kind == 'collection') return 'Collection';
  if (kind == 'withdraw') return 'Withdrawal';
  if (kind == 'p2p') return direction == 'in' ? 'Tip in' : 'Tip out';
  if (kind == 'send') return direction == 'in' ? 'Received' : 'Sent';
  if (kind == 'conversion') return 'Exchange';
  return direction == 'in' ? 'Money in' : 'Money out';
}

String _when(String value) {
  final date = DateTime.tryParse(value);
  if (date == null) return value;
  const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
  final hour = date.hour.toString().padLeft(2, '0');
  final minute = date.minute.toString().padLeft(2, '0');
  return '${date.day} ${months[date.month - 1]}, $hour:$minute';
}

String touristTitleFor(TransactionRow row) {
  if (row.kind == 'collection') return 'Card top-up';
  if (row.kind == 'p2p') return row.invoice == 'service' ? 'Payment' : 'Tip';
  if (row.kind == 'withdraw') return 'Mobile money';
  return row.what;
}

bool touristMatches(TransactionRow row, String filter) {
  if (filter == 'all') return true;
  if (filter == 'collection') return row.kind == 'collection';
  if (filter == 'wallet') return row.kind == 'conversion' || row.kind == 'p2p' || row.kind == 'send';
  return row.kind != 'collection' && row.kind != 'conversion' && row.kind != 'p2p';
}

String touristEmptyCopy(String filter) {
  if (filter == 'collection') return 'No card top-ups yet.';
  if (filter == 'wallet') return 'No tips or payments yet.';
  if (filter == 'other') return 'No mobile money sends yet.';
  return 'No transactions yet.';
}

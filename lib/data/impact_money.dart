import 'impact_models.dart';

const roundupMaxMinor = 2000; // PLACEHOLDER
const roundupDefaultMinor = 1000;

int sumLinesMinor(List<ReceiptLine> lines) {
  var sum = 0;
  for (final line in lines) {
    sum += line.amountMinor;
  }
  return sum;
}

bool linesMatchTotal(List<ReceiptLine> lines, int totalMinor) {
  return sumLinesMinor(lines) == totalMinor;
}

int suggestedRoundupMinor(int tipTotalMinor, {int cap = roundupMaxMinor}) {
  if (tipTotalMinor <= 0) {
    return roundupDefaultMinor < cap ? roundupDefaultMinor : cap;
  }
  final nextThousand = ((tipTotalMinor + 999) ~/ 1000) * 1000;
  final delta = nextThousand - tipTotalMinor;
  if (delta <= 0) {
    return roundupDefaultMinor < cap ? roundupDefaultMinor : cap;
  }
  return delta < cap ? delta : cap;
}

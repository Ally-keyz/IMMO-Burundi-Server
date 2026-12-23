/// Burundi mobile-money number handling.
///
/// The website ships `formatMsisdn` and `isValidBurundiMsisdn`
/// (`apps/web/src/lib/msisdn.ts`); both are reproduced here so validation
/// messages and the formatted input match the web app exactly.
library;

import 'package:flutter/services.dart';

/// Normalises anything the user typed into a bare 8-digit national number.
///
/// Accepts and discards a `+` prefix, an international `00` prefix, a `257`
/// country code, a leading national `0`, spaces, dots, dashes and parentheses.
///
///     '+257 79 11 10 01' -> '79111001'
///     '00257 79 11 10 01' -> '79111001'
///     '079 11 10 01'     -> '79111001'
///     '79 11 10 01'      -> '79111001'
String normalizeMsisdn(String input) {
  String digits = input.replaceAll(RegExp(r'[^0-9]'), '');
  // Strip the international dialling prefix `00` and the `257` country code in
  // either order, then any remaining national `0` prefixes. This covers every
  // shape a phone's contact card or keypad can produce.
  while (digits.startsWith('00')) {
    digits = digits.substring(2);
  }
  if (digits.startsWith('257')) digits = digits.substring(3);
  while (digits.startsWith('0')) {
    digits = digits.substring(1);
  }
  return digits;
}

/// Groups the digits as the website does: `79 11 10 01`.
///
/// The digits are normalized first, so a stored `+257…` number is shown as its
/// national form. Live typing uses [_group] directly instead, so it can keep the
/// leading `0` or `257` the user is still entering.
String formatMsisdn(String input) => _group(normalizeMsisdn(input));

/// Inserts a space every two digits: `79111001` → `79 11 10 01`.
String _group(String digits) {
  final StringBuffer out = StringBuffer();
  for (int i = 0; i < digits.length; i++) {
    if (i > 0 && i.isEven) out.write(' ');
    out.write(digits[i]);
  }
  return out.toString();
}

/// Burundi uses a closed 8-digit national plan (no trunk prefix): `79 11 10 01`.
///
/// Only the national length is enforced. The exact mobile/fixed prefix changes
/// over time (ARCT keeps assigning new blocks), so a real subscriber must never
/// be rejected just because their prefix isn't in a hard-coded list.
bool isValidBurundiMsisdn(String input) => normalizeMsisdn(input).length == 8;

/// Live input formatter: removes everything that is not a digit, caps the raw
/// digits at [maxDigits] and regroups them in pairs.
///
/// Crucially it does **not** run [normalizeMsisdn] while typing. Doing so ate a
/// leading `0` the instant it was typed and stopped at 8 digits, so a local
/// `079…` or a pasted `+257…` number could never be entered. The stripping
/// still happens when the value is validated and sent, so the API still
/// receives the bare national number.
class MsisdnFormatter extends TextInputFormatter {
  const MsisdnFormatter({this.maxDigits = 15});

  /// Enough for an international `00` + `257` + the 8 national digits, with
  /// room for a leading `0`.
  final int maxDigits;

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final String digits = newValue.text.replaceAll(RegExp(r'[^0-9]'), '');
    final String capped = digits.length > maxDigits
        ? digits.substring(0, maxDigits)
        : digits;
    final String grouped = _group(capped);
    // The caret goes to the end: while a formatter is re-grouping the value
    // underneath it, any other position lands in the wrong place.
    return TextEditingValue(
      text: grouped,
      selection: TextSelection.collapsed(offset: grouped.length),
    );
  }
}

/// The bare 8-digit national number, which is what the payment endpoint wants.
///
/// `normalizeMsisdn` keeps the country code because a saved contact number needs
/// it; a mobile-money payer number is matched against the operator's records
/// nationally, so the code is stripped here rather than at every call site.
String nationalMsisdn(String input) {
  final String digits = normalizeMsisdn(input);
  return digits.startsWith('257') ? digits.substring(3) : digits;
}

class NumberToWords {
  static const _ones = [
    '', 'One', 'Two', 'Three', 'Four', 'Five', 'Six', 'Seven', 'Eight', 'Nine',
    'Ten', 'Eleven', 'Twelve', 'Thirteen', 'Fourteen', 'Fifteen', 'Sixteen',
    'Seventeen', 'Eighteen', 'Nineteen',
  ];
  static const _tens = [
    '', '', 'Twenty', 'Thirty', 'Forty', 'Fifty', 'Sixty', 'Seventy', 'Eighty', 'Ninety',
  ];

  static String convert(double amount) {
    if (amount == 0) return 'Zero Rupees Only';

    final rupees = amount.truncate();
    final paise = ((amount - rupees) * 100).round();

    String result = _convertInteger(rupees);
    result = '$result Rupees';

    if (paise > 0) {
      result = '$result and ${_convertInteger(paise)} Paise';
    }

    return '$result Only';
  }

  static String _convertInteger(int n) {
    if (n == 0) return '';
    if (n < 0) return 'Minus ${_convertInteger(-n)}';

    final parts = <String>[];

    if (n >= 10000000) {
      parts.add('${_convertInteger(n ~/ 10000000)} Crore');
      n %= 10000000;
    }
    if (n >= 100000) {
      parts.add('${_convertInteger(n ~/ 100000)} Lakh');
      n %= 100000;
    }
    if (n >= 1000) {
      parts.add('${_convertInteger(n ~/ 1000)} Thousand');
      n %= 1000;
    }
    if (n >= 100) {
      parts.add('${_convertInteger(n ~/ 100)} Hundred');
      n %= 100;
    }
    if (n > 0) {
      if (n < 20) {
        parts.add(_ones[n]);
      } else {
        var s = _tens[n ~/ 10];
        if (n % 10 > 0) s = '$s ${_ones[n % 10]}';
        parts.add(s);
      }
    }

    return parts.join(' ');
  }
}

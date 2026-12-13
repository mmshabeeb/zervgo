/// Shared Indian validation rules from ZervGo Platform Workflows & Logic (Section 17).
class ZervGoValidators {
  ZervGoValidators._();

  static final RegExp _indianMobileRe = RegExp(r'^[6-9]\d{9}$');
  static final RegExp _nameRe = RegExp(r'^[A-Za-z .\-]{2,60}$');

  static bool isValidIndianMobile(String raw) {
    final digits = raw.replaceAll(RegExp(r'\s+'), '');
    return _indianMobileRe.hasMatch(digits);
  }

  static bool isValidName(String raw) => _nameRe.hasMatch(raw.trim());

  static bool isValidAbout(String raw) {
    final len = raw.trim().length;
    return len >= 30 && len <= 400;
  }

  static bool isValidExperience(int years) => years >= 0 && years <= 50;

  /// Verhoeff checksum table for 12-digit Indian Aadhaar validation.
  static const List<List<int>> _d = [
    [0, 1, 2, 3, 4, 5, 6, 7, 8, 9],
    [1, 2, 3, 4, 0, 6, 7, 8, 9, 5],
    [2, 3, 4, 0, 1, 7, 8, 9, 5, 6],
    [3, 4, 0, 1, 2, 8, 9, 5, 6, 7],
    [4, 0, 1, 2, 3, 9, 5, 6, 7, 8],
    [5, 9, 8, 7, 6, 0, 4, 3, 2, 1],
    [6, 5, 9, 8, 7, 1, 0, 4, 3, 2],
    [7, 6, 5, 9, 8, 2, 1, 0, 4, 3],
    [8, 7, 6, 5, 9, 3, 2, 1, 0, 4],
    [9, 8, 7, 6, 5, 4, 3, 2, 1, 0],
  ];

  static const List<List<int>> _p = [
    [0, 1, 2, 3, 4, 5, 6, 7, 8, 9],
    [1, 5, 7, 6, 2, 8, 3, 0, 9, 4],
    [5, 8, 0, 3, 7, 9, 6, 1, 4, 2],
    [8, 9, 1, 6, 0, 4, 3, 5, 2, 7],
    [9, 4, 5, 3, 1, 2, 6, 8, 7, 0],
    [4, 2, 8, 6, 5, 7, 3, 9, 0, 1],
    [2, 7, 9, 3, 8, 0, 6, 4, 1, 5],
    [7, 0, 4, 6, 9, 1, 3, 2, 5, 8],
  ];

  static bool isValidAadhaar(String raw) {
    final digits = raw.replaceAll(RegExp(r'\s+'), '');
    if (!RegExp(r'^\d{12}$').hasMatch(digits)) return false;
    var c = 0;
    for (var i = 0; i < digits.length; i++) {
      final num = int.parse(digits[digits.length - 1 - i]);
      c = _d[c][_p[i % 8][num]];
    }
    return c == 0;
  }

  static String maskAadhaar(String raw) {
    final digits = raw.replaceAll(RegExp(r'\s+'), '');
    if (digits.length < 4) return 'XXXX XXXX XXXX';
    return 'XXXX XXXX ${digits.substring(digits.length - 4)}';
  }

  /// Half-up rounding from integer paise to whole INR string (BR-PRICE-03).
  static String formatInr(int paise) {
    final neg = paise < 0;
    final whole = (paise.abs() + 50) ~/ 100;
    final str = whole.toString();
    final buf = StringBuffer();
    if (str.length <= 3) {
      buf.write(str);
    } else {
      final last3 = str.substring(str.length - 3);
      var rest = str.substring(0, str.length - 3);
      final chunks = <String>[];
      while (rest.length > 2) {
        chunks.insert(0, rest.substring(rest.length - 2));
        rest = rest.substring(0, rest.length - 2);
      }
      if (rest.isNotEmpty) chunks.insert(0, rest);
      buf.write('${chunks.join(',')},$last3');
    }
    return '${neg ? '−' : ''}₹${buf.toString()}';
  }
}

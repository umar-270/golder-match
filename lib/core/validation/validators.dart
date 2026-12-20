import 'package:flutter/services.dart';

/// Each validator returns the message to show under the field, or null when valid.
class Validators {
  static final _email = RegExp(r'^[A-Za-z0-9._%+-]+@[A-Za-z0-9-]+(\.[A-Za-z0-9-]+)*\.[A-Za-z]{2,}$');
  static final _phone = RegExp(r'^\+?\d{10,15}$');
  static final _name = RegExp(r"^[\p{L}\p{M}][\p{L}\p{M} .'-]*$", unicode: true);

  static String? email(String? v) {
    final s = (v ?? '').trim();
    if (s.isEmpty) return 'Enter your email';
    return _email.hasMatch(s) && !s.contains('..') ? null : 'Enter a valid email address';
  }

  static String? phone(String? v) {
    final s = (v ?? '').replaceAll(RegExp(r'[\s-]'), '');
    if (s.isEmpty) return 'Enter your phone number';
    return _phone.hasMatch(s) ? null : 'Enter 10 to 15 digits, with country code';
  }

  /// Sign-in accepts either.
  static String? identifier(String? v) {
    final s = (v ?? '').trim();
    if (s.isEmpty) return 'Enter your email or phone number';
    if (s.contains(RegExp('[A-Za-z@]'))) return email(s);
    return phone(s);
  }

  /// Lower-case email, or digits only for a phone number.
  static String normalizeIdentifier(String v) {
    final s = v.trim();
    return s.contains('@') ? s.toLowerCase() : s.replaceAll(RegExp(r'[\s-]'), '');
  }

  static String? password(String? v) {
    final s = v ?? '';
    if (s.isEmpty) return 'Enter a password';
    if (s.length < 8) return 'Use at least 8 characters';
    if (s.length > 64) return 'Use at most 64 characters';
    if (!s.contains(RegExp('[A-Z]')) || !s.contains(RegExp('[a-z]'))) return 'Add upper and lower case letters';
    if (!s.contains(RegExp(r'\d'))) return 'Add a number';
    return null;
  }

  /// 0 (empty) to 4 (strong).
  static int passwordStrength(String s) => s.isEmpty
      ? 0
      : [
          s.length >= 8,
          s.contains(RegExp('[A-Z]')) && s.contains(RegExp('[a-z]')),
          s.contains(RegExp(r'\d')),
          s.contains(RegExp(r'[^A-Za-z0-9]')) || s.length >= 12,
        ].where((ok) => ok).length.clamp(1, 4);

  static String? otp(String? v) => RegExp(r'^\d{6}$').hasMatch(v ?? '') ? null : 'Enter the 6-digit code';

  static String? name(String? v) {
    final s = (v ?? '').trim();
    if (s.isEmpty) return 'Enter your name';
    if (s.length < 2) return 'Use at least 2 characters';
    if (s.length > 30) return 'Use at most 30 characters';
    return _name.hasMatch(s) ? null : 'Use letters only';
  }

  static const aboutMin = 10, aboutMax = 150;

  static String? about(String? v) {
    final s = (v ?? '').trim();
    if (s.length < aboutMin) return 'Write at least $aboutMin characters';
    return s.length > aboutMax ? 'Use at most $aboutMax characters' : null;
  }

  static const minPhotos = 3, maxPhotos = 6;

  static String? photos(List<String> photos) => photos.length < minPhotos ? 'Add at least $minPhotos photos' : null;

  static String? city(String? v) => (v ?? '').trim().length < 2 ? 'Enter your city' : null;

  static String? telegram(String? v) => RegExp(r'^\w{5,32}$').hasMatch((v ?? '').trim()) ? null : '5 to 32 letters, numbers or _';

  static const messageMax = 1000;

  static String? message(String? v) {
    final s = (v ?? '').trim();
    if (s.isEmpty) return 'Write a message';
    return s.length > messageMax ? 'Message is too long' : null;
  }

  static const minAge = 18, maxAge = 100;

  /// Null when the date makes the member an adult.
  static String? birthDate(DateTime? born, DateTime now) {
    if (born == null) return 'Enter a real date';
    final age = ageOn(born, now);
    if (age < minAge) return 'You must be at least $minAge years old';
    return age > maxAge ? 'Check the year' : null;
  }

  static int ageOn(DateTime born, DateTime now) {
    final hadBirthday = now.month > born.month || (now.month == born.month && now.day >= born.day);
    return now.year - born.year - (hadBirthday ? 0 : 1);
  }

  /// Null unless the parts form a real date that is not in the future.
  static DateTime? parseDate(String day, String month, String year, DateTime now) {
    final d = int.tryParse(day), m = int.tryParse(month), y = int.tryParse(year);
    if (d == null || m == null || y == null || year.length != 4) return null;
    final date = DateTime(y, m, d);
    return date.day != d || date.month != m || date.isAfter(now) ? null : date;
  }
}

class Formatters {
  static final digits = FilteringTextInputFormatter.digitsOnly;
  static final noSpaces = FilteringTextInputFormatter.deny(RegExp(r'\s'));
  static final name = FilteringTextInputFormatter.allow(RegExp(r"[\p{L}\p{M} .'-]", unicode: true));
  static final username = FilteringTextInputFormatter.allow(RegExp(r'\w'));
  static LengthLimitingTextInputFormatter max(int length) => LengthLimitingTextInputFormatter(length);
}

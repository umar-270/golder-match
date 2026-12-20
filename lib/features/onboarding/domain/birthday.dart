/// Age in whole years for a day/month/year, or null when that is not a real date.
int? ageFrom(String day, String month, String year, DateTime now) {
  final d = int.tryParse(day), m = int.tryParse(month), y = int.tryParse(year);
  if (d == null || m == null || y == null || year.length != 4) return null;
  final born = DateTime(y, m, d);
  if (born.day != d || born.month != m || born.isAfter(now)) return null;
  final hadBirthday = now.month > m || (now.month == m && now.day >= d);
  return now.year - y - (hadBirthday ? 0 : 1);
}

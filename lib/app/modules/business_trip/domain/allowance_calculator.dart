import 'package:MyRoyal/app/modules/business_trip/domain/entities/business_trip_entities.dart';

/// Preview of meal and pocket allowances from HR's "Tabel Perjalanan Dinas"
/// (design doc §7.7). The backend recomputes these on submit.
class AllowanceCalculator {
  const AllowanceCalculator(this.rate);

  final AllowanceRate rate;

  static DateTime _day(DateTime d) => DateTime(d.year, d.month, d.day);

  /// One entry per calendar date, inclusive. A date shared by two
  /// destinations counts once, at the higher rate.
  List<AllowanceDay> mealDays(List<Destination> destinations) {
    final byDate = <DateTime, AllowanceDay>{};
    for (final d in destinations) {
      var day = _day(d.dateFrom);
      final end = _day(d.dateTo);
      while (!day.isAfter(end)) {
        final amount = rate.mealFor(d.place.city);
        final label = rate.isMajorCity(d.place.city) ? 'kota besar' : 'kota lain';
        final existing = byDate[day];
        if (existing == null) {
          byDate[day] = AllowanceDay(
            date: day,
            cityLabel: d.place.city,
            note: label,
            amount: amount,
          );
        } else {
          byDate[day] = AllowanceDay(
            date: day,
            cityLabel: '${existing.cityLabel} → ${d.place.city}',
            note: 'tarif tertinggi',
            amount: amount > existing.amount ? amount : existing.amount,
          );
        }
        day = day.add(const Duration(days: 1));
      }
    }
    final days = byDate.values.toList()..sort((a, b) => a.date.compareTo(b.date));
    return days;
  }

  List<AllowanceDay> pocketDays(List<Destination> destinations) => mealDays(destinations)
      .map((d) => AllowanceDay(
            date: d.date,
            cityLabel: d.cityLabel,
            note: 'tarif saku',
            amount: rate.pocket,
          ))
      .toList();

  int total(List<AllowanceDay> days) => days.fold(0, (s, d) => s + d.amount);

  /// "2 hari × Rp 50.000 · 1 hari × Rp 40.000"
  String breakdown(List<AllowanceDay> days, String Function(int) money) {
    final counts = <int, int>{};
    for (final d in days) {
      counts[d.amount] = (counts[d.amount] ?? 0) + 1;
    }
    final keys = counts.keys.toList()..sort((a, b) => b.compareTo(a));
    return keys.map((k) => '${counts[k]} hari × ${money(k)}').join(' · ');
  }
}

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:MyRoyal/app/modules/business_trip/domain/entities/business_trip_entities.dart';
import 'package:MyRoyal/base/design/colors.dart';

/// Indonesian formatting used across Perjalanan Dinas screens.
class BtFormat {
  BtFormat._();

  static final _money = NumberFormat.decimalPattern('id_ID');
  static final _km1 = NumberFormat('#,##0.0', 'id_ID');
  static final _km0 = NumberFormat('#,##0', 'id_ID');

  static String money(int v) => 'Rp ${_money.format(v)}';

  static String number(num v) => _money.format(v);

  /// 214,6 — one decimal for driven distances.
  static String km1(double v) => _km1.format(v);

  /// 1.842 — whole km for totals and estimates.
  static String km0(double v) => _km0.format(v.round());

  static String litres(double v) => '${_km1.format(v)} l';

  static String date(DateTime d) => DateFormat('d MMM yyyy', 'id_ID').format(d);

  static String dateShort(DateTime d) => DateFormat('d MMM', 'id_ID').format(d);

  static String dayDate(DateTime d) => DateFormat('EEE, d MMM', 'id_ID').format(d);

  static String dayDateFull(DateTime d) =>
      DateFormat('EEEE, d MMM yyyy', 'id_ID').format(d);

  static String weekdayShort(DateTime d) =>
      DateFormat('EEE', 'id_ID').format(d).toUpperCase();

  static String monthShort(DateTime d) =>
      DateFormat('MMM', 'id_ID').format(d).toUpperCase();

  static String month(DateTime d) => DateFormat('MMMM yyyy', 'id_ID').format(d);

  static String time(DateTime d) => DateFormat('HH.mm', 'id_ID').format(d);

  static String dateTime(DateTime d) => '${dateShort(d)}, ${time(d)}';

  /// 15–17 Des 2026, or 30 Nov – 2 Des 2026 across months.
  static String range(DateTime a, DateTime b) {
    if (a.year == b.year && a.month == b.month) {
      if (a.day == b.day) return date(a);
      return '${a.day}–${b.day} ${DateFormat('MMM yyyy', 'id_ID').format(b)}';
    }
    return '${dateShort(a)} – ${date(b)}';
  }

  static String rangeShort(DateTime a, DateTime b) {
    if (a.day == b.day && a.month == b.month) return dateShort(a);
    if (a.month == b.month) {
      return '${a.day}–${b.day} ${DateFormat('MMM', 'id_ID').format(b)}';
    }
    return '${dateShort(a)} – ${dateShort(b)}';
  }

  /// 11 j 38 m
  static String duration(Duration d) {
    final h = d.inHours;
    final m = d.inMinutes.remainder(60);
    if (h == 0) return '$m m';
    return '$h j ${m.toString().padLeft(2, '0')} m';
  }

  /// 03:12:40
  static String clock(Duration d) {
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(d.inHours)}:${two(d.inMinutes.remainder(60))}:${two(d.inSeconds.remainder(60))}';
  }

  static Color statusColor(TripStatus s) => switch (s) {
        TripStatus.submitted || TripStatus.reportSubmitted => const Color(0xFFC2620A),
        TripStatus.approved || TripStatus.reportApproved => primary2,
        TripStatus.inProgress => primary2,
        TripStatus.settled || TripStatus.completed => green,
        TripStatus.rejected || TripStatus.reportRejected => red,
        TripStatus.draft || TripStatus.cancelled => darkGrey,
      };
}

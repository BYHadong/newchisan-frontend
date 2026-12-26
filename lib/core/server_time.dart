import 'package:flutter/material.dart';

import 'api_client.dart';

typedef ScheduleSlotDefaults = ({
  DateTime date,
  TimeOfDay startTime,
  TimeOfDay endTime,
});

DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

bool isPastCalendarDate(DateTime day, DateTime serverNow) =>
    dateOnly(day).isBefore(dateOnly(serverNow));

bool isPastDateTimeMinute(DateTime candidate, DateTime serverNow) {
  final cMin = DateTime(
    candidate.year,
    candidate.month,
    candidate.day,
    candidate.hour,
    candidate.minute,
  );
  final sMin = DateTime(
    serverNow.year,
    serverNow.month,
    serverNow.day,
    serverNow.hour,
    serverNow.minute,
  );
  return cMin.isBefore(sMin);
}

/// Rounds [serverNow] up to the next 30-minute slot (`08:01` -> `08:30`,
/// `08:30` -> `08:30`, `23:45` -> next day `00:00`) and sets end time to
/// start + 2 hours.
///
/// When [allowNextDayEnd] is `false` (TempUse same-day constraint), the end
/// time is clamped to `23:30`; if rounding pushes the start to `23:30` or
/// later (where no valid same-day end slot exists), the slot rolls over to
/// the next day `00:00 ~ 02:00`.
ScheduleSlotDefaults computeDefaultScheduleSlots(
  DateTime serverNow, {
  required bool allowNextDayEnd,
}) {
  final baseDate = dateOnly(serverNow);
  final totalMins = serverNow.hour * 60 + serverNow.minute;
  final rem = totalMins % 30;
  final rounded = rem == 0 ? totalMins : totalMins + (30 - rem);

  final dayOffset = rounded >= 1440 ? 1 : 0;
  var startMins = rounded % 1440;
  var slotDate = baseDate.add(Duration(days: dayOffset));

  int endMins;
  if (allowNextDayEnd) {
    endMins = (startMins + 120) % 1440;
  } else if (startMins >= 23 * 60 + 30) {
    slotDate = slotDate.add(const Duration(days: 1));
    startMins = 0;
    endMins = 120;
  } else {
    endMins = (startMins + 120).clamp(0, 23 * 60 + 30);
  }

  return (
    date: slotDate,
    startTime: TimeOfDay(hour: startMins ~/ 60, minute: startMins % 60),
    endTime: TimeOfDay(hour: endMins ~/ 60, minute: endMins % 60),
  );
}

class ServerClock {
  ServerClock._();

  static Duration _offset = Duration.zero;
  static bool _synced = false;

  static bool get isSynced => _synced;

  static DateTime now() => DateTime.now().add(_offset);

  static void recordServerTime(DateTime serverTime) {
    _offset = serverTime.toLocal().difference(DateTime.now());
    _synced = true;
  }

  static void reset() {
    _offset = Duration.zero;
    _synced = false;
  }

  static Future<DateTime> fetchNow(ApiClient client) async {
    if (!ApiConfig.enableRemoteApi || !ApiConfig.requireAuthOnStart) {
      return now();
    }
    try {
      final res = await client.get<Map<String, dynamic>>(
        '/health/',
        skipAuth: true,
      );
      final raw = res.data?['server_time']?.toString();
      if (raw != null && raw.isNotEmpty) {
        final parsed = DateTime.tryParse(raw);
        if (parsed != null) {
          recordServerTime(parsed);
          return parsed.toLocal();
        }
      }
    } catch (_) {}
    return now();
  }
}

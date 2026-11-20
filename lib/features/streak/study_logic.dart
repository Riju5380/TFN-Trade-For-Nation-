/// The streak and weekly-goal rules, as plain functions.
///
/// Kept free of Flutter and storage code so the rules can be unit-tested and
/// read in one place. The rules (shown to users in the "How your streak
/// works" sheet):
/// - A study day is a day with at least [kMinStudySeconds] of study.
/// - Studying on consecutive days grows the streak by one per day.
/// - If today has no study yet, the streak stays alive until midnight (it is
///   counted up to yesterday).
/// - Missing a whole day resets the streak to 0.
/// - The weekly total runs Monday to Sunday and starts fresh every Monday.
library;

/// Minimum seconds of study that make a day count towards the streak.
const int kMinStudySeconds = 60;

/// The `yyyy-MM-dd` key used to store study time for [date]'s local day.
String dayKey(DateTime date) {
  final month = date.month.toString().padLeft(2, '0');
  final day = date.day.toString().padLeft(2, '0');
  return '${date.year}-$month-$day';
}

/// A copy of [date] moved by [days] calendar days, always landing on the
/// same wall-clock date (safe across daylight-saving changes).
DateTime _addDays(DateTime date, int days) =>
    DateTime(date.year, date.month, date.day + days);

/// Whether [now]'s day already has enough study to count.
bool studiedToday(Map<String, int> secondsByDay, DateTime now) =>
    (secondsByDay[dayKey(now)] ?? 0) >= kMinStudySeconds;

/// The current streak in days.
///
/// Counts back over consecutive study days. If today has not reached
/// [kMinStudySeconds] yet, counting starts from yesterday, so the streak is
/// not lost until the day actually ends.
int currentStreak(Map<String, int> secondsByDay, DateTime now) {
  var cursor = DateTime(now.year, now.month, now.day);
  if (!studiedToday(secondsByDay, now)) cursor = _addDays(cursor, -1);

  var streak = 0;
  while ((secondsByDay[dayKey(cursor)] ?? 0) >= kMinStudySeconds) {
    streak++;
    cursor = _addDays(cursor, -1);
  }
  return streak;
}

/// The Monday (00:00 local) that starts [now]'s week.
DateTime startOfWeek(DateTime now) {
  final today = DateTime(now.year, now.month, now.day);
  return _addDays(today, -(now.weekday - DateTime.monday));
}

/// Total study seconds from this week's Monday up to and including [now]'s
/// day.
int weeklySeconds(Map<String, int> secondsByDay, DateTime now) {
  final monday = startOfWeek(now);
  var total = 0;
  for (var i = 0; i < 7; i++) {
    final day = _addDays(monday, i);
    if (day.isAfter(now)) break;
    total += secondsByDay[dayKey(day)] ?? 0;
  }
  return total;
}

/// "45m", "2h 58m" or "3h" for a number of [minutes].
String formatMinutes(int minutes) {
  if (minutes < 60) return '${minutes}m';
  final hours = minutes ~/ 60;
  final rest = minutes % 60;
  return rest == 0 ? '${hours}h' : '${hours}h ${rest}m';
}

/// The "2 min this week" style text for the week's study time.
String formatStudiedThisWeek(int seconds) {
  final minutes = seconds ~/ 60;
  if (minutes < 60) return '$minutes min this week';
  return '${formatMinutes(minutes)} this week';
}

/// The "2h 58m left this week" text, or a goal-reached message once the
/// weekly goal has been met.
String formatTimeLeft(int goalMinutes, int studiedSeconds) {
  final left = goalMinutes - studiedSeconds ~/ 60;
  if (left <= 0) return 'Weekly goal reached';
  return '${formatMinutes(left)} left this week';
}

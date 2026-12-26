import '../error/app_exception.dart';
import '../network/api/admin_daily_users_api.dart';
import '../network/dto/admin_daily_users.dart';

class AdminDailyUsersMock implements AdminDailyUsersRepository {
  @override
  Future<AdminDailyUsers> getDailyUsers(int days) async {
    if (!dailyUserPeriods.contains(days)) {
      throw ValidationException('Elige un periodo de 7, 30 o 90 días.');
    }

    final bolivia = DateTime.now().toUtc().subtract(const Duration(hours: 4));
    DateTime dayAt(int offset) =>
        DateTime(bolivia.year, bolivia.month, bolivia.day - offset);

    const trackingDays = 23;
    final last7 = <int>{};
    final last30 = <int>{};
    final recent = List.generate(trackingDays, (offset) {
      final day = dayAt(offset);
      final seed = DateTime.utc(day.year, day.month, day.day)
          .difference(DateTime.utc(2020))
          .inDays;
      final weekend = day.weekday >= DateTime.saturday;
      final users = offset == 12 ? 0 : (weekend ? 94 : 143) + seed * 37 % 71;
      final active = List.generate(users, (index) => (seed * 61 + index) % 1349);
      final sellers = active.where((id) => id % 7 == 0).length;
      if (offset < 7) last7.addAll(active);
      last30.addAll(active);
      return DailyUsersDay(
        day: day,
        users: users,
        buyers: users - sellers,
        sellers: sellers,
        guests: users == 0 ? 0 : 39 + seed * 17 % 47,
        newAccounts: seed * 11 % 21,
      );
    });
    final today = recent.first;
    return AdminDailyUsers(
      timezone: 'America/La_Paz',
      trackingSince: recent.last.day,
      summary: DailyUsersSummary(
        today: today.users!,
        yesterday: recent[1].users,
        last7Days: last7.length,
        last30Days: last30.length,
        todayBuyers: today.buyers!,
        todaySellers: today.sellers!,
        todayGuests: today.guests!,
        todayNewAccounts: today.newAccounts,
      ),
      days: [
        for (var offset = days - 1; offset >= 0; offset--)
          if (offset < trackingDays)
            recent[offset]
          else
            DailyUsersDay(
              day: dayAt(offset),
              users: null,
              buyers: null,
              sellers: null,
              guests: null,
              newAccounts: (dayAt(offset).day * 7) % 16,
            ),
      ],
    );
  }
}

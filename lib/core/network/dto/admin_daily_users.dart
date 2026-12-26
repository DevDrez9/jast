import '../json_utils.dart';

const dailyUserPeriods = [7, 30, 90];

class AdminDailyUsers {
  const AdminDailyUsers({
    required this.timezone,
    required this.trackingSince,
    required this.summary,
    required this.days,
  });

  factory AdminDailyUsers.fromJson(Json json) => AdminDailyUsers(
    timezone: json['timezone'] as String,
    trackingSince: asDay(json['trackingSince']),
    summary: DailyUsersSummary.fromJson(asJson(json['summary'])),
    days: asJsonList(json['days']).map(DailyUsersDay.fromJson).toList(),
  );

  final String timezone;
  final DateTime? trackingSince;
  final DailyUsersSummary summary;
  final List<DailyUsersDay> days;
}

class DailyUsersSummary {
  const DailyUsersSummary({
    required this.today,
    required this.yesterday,
    required this.last7Days,
    required this.last30Days,
    required this.todayBuyers,
    required this.todaySellers,
    required this.todayGuests,
    required this.todayNewAccounts,
  });

  factory DailyUsersSummary.fromJson(Json json) => DailyUsersSummary(
    today: asInt(json['today']),
    yesterday: asIntOrNull(json['yesterday']),
    last7Days: asInt(json['last7Days']),
    last30Days: asInt(json['last30Days']),
    todayBuyers: asInt(json['todayBuyers']),
    todaySellers: asInt(json['todaySellers']),
    todayGuests: asInt(json['todayGuests']),
    todayNewAccounts: asInt(json['todayNewAccounts']),
  );

  final int today;
  final int? yesterday;
  final int last7Days;
  final int last30Days;
  final int todayBuyers;
  final int todaySellers;
  final int todayGuests;
  final int todayNewAccounts;
}

class DailyUsersDay {
  const DailyUsersDay({
    required this.day,
    required this.users,
    required this.buyers,
    required this.sellers,
    required this.guests,
    required this.newAccounts,
  });

  factory DailyUsersDay.fromJson(Json json) => DailyUsersDay(
    day: asDay(json['day'])!,
    users: asIntOrNull(json['users']),
    buyers: asIntOrNull(json['buyers']),
    sellers: asIntOrNull(json['sellers']),
    guests: asIntOrNull(json['guests']),
    newAccounts: asInt(json['newAccounts']),
  );

  final DateTime day;
  final int? users;
  final int? buyers;
  final int? sellers;
  final int? guests;
  final int newAccounts;
}

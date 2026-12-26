import '../json_utils.dart';

const homeBannerAspectRatio = 3 / 2;
const maxHomeBannerDurationHours = 90 * 24;

class HomeBanner {
  const HomeBanner({
    required this.id,
    required this.imageUrl,
    required this.endsAt,
  });

  factory HomeBanner.fromJson(Json json) => HomeBanner(
    id: json['id'] as String,
    imageUrl: json['imageUrl'] as String,
    endsAt: DateTime.parse(json['endsAt'] as String),
  );

  final String id;
  final String imageUrl;
  final DateTime endsAt;
}

class AdminHomeBanner extends HomeBanner {
  const AdminHomeBanner({
    required super.id,
    required super.imageUrl,
    required super.endsAt,
    required this.startsAt,
    required this.isActive,
  });

  factory AdminHomeBanner.fromJson(Json json) {
    final banner = HomeBanner.fromJson(json);
    return AdminHomeBanner(
      id: banner.id,
      imageUrl: banner.imageUrl,
      endsAt: banner.endsAt,
      startsAt: DateTime.parse(json['startsAt'] as String),
      isActive: json['isActive'] as bool,
    );
  }

  final DateTime startsAt;
  final bool isActive;
}

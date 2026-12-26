import '../error/app_exception.dart';
import '../network/api/home_banner_api.dart';
import '../network/dto/home_banner.dart';

class HomeBannerMock implements HomeBannerRepository {
  AdminHomeBanner? _banner;
  int _nextId = 0;

  @override
  Future<HomeBanner?> getPublic() async {
    final banner = await getAdmin();
    return banner != null && banner.isActive ? banner : null;
  }

  @override
  Future<AdminHomeBanner?> getAdmin() async {
    final banner = _banner;
    if (banner == null || banner.endsAt.isAfter(DateTime.now())) return banner;
    return AdminHomeBanner(
      id: banner.id,
      imageUrl: banner.imageUrl,
      startsAt: banner.startsAt,
      endsAt: banner.endsAt,
      isActive: false,
    );
  }

  @override
  Future<void> publish(String imageUrl, int durationHours) async {
    _setBanner('demo-${++_nextId}', imageUrl, durationHours);
  }

  @override
  Future<void> changeDuration(int durationHours) async {
    final banner = _banner;
    if (banner == null) {
      throw ServerException('No hay un banner.', statusCode: 404);
    }
    _setBanner(banner.id, banner.imageUrl, durationHours);
  }

  void _setBanner(String id, String imageUrl, int durationHours) {
    if (durationHours < 1 || durationHours > maxHomeBannerDurationHours) {
      throw ValidationException('Elige una duración de 1 a 2160 horas.');
    }
    final now = DateTime.now().toUtc();
    _banner = AdminHomeBanner(
      id: id,
      imageUrl: imageUrl,
      startsAt: now,
      endsAt: now.add(Duration(hours: durationHours)),
      isActive: true,
    );
  }

  @override
  Future<void> remove() async {
    _banner = null;
  }
}

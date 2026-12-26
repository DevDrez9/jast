import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../api_client.dart';
import '../dto/home_banner.dart';
import '../json_utils.dart';

final homeBannerApiProvider = Provider<HomeBannerApi>(
  (ref) => HomeBannerApi(ref.watch(apiClientProvider)),
);

abstract interface class HomeBannerRepository {
  Future<HomeBanner?> getPublic();
  Future<AdminHomeBanner?> getAdmin();
  Future<void> publish(String imageUrl, int durationHours);
  Future<void> changeDuration(int durationHours);
  Future<void> remove();
}

class HomeBannerApi implements HomeBannerRepository {
  HomeBannerApi(this._api);

  final ApiClient _api;
  static const _adminPath = '/admin/home-banner';

  @override
  Future<HomeBanner?> getPublic() async {
    final banner = asJsonOrNull(asJson(await _api.get('/home/banner'))['banner']);
    return banner == null ? null : HomeBanner.fromJson(banner);
  }

  @override
  Future<AdminHomeBanner?> getAdmin() async {
    final banner = asJsonOrNull(asJson(await _api.get(_adminPath))['banner']);
    return banner == null ? null : AdminHomeBanner.fromJson(banner);
  }

  @override
  Future<void> publish(String imageUrl, int durationHours) async {
    await _api.post(
      _adminPath,
      data: {'imageUrl': imageUrl, 'durationHours': durationHours},
    );
  }

  @override
  Future<void> changeDuration(int durationHours) async {
    await _api.patch(_adminPath, data: {'durationHours': durationHours});
  }

  @override
  Future<void> remove() async {
    await _api.delete(_adminPath);
  }
}

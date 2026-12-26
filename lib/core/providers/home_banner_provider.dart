import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../auth/auth_provider.dart';
import '../config/app_env.dart';
import '../mock/home_banner_mock.dart';
import '../network/api/home_banner_api.dart';
import '../network/dto/home_banner.dart';

final homeBannerRepositoryProvider = Provider<HomeBannerRepository>(
  (ref) => AppEnv.useMock ? HomeBannerMock() : ref.watch(homeBannerApiProvider),
);

final homeBannerProvider = FutureProvider.autoDispose<HomeBanner?>(
  (ref) => ref.watch(homeBannerRepositoryProvider).getPublic(),
  retry: (_, _) => null,
);

final adminHomeBannerProvider = FutureProvider.autoDispose<AdminHomeBanner?>(
  (ref) {
    ref.watch(sessionScopeProvider);
    return ref.watch(homeBannerRepositoryProvider).getAdmin();
  },
  retry: (_, _) => null,
);

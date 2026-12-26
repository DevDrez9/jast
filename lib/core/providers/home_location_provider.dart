import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';

import '../../features/catalog/presentation/models/catalog_models.dart';
import '../auth/auth_provider.dart';
import '../constants/app_enums.dart';
import '../constants/delivery_zones.dart';
import '../constants/enum_codec.dart';
import '../location/location_service.dart';
import '../models/zone_models.dart';
import '../storage/storage_provider.dart';
import '../utils/status_labels.dart';

/// De dónde salió la ciudad del inicio.
enum HomeLocationSource { gps, manual, profile, fallback }

typedef HomeLocationKey = (BolivianDepartment?, String);

String _cityKey(String city) => city.trim().toLowerCase();

class HomeCatalogPhase {
  const HomeCatalogPhase(this.title, {this.department, this.city});

  final String title;
  final BolivianDepartment? department;
  final String? city;

  bool matches(Product product) => department == null ||
      (product.department == department!.label &&
          (city == null || _cityKey(product.city).contains(_cityKey(city!)))); // parcial, como el servidor
}

/// Ciudad que muestra el inicio. [department] null = «Todo Bolivia».
class HomeLocation {
  const HomeLocation({required this.department, required this.city, required this.source});

  final BolivianDepartment? department;
  final String city;
  final HomeLocationSource source;

  bool get national => department == null;
  String get label => national ? 'Todo Bolivia' : city;
  HomeLocationKey get searchKey => (department, national ? '' : _cityKey(city));

  List<HomeCatalogPhase> get catalogPhases {
    if (national) return const [HomeCatalogPhase('Todo Bolivia')];
    const rest = HomeCatalogPhase('Del resto de Bolivia');
    if (department == BolivianDepartment.laPaz) {
      final first = _cityKey(city) == 'el alto' ? 'El Alto' : 'La Paz';
      final second = first == 'El Alto' ? 'La Paz' : 'El Alto';
      return [
        HomeCatalogPhase('En $first', department: department, city: first),
        HomeCatalogPhase('En $second', department: department, city: second),
        rest,
      ];
    }
    return [HomeCatalogPhase('En $city', department: department), rest];
  }

  static const nationwide = HomeLocation(department: null, city: '', source: HomeLocationSource.manual);
}

/// Ciudades que se ofrecen en el selector (una por departamento) y para
/// ubicar al usuario por GPS.
const Map<String, BolivianDepartment> kHomeCities = {
  'La Paz': BolivianDepartment.laPaz,
  'El Alto': BolivianDepartment.laPaz,
  'Santa Cruz': BolivianDepartment.santaCruz,
  'Cochabamba': BolivianDepartment.cochabamba,
  'Sucre': BolivianDepartment.chuquisaca,
  'Oruro': BolivianDepartment.oruro,
  'Potosí': BolivianDepartment.potosi,
  'Tarija': BolivianDepartment.tarija,
  'Trinidad': BolivianDepartment.beni,
  'Cobija': BolivianDepartment.pando,
};

/// Más lejos que esto de cualquier ciudad = fuera de Bolivia (p. ej. el
/// emulador, que por defecto está en California).
const double _kMaxDistanceM = 400 * 1000;

/// Ciudad del inicio. Al abrir la app pide la ubicación (una sola vez el
/// permiso) y muestra los productos de esa ciudad primero. Si la persona
/// elige otra ciudad a mano, se respeta y ya no se cambia sola. Se guarda
/// en el teléfono.
class HomeLocationNotifier extends StateNotifier<HomeLocation> {
  HomeLocationNotifier(this._ref) : super(_initial(_ref)) {
    // Si no la eligió a mano, se vuelve a ubicar en cada apertura.
    if (state.source != HomeLocationSource.manual) {
      Future<void>(() async {
        if (mounted && state.source != HomeLocationSource.manual) await detect();
      });
    }
  }

  final Ref _ref;

  static const _kCity = 'home_city';
  static const _kDepartment = 'home_department';
  static const _kSource = 'home_source';

  static HomeLocation _initial(Ref ref) {
    final prefs = ref.read(sharedPreferencesProvider);
    final source = enumFromApiOrNull(HomeLocationSource.values, prefs.getString(_kSource));
    if (source != null) {
      final dept = enumFromApiOrNull(BolivianDepartment.values, prefs.getString(_kDepartment));
      return HomeLocation(department: dept, city: prefs.getString(_kCity) ?? '', source: source);
    }
    return _fallback();
  }

  /// Ciudad preferida del comprador (`/users/me`) o Todo Bolivia.
  static HomeLocation _fallback() {
    final preferred = Session.preferredCity;
    if (preferred != null && preferred.isNotEmpty) {
      final city = DeliveryZones.normalizeCity(preferred);
      for (final entry in DeliveryZones.citiesByDepartment.entries) {
        if (entry.value.contains(city)) return HomeLocation(department: entry.key, city: city, source: HomeLocationSource.profile);
      }
    }
    return const HomeLocation(department: null, city: '', source: HomeLocationSource.fallback);
  }

  Future<void> _save() async {
    final prefs = _ref.read(sharedPreferencesProvider);
    await prefs.setString(_kSource, state.source.api);
    await prefs.setString(_kCity, state.city);
    if (state.department == null) {
      await prefs.remove(_kDepartment);
    } else {
      await prefs.setString(_kDepartment, state.department!.api);
    }
  }

  /// Pide la ubicación y elige la ciudad más cercana. Devuelve un aviso si
  /// no se pudo (sin permiso, GPS apagado o fuera de Bolivia) o null.
  Future<String?> detect() async {
    if (_ref.read(homeLocationDetectingProvider)) return null;
    final initial = state;
    _ref.read(homeLocationDetectingProvider.notifier).state = true;
    try {
      final here = await LocationService.current();
      if (!mounted || !identical(state, initial)) return null;
      if (here == null) {
        if (state.source == HomeLocationSource.gps) return null; // se queda la última
        return 'No pudimos leer tu ubicación. Elige tu ciudad.';
      }
      String? best;
      var bestDistance = double.infinity;
      for (final entry in CityCenters.all.entries) {
        if (!kHomeCities.containsKey(entry.key)) continue;
        final d = here.distanceTo(entry.value);
        if (d < bestDistance) {
          bestDistance = d;
          best = entry.key;
        }
      }
      if (best == null || bestDistance > _kMaxDistanceM) {
        return 'Parece que no estás en Bolivia. Elige la ciudad que quieres ver.';
      }
      state = HomeLocation(department: kHomeCities[best], city: best, source: HomeLocationSource.gps);
      await _save();
      return null;
    } finally {
      if (mounted) _ref.read(homeLocationDetectingProvider.notifier).state = false;
    }
  }

  /// La persona eligió una ciudad (o «Todo Bolivia» con [city] vacía).
  Future<void> choose(BolivianDepartment? department, String city) async {
    state = department == null
        ? HomeLocation.nationwide
        : HomeLocation(department: department, city: city, source: HomeLocationSource.manual);
    await _save();
  }
}

final homeLocationDetectingProvider = StateProvider<bool>((ref) => false);

final homeLocationProvider = StateNotifierProvider<HomeLocationNotifier, HomeLocation>((ref) => HomeLocationNotifier(ref));

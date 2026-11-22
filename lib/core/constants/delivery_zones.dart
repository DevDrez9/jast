import 'app_enums.dart';

/// Zonas de reparto (copia de `src/delivery/zones.ts` del backend).
///
/// Un envío es **local** si la tienda y el comprador están en la misma zona;
/// si no, es **interciudad**. Las áreas metropolitanas son una sola zona:
/// La Paz y El Alto comparten zona y pool de repartidores.
class DeliveryZones {
  DeliveryZones._();

  /// Zona metropolitana → ciudades que la forman.
  static const Map<String, List<String>> metropolitan = {
    'La Paz': ['La Paz', 'El Alto', 'Viacha', 'Achocalla', 'Mecapaca', 'Palca'],
    'Cochabamba': ['Cochabamba', 'Sacaba', 'Quillacollo', 'Tiquipaya', 'Colcapirhua', 'Vinto', 'Sipe Sipe'],
    'Santa Cruz': ['Santa Cruz', 'Warnes', 'La Guardia', 'Cotoca', 'El Torno', 'Porongo'],
    'Sucre': ['Sucre', 'Yotala'],
    'Tarija': ['Tarija', 'San Lorenzo'],
  };

  /// Ciudades sugeridas por departamento (para los selectores). El backend
  /// normaliza el nombre, así que no es obligatorio elegir de la lista.
  static const Map<BolivianDepartment, List<String>> citiesByDepartment = {
    BolivianDepartment.laPaz: ['La Paz', 'El Alto', 'Viacha', 'Achocalla', 'Mecapaca', 'Palca', 'Copacabana', 'Coroico'],
    BolivianDepartment.cochabamba: ['Cochabamba', 'Sacaba', 'Quillacollo', 'Tiquipaya', 'Colcapirhua', 'Vinto', 'Sipe Sipe', 'Punata'],
    BolivianDepartment.santaCruz: ['Santa Cruz', 'Warnes', 'La Guardia', 'Cotoca', 'El Torno', 'Porongo', 'Montero', 'San José de Chiquitos'],
    BolivianDepartment.oruro: ['Oruro', 'Caracollo', 'Huanuni'],
    BolivianDepartment.potosi: ['Potosí', 'Uyuni', 'Villazón', 'Tupiza'],
    BolivianDepartment.tarija: ['Tarija', 'San Lorenzo', 'Yacuiba', 'Bermejo'],
    BolivianDepartment.chuquisaca: ['Sucre', 'Yotala', 'Monteagudo'],
    BolivianDepartment.beni: ['Trinidad', 'Riberalta', 'Guayaramerín'],
    BolivianDepartment.pando: ['Cobija'],
  };

  /// Igual que el backend: recorta espacios, pone mayúsculas y corrige
  /// alias comunes (`sta cruz` → `Santa Cruz`, `santa cruz de la sierra`
  /// → `Santa Cruz`).
  static String normalizeCity(String raw) {
    final clean = raw.trim().replaceAll(RegExp(r'\s+'), ' ');
    if (clean.isEmpty) return '';
    final lower = clean.toLowerCase();
    const aliases = {
      'sta cruz': 'Santa Cruz',
      'sta. cruz': 'Santa Cruz',
      'santa cruz de la sierra': 'Santa Cruz',
      'scz': 'Santa Cruz',
      'lpz': 'La Paz',
      'cbba': 'Cochabamba',
    };
    if (aliases.containsKey(lower)) return aliases[lower]!;
    return clean
        .split(' ')
        .map((w) => w.isEmpty ? w : '${w[0].toUpperCase()}${w.substring(1).toLowerCase()}')
        .join(' ')
        .replaceAll(' De ', ' de ')
        .replaceAll(' La ', ' la ');
  }

  /// Nombre de la zona de una ciudad: la zona metropolitana o la ciudad.
  static String zoneOf(String city) {
    final c = normalizeCity(city);
    for (final entry in metropolitan.entries) {
      if (entry.value.contains(c)) return entry.key;
    }
    return c;
  }

  static bool sameZone(String cityA, String cityB) => zoneOf(cityA) == zoneOf(cityB);

  /// Texto corto para la UI: "La Paz · El Alto · …".
  static String describeZone(String zone) {
    final cities = metropolitan[zone];
    if (cities == null) return zone;
    return cities.take(3).join(' · ') + (cities.length > 3 ? ' · …' : '');
  }
}

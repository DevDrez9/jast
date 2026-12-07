import 'package:flutter_test/flutter_test.dart';
import 'package:jota_store/features/lives/application/live_camera_filter.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'Normal es la selección inicial y el fallback para valores antiguos',
    () async {
      SharedPreferences.setMockInitialValues({});
      var preferences = await SharedPreferences.getInstance();
      expect(LiveCameraFilter.read(preferences), LiveCameraFilter.normal);

      SharedPreferences.setMockInitialValues({
        LiveCameraFilter.preferenceKey: 'legacy',
      });
      preferences = await SharedPreferences.getInstance();
      expect(LiveCameraFilter.read(preferences), LiveCameraFilter.normal);
    },
  );

  test('guarda y restaura el identificador de cada filtro', () async {
    SharedPreferences.setMockInitialValues({});
    final preferences = await SharedPreferences.getInstance();

    expect(LiveCameraFilter.values.map((filter) => filter.label), [
      'Normal',
      'Belleza',
      'Luminoso',
      'Cálido',
      'Frío',
      'Blanco y negro',
    ]);
    for (final filter in LiveCameraFilter.values) {
      expect(await filter.save(preferences), isTrue);
      await preferences.reload();
      expect(
        preferences.getString(LiveCameraFilter.preferenceKey),
        filter.name,
      );
      expect(LiveCameraFilter.read(preferences), filter);
    }
  });
}

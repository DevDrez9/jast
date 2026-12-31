import 'package:flutter_test/flutter_test.dart';
import 'package:jota_store/features/catalog/data/catalog_mappers.dart';

void main() {
  Map<String, dynamic> offer(String type, String value) => {
    'id': 'o', 'status': 'ACTIVE', 'discountType': type, 'discountValue': value,
  };
  String text(Map<String, dynamic> json) =>
      productFromJson({'id': 'p', 'title': 'P', 'sellerId': 's', ...json}, registerSeller: false).discountText;

  test('El descuento se muestra como lo cargó la tienda', () {
    // Lista completa (`offers`), como llega en Ofertas del inicio.
    expect(text({'price': '25', 'offers': [offer('FIXED_AMOUNT', '5')]}), 'Bs 5');
    expect(text({'price': '210', 'offers': [offer('PERCENTAGE', '5')]}), '5%');
    // Tarjeta (`offer`) con el precio ya calculado.
    expect(text({'price': '25', 'offer': {...offer('FIXED_AMOUNT', '5'), 'discountPrice': '20'}}), 'Bs 5');
    expect(text({'price': '200', 'offer': {...offer('PERCENTAGE', '25'), 'discountPrice': '150'}}), '25%');
    expect(text({'price': '25'}), '');
  });
}

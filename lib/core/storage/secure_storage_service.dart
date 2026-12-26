import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../constants/app_constants.dart';

class SecureStorageService {
  final FlutterSecureStorage _secureStorage;
  Future<void> _sessionWrites = Future.value();

  SecureStorageService(this._secureStorage);

  // Ordena los cambios para que un perfil pendiente no sobreviva a su token.
  Future<void> _writeSession(Future<void> Function() write) {
    final result = _sessionWrites.then((_) => write());
    _sessionWrites = result.then<void>((_) {}, onError: (Object _) {});
    return result;
  }

  Future<void> saveToken(String token) => _writeSession(() async {
    await _secureStorage.delete(key: AppConstants.keyCachedMe);
    await _secureStorage.write(key: AppConstants.keyJwtToken, value: token);
  });

  Future<String?> getToken() async {
    return await _secureStorage.read(key: AppConstants.keyJwtToken);
  }

  Future<void> deleteToken({String? ifToken}) => _writeSession(() async {
    if (ifToken != null && await getToken() != ifToken) return;
    await _secureStorage.delete(key: AppConstants.keyJwtToken);
    await _secureStorage.delete(key: AppConstants.keyCachedMe);
  });

  Future<String?> getCachedMe() => _secureStorage.read(key: AppConstants.keyCachedMe);

  Future<void> saveCachedMe(String token, String json) => _writeSession(() async {
    if (await getToken() != token) return;
    await _secureStorage.write(key: AppConstants.keyCachedMe, value: json);
  });

  Future<void> deleteCachedMe(String token) => _writeSession(() async {
    if (await getToken() != token) return;
    await _secureStorage.delete(key: AppConstants.keyCachedMe);
  });

  Future<void> saveTemp2faToken(String token) async {
    await _secureStorage.write(key: AppConstants.keyTemp2faToken, value: token);
  }

  Future<String?> getTemp2faToken() async {
    return await _secureStorage.read(key: AppConstants.keyTemp2faToken);
  }

  Future<void> deleteTemp2faToken() async {
    await _secureStorage.delete(key: AppConstants.keyTemp2faToken);
  }
  
  Future<void> clearAll() => _writeSession(_secureStorage.deleteAll);
}

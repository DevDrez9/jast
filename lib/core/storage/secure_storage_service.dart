import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../constants/app_constants.dart';

class SecureStorageService {
  final FlutterSecureStorage _secureStorage;

  SecureStorageService(this._secureStorage);

  Future<void> saveToken(String token) async {
    await _secureStorage.write(key: AppConstants.keyJwtToken, value: token);
  }

  Future<String?> getToken() async {
    return await _secureStorage.read(key: AppConstants.keyJwtToken);
  }

  Future<void> deleteToken() async {
    await _secureStorage.delete(key: AppConstants.keyJwtToken);
  }

  Future<void> saveTemp2faToken(String token) async {
    await _secureStorage.write(key: AppConstants.keyTemp2faToken, value: token);
  }

  Future<String?> getTemp2faToken() async {
    return await _secureStorage.read(key: AppConstants.keyTemp2faToken);
  }

  Future<void> deleteTemp2faToken() async {
    await _secureStorage.delete(key: AppConstants.keyTemp2faToken);
  }
  
  Future<void> clearAll() async {
    await _secureStorage.deleteAll();
  }
}

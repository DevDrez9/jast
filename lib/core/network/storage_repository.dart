import '../error/app_exception.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'api_client.dart';
import 'json_utils.dart';

final storageRepositoryProvider = Provider<StorageRepository>((ref) => StorageRepository(ref.watch(apiClientProvider)));

/// Carpeta destino de `POST /storage/upload*` (`context`).
enum UploadContext { products, profiles, chat, documents, categories }

/// Subida de archivos en dos pasos (03-guia-frontend §5): subir → usar la URL.
/// Límites del backend: 5 MB por archivo, máx. 5 por envío, 10 subidas/min.
class StorageRepository {
  StorageRepository(this._api);
  final ApiClient _api;

  // En Android/iOS, XFile.fromData ignora `name` y deja el nombre vacío; sin nombre,
  // el servidor no reconoce la parte como archivo ("Archivo no proporcionado").
  static Future<MultipartFile> _part(XFile file) async =>
      MultipartFile.fromBytes(await file.readAsBytes(), filename: _filename(file));

  static String _filename(XFile file) {
    final name = file.name.trim();
    if (name.isNotEmpty) return name;
    final mime = file.mimeType ?? '';
    return mime == 'image/png' ? 'imagen.png' : mime == 'image/webp' ? 'imagen.webp' : 'imagen.jpg';
  }

  /// POST /storage/upload → `{ url }`.
  Future<String> upload(XFile file, UploadContext context) async {
    final form = FormData.fromMap({'file': await _part(file), 'context': context.name});
    return asString(asJson(await _api.post('/storage/upload', data: form))['url']);
  }

  /// POST /storage/upload-multiple → `{ urls }` (máx. 5).
  Future<List<String>> uploadMany(List<XFile> files, UploadContext context) async {
    final form = FormData();
    for (final f in files.take(5)) {
      form.files.add(MapEntry('files', await _part(f)));
    }
    form.fields.add(MapEntry('context', context.name));
    return asStringList(asJson(await _api.post('/storage/upload-multiple', data: form))['urls']);
  }
}

/// Elegir una foto ya reducida (el backend acepta hasta 5 MB).
Future<XFile?> pickPhoto({ImageSource source = ImageSource.gallery, double? maxHeight}) =>
    ImagePicker().pickImage(source: source, maxWidth: 1600, maxHeight: maxHeight, imageQuality: 80);

Future<List<XFile>> pickProductPhotos(int remaining) async {
  if(remaining<=0)return [];
  if(remaining==1){
    final file=await pickPhoto();
    return [if(file!=null)file];
  }
  return ImagePicker().pickMultiImage(limit:remaining,maxWidth:1600,imageQuality:80);
}

Future<List<String>> uploadProductPhotos(List<XFile> selection,{
 required int remaining,
 required Future<List<String>> Function(List<XFile>) send,
 required void Function(List<String> urls,int done,int total) progress,
})async{
 final files=selection.take(remaining.clamp(0,10)).toList();
 final issues=<String>[];
 if(selection.length>files.length)issues.add('Solo caben ${files.length} fotos más.');
 final valid=<XFile>[];
 for(final file in files){
   try{
     if(await file.length()<=5*1024*1024){valid.add(file);}
     else{issues.add('${file.name} supera los 5 MB.');}
   }catch(_){issues.add('No se pudo leer ${file.name}.');}
 }
 var done=0;
 Future<bool> batch(List<XFile> group)async{
   List<String> urls;
   try{
     urls=await send(group);
   }catch(e){
     if(e is AppException && e.statusCode==429){
       issues.add('Demasiados intentos. Espera un minuto e inténtalo de nuevo.');
       return false;
     }
     if(group.length>1){
       for(final file in group){if(!await batch([file]))return false;}
       return true;
     }
     issues.add('No se pudo subir ${group.first.name}.');
     urls=[];
   }
   final added=urls.where((url)=>url.isNotEmpty).take(group.length).toList();
   if(added.length<group.length && urls.isNotEmpty)issues.add('Faltan fotos en la respuesta. Vuelve a elegirlas.');
   done+=group.length;
   progress(added,done,valid.length);
   return true;
 }
 for(var i=0;i<valid.length;i+=5){
   if(!await batch(valid.skip(i).take(5).toList()))break;
 }
 return issues;
}

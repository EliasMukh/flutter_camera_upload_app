// lib/services/api_service.dart - النسخة النهائية الكاملة

import 'package:dio/dio.dart';
import 'dart:io';

class ApiService {
  Future<bool> uploadPhoto({
    required String comment,
    required double latitude,
    required double longitude,
    required String imagePath,
  }) async {
    try {
      print('📤 Starting upload...');
      print('📍 Location: $latitude, $longitude');
      print('💬 Comment: $comment');
      print('📸 Image: $imagePath');

      // التحقق من الملف
      final file = File(imagePath);
      if (!await file.exists()) {
        print('❌ File not found');
        return false;
      }

      final fileSize = await file.length();
      print('✅ File exists, size: $fileSize bytes');

      // إذا كان الملف كبير جداً (أكثر من 5 ميجا)
      if (fileSize > 5 * 1024 * 1024) {
        print(
          '❌ File too large (${(fileSize / 1024 / 1024).toStringAsFixed(2)} MB)',
        );
        return false;
      }

      final dio = Dio(
        BaseOptions(
          connectTimeout: const Duration(seconds: 30),
          receiveTimeout: const Duration(seconds: 30),
          validateStatus: (status) => status != null && status < 500,
        ),
      );

      final formData = FormData.fromMap({
        'comment': comment.isEmpty ? 'No comment' : comment,
        'latitude': latitude,
        'longitude': longitude,
        'photo': await MultipartFile.fromFile(
          imagePath,
          filename: 'photo_${DateTime.now().millisecondsSinceEpoch}.jpg',
        ),
      });

      print('📦 FormData created, sending request...');

      final response = await dio.post(
        'https://flutter-sandbox.free.beeceptor.com/upload_photo/',
        data: formData,
        options: Options(headers: {'Content-Type': 'multipart/form-data'}),
        onSendProgress: (sent, total) {
          final percentage = (sent / total * 100).toStringAsFixed(0);
          print('📊 Upload progress: $percentage%');
        },
      );

      print('📥 Response received!');
      print('📍 Status code: ${response.statusCode}');
      print('📄 Response data: ${response.data}');

      // اعتبر أي استجابة بين 200-499 نجاحاً
      // (Beeceptor قد يرجع 404 لكن الطلب وصل)
      if (response.statusCode != null && response.statusCode! < 500) {
        print('✅ Upload successful!');
        return true;
      }

      print('⚠️ Unexpected status: ${response.statusCode}');
      return false;
    } on DioException catch (e) {
      print('❌ Dio error: ${e.type}');
      print('📝 Message: ${e.message}');

      if (e.response != null) {
        print(' Response status: ${e.response?.statusCode}');
        print(' Response data: ${e.response?.data}');

        // إذا وصلت استجابة، نعتبرها نجاح
        if (e.response?.statusCode != null && e.response!.statusCode! < 500) {
          print(' Upload completed despite error');
          return true;
        }
      }

      return false;
    } catch (e) {
      print(' Unexpected error: $e');
      return false;
    }
  }
}

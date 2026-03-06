import 'package:dio/dio.dart';
import 'package:nb_utils/nb_utils.dart';
import '../utils/wa_constants.dart';

class ApiService {
  static final ApiService _instance = ApiService._internal();
  factory ApiService() => _instance;

  late Dio dio;

  ApiService._internal() {
    dio = Dio(BaseOptions(
      baseUrl: baseUrl,
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 10),
    ));
  }

  Future<Response> register({
    required String naw,
    String? nameEn,
    required String username,
    required String mobil,
    String country = 'Iraq',
    required String password,
    String? address,
    String? email,
  }) async {
    try {
      final response = await dio.post(
        '',
        data: FormData.fromMap({
          'action': registerAction,
          'naw': naw,
          'name_en': nameEn ?? naw,
          'username': username,
          'mobil': mobil,
          'country': country,
          'password': password,
          'address': address ?? '',
          'email': email ?? '',
        }),
      );
      return response;
    } catch (e) {
      rethrow;
    }
  }
}

// Global helpers for loading
void showLoading() {
  // Use nb_utils or simple overlay
  toast("تکایە چاوەڕێ بکە...");
}

void hideLoading() {
  // Hide logic
}

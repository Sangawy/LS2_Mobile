import 'package:flutter/material.dart';
import '../models/home_data.dart';
import '../services/api_service.dart';

class HomeProvider extends ChangeNotifier {
  final ApiService _apiService = ApiService();

  CompanyInfoModel? _companyInfo;
  List<PromotionalSlideModel> _slides = [];
  List<dynamic> _branches = [];
  bool _isLoading = false;
  String? _error;

  CompanyInfoModel? get companyInfo => _companyInfo;
  List<PromotionalSlideModel> get slides => _slides;
  List<dynamic> get branches => _branches;
  bool get isLoading => _isLoading;
  String? get error => _error;

  Future<void> fetchHomeData() async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final response = await _apiService.getHomeData();
      if (response.data['success'] == true) {
        final data = response.data['data'];

        if (data['company_info'] != null) {
          _companyInfo = CompanyInfoModel.fromJson(data['company_info']);
        }

        if (data['slides'] != null && (data['slides'] as List).isNotEmpty) {
          _slides = (data['slides'] as List)
              .map((e) => PromotionalSlideModel.fromJson(e))
              .toList();
        } else {
          // Try fetching from dedicated slides action if home data doesn't have them
          final slidesRes = await _apiService.getSlides();
          if (slidesRes.data['success'] == true &&
              slidesRes.data['data'] != null &&
              slidesRes.data['data']['slides'] != null) {
            _slides = (slidesRes.data['data']['slides'] as List)
                .map((e) => PromotionalSlideModel.fromJson(e))
                .toList();
          }
        }
      } else {
        _error = response.data['message'];
      }
    } catch (e) {
      _error = 'Failed to fetch dashboard data.';
    }

    _isLoading = false;
    notifyListeners();
  }

  Future<void> fetchBranches() async {
    _isLoading = true;
    notifyListeners();
    try {
      final response = await _apiService.getBranches();
      if (response.data['success'] == true) {
        final data = response.data['data'];
        if (data is Map && data.containsKey('warehouses')) {
          _branches = data['warehouses'];
        } else {
          _branches = data;
        }
      }
    } catch (e) {
      _error = 'Failed to fetch branches.';
    }
    _isLoading = false;
    notifyListeners();
  }
}

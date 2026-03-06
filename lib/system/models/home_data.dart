class CompanyInfoModel {
  final String name;
  final String? logoUrl;
  final String? phone;
  final String? email;
  final String? address;

  CompanyInfoModel({
    required this.name,
    this.logoUrl,
    this.phone,
    this.email,
    this.address,
  });

  factory CompanyInfoModel.fromJson(Map<String, dynamic> json) {
    return CompanyInfoModel(
      name: json['company_name'] ?? 'LS2 Logistics',
      logoUrl: json['logo_path'],
      phone: json['phone_number'],
      email: json['email_address'],
      address: json['office_address'],
    );
  }
}

class PromotionalSlideModel {
  final int id;
  final String imageUrl;
  final String? title;
  final String? description;

  PromotionalSlideModel({
    required this.id,
    required this.imageUrl,
    this.title,
    this.description,
  });

  factory PromotionalSlideModel.fromJson(Map<String, dynamic> json) {
    return PromotionalSlideModel(
      id: int.parse(json['id'].toString()),
      imageUrl: json['image_url'] ?? json['image_path'] ?? '',
      title: json['title'],
      description: json['subtitle'] ?? json['description'],
    );
  }
}

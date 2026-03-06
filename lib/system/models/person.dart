class Person {
  final int id;
  final String naw;
  final String nameEn;
  final String logo;
  final String mobil;
  final String? address;
  final String? email;
  final String? country;
  final String? notes;
  final String? pCode;
  final int isActive;

  Person({
    required this.id,
    required this.naw,
    required this.nameEn,
    required this.logo,
    required this.mobil,
    this.address,
    this.email,
    this.country,
    this.notes,
    this.pCode,
    this.isActive = 1,
  });

  factory Person.fromJson(Map<String, dynamic> json) {
    return Person(
      id: int.parse(json['id'].toString()),
      naw: json['Naw'] ?? json['naw'] ?? '',
      nameEn: json['Name_en'] ?? json['name_en'] ?? '',
      logo: json['Logo'] ?? json['logo'] ?? '',
      mobil: json['Mobil'] ?? json['mobil'] ?? '',
      address: json['Address'] ?? json['address'],
      email: json['Email'] ?? json['email'],
      country: json['Country'] ?? json['country'],
      notes: json['Notes'] ?? json['notes'],
      pCode: json['p_code'] ?? json['persson_code'],
      isActive: int.tryParse(
              (json['Is_Active'] ?? json['is_active'] ?? '1').toString()) ??
          1,
    );
  }
}

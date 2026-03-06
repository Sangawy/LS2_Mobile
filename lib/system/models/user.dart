class UserModel {
  final int id;
  final String naw;
  final String nameEn;
  final String logo;
  final String mobil;
  final String? address;
  final String userType; // 'customer' or 'user'
  final String? roleName;
  final int? roleId;
  final int? defaultWarehouseId;

  UserModel({
    required this.id,
    required this.naw,
    required this.nameEn,
    required this.logo,
    required this.mobil,
    this.address,
    required this.userType,
    this.roleName,
    this.roleId,
    this.defaultWarehouseId,
  });

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: int.parse(json['id'].toString()),
      naw: json['Naw'] ?? json['Name_en'] ?? '',
      nameEn: json['Name_en'] ?? '',
      logo: json['Logo'] ?? '',
      mobil: json['Mobil'] ?? '',
      address: json['Address'],
      userType: json['user_type'] ?? 'customer',
      roleName: json['Role_Name'],
      roleId: json['Role_ID'] != null
          ? int.tryParse(json['Role_ID'].toString())
          : null,
      defaultWarehouseId: json['Default_Warehouse_ID'] != null
          ? int.tryParse(json['Default_Warehouse_ID'].toString())
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'Naw': naw,
      'Name_en': nameEn,
      'Logo': logo,
      'Mobil': mobil,
      'Address': address,
      'user_type': userType,
      'Role_Name': roleName,
      'Role_ID': roleId,
      'Default_Warehouse_ID': defaultWarehouseId,
    };
  }
}

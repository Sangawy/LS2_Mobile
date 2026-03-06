class BoxModel {
  int? boxId;
  int? shipmentId;
  int boxNumber;
  int pieces;
  double weightKg;
  double lengthCm;
  double widthCm;
  double heightCm;
  double cbm;
  int? commodityTypeId;
  String? commodityName;
  double declaredValue;
  String contentsDescription;
  bool isCopy;
  bool hasBattery;
  String? specialType;
  String? specialNotes;

  BoxModel({
    this.boxId,
    this.shipmentId,
    required this.boxNumber,
    this.pieces = 1,
    this.weightKg = 0.0,
    this.lengthCm = 0.0,
    this.widthCm = 0.0,
    this.heightCm = 0.0,
    this.cbm = 0.0,
    this.commodityTypeId,
    this.commodityName,
    this.declaredValue = 0.0,
    this.contentsDescription = '',
    this.isCopy = false,
    this.hasBattery = false,
    this.specialType,
    this.specialNotes,
  });

  factory BoxModel.fromJson(Map<String, dynamic> json) {
    return BoxModel(
      boxId: int.tryParse(
          json['Box_ID']?.toString() ?? json['box_id']?.toString() ?? ''),
      shipmentId: int.tryParse(json['Shipment_ID']?.toString() ??
          json['shipment_id']?.toString() ??
          ''),
      boxNumber: int.tryParse(json['Box_Number']?.toString() ??
              json['box_number']?.toString() ??
              '1') ??
          1,
      pieces: int.tryParse(json['Pieces']?.toString() ??
              json['pieces']?.toString() ??
              '1') ??
          1,
      weightKg: double.tryParse(json['Weight_KG']?.toString() ??
              json['weight_kg']?.toString() ??
              '0') ??
          0.0,
      lengthCm: double.tryParse(json['Length_CM']?.toString() ??
              json['length_cm']?.toString() ??
              json['Length_cm']?.toString() ??
              '0') ??
          0.0,
      widthCm: double.tryParse(json['Width_CM']?.toString() ??
              json['width_cm']?.toString() ??
              json['Width_cm']?.toString() ??
              '0') ??
          0.0,
      heightCm: double.tryParse(json['Height_CM']?.toString() ??
              json['height_cm']?.toString() ??
              json['Height_cm']?.toString() ??
              '0') ??
          0.0,
      cbm: double.tryParse(
              json['CBM']?.toString() ?? json['cbm']?.toString() ?? '0') ??
          0.0,
      commodityTypeId: int.tryParse(json['CommodityType_ID']?.toString() ??
          json['Commodity_Type_ID']?.toString() ??
          json['commodity_type_id']?.toString() ??
          ''),
      commodityName: json['Commodity_Name_en'] ??
          json['Commodity_Name'] ??
          json['commodity_name'],
      declaredValue: double.tryParse(json['Declared_Value']?.toString() ??
              json['declared_value']?.toString() ??
              '0') ??
          0.0,
      contentsDescription: json['Contents_Description']?.toString() ??
          json['contents_description']?.toString() ??
          '',
      isCopy: (json['Is_Copy']?.toString() == '1' ||
          json['Is_Copy'] == true ||
          json['is_copy']?.toString() == '1'),
      hasBattery: (json['Has_Battery']?.toString() == '1' ||
          json['Has_Battery'] == true ||
          json['has_battery']?.toString() == '1'),
      specialType: json['Special_Type'] ?? json['special_type'],
      specialNotes: json['Special_Notes'] ?? json['special_notes'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      if (boxId != null) 'box_id': boxId,
      'box_number': boxNumber,
      'pieces': pieces,
      'weight_kg': weightKg,
      'length_cm': lengthCm,
      'width_cm': widthCm,
      'height_cm': heightCm,
      'cbm': cbm,
      'commodity_type_id': commodityTypeId,
      'declared_value': declaredValue,
      'contents_description': contentsDescription,
      'is_copy': isCopy ? 1 : 0,
      'has_battery': hasBattery ? 1 : 0,
      'special_type': specialType,
      'special_notes': specialNotes,
    };
  }

  void calculateCbm() {
    if (lengthCm > 0 && widthCm > 0 && heightCm > 0) {
      cbm = (lengthCm * widthCm * heightCm) / 1000000.0;
    }
  }
}

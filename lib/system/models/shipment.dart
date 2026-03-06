class ShipmentModel {
  final int shipmentId;
  final String trackingNumber;
  final String? shipmentDate;
  final int totalBoxes;
  final int totalPieces;
  final double weight;
  final double cbm;
  final String? manifestNumber;
  final int? currentStatusId;
  final String statusCode;
  final String statusNameEn;
  final String originWarehouse;
  final String shippingTypeName;
  final String? manifestDate;
  final String? estimatedArrivalDate;
  final String? commodityType;
  final String? shipmentMode;
  final String? additionalNotes;
  final String? internationalCarrier;

  final String? customerName;
  final String? customerLogo;
  final String? customerNaw;
  final String? customerMobil;
  final String? customerAddress;
  final int? customerPerssonId;
  final int copyCount;
  final int batteryCount;

  final String? senderName;
  final String? senderPhone;
  final String? destinationWarehouse;
  final String? otherName;

  final String? supplierCompanyName;
  final String? supplierReferenceNumber;
  final String? updatedAt;
  final String? createdAt;

  ShipmentModel({
    required this.shipmentId,
    required this.trackingNumber,
    this.shipmentDate,
    required this.totalBoxes,
    required this.totalPieces,
    required this.weight,
    required this.cbm,
    this.manifestNumber,
    this.currentStatusId,
    required this.statusCode,
    required this.statusNameEn,
    required this.originWarehouse,
    required this.shippingTypeName,
    this.manifestDate,
    this.estimatedArrivalDate,
    this.commodityType,
    this.shipmentMode,
    this.additionalNotes,
    this.internationalCarrier,
    this.customerName,
    this.customerLogo,
    this.customerNaw,
    this.customerMobil,
    this.customerAddress,
    this.senderName,
    this.senderPhone,
    this.destinationWarehouse,
    this.otherName,
    this.supplierCompanyName,
    this.supplierReferenceNumber,
    this.updatedAt,
    this.createdAt,
    this.customerPerssonId,
    this.copyCount = 0,
    this.batteryCount = 0,
  });

  factory ShipmentModel.fromJson(Map<String, dynamic> json) {
    return ShipmentModel(
      shipmentId: int.parse(json['Shipment_ID'].toString()),
      trackingNumber: json['Tracking_Number'] ?? '',
      shipmentDate: json['Shipment_Date'],
      totalBoxes: int.parse(json['Total_Boxes']?.toString() ?? '0'),
      totalPieces: int.parse(json['Total_Pieces']?.toString() ?? '0'),
      weight: double.parse(json['Declared_Total_Weight_KG']?.toString() ?? '0'),
      cbm: double.parse(json['Declared_Total_CBM']?.toString() ?? '0'),
      manifestNumber: json['Manifest_Number'],
      currentStatusId: json['Current_Status_ID'] != null
          ? int.tryParse(json['Current_Status_ID'].toString())
          : null,
      statusCode: json['Status_Code'] ?? '',
      statusNameEn: json['Status_Name_en'] ?? '',
      originWarehouse: json['Origin_Warehouse'] ?? 'N/A',
      shippingTypeName: json['Shipping_Type_Name'] ?? 'N/A',
      manifestDate: json['Manifest_Date'],
      estimatedArrivalDate: json['Estimated_Arrival_Date'],
      commodityType: json['Commodity_Type_Name'],
      shipmentMode: json['Shipment_Mode'],
      additionalNotes: json['Additional_Notes'],
      internationalCarrier:
          json['International_Carrier'] ?? json['International_Carrier_Name'],
      customerName: json['Customer_Name_en'] ?? json['Customer_Name'],
      customerLogo: json['Customer_Logo'],
      customerNaw: json['Customer_Naw'],
      customerMobil: json['Customer_Mobil'],
      customerAddress: json['Customer_Address'],
      senderName: json['Sender_Name'],
      senderPhone: json['Sender_Phone'],
      destinationWarehouse: json['Destination_Warehouse'],
      otherName: json['other_name'],
      supplierCompanyName: json['Supplier_Company_Name'],
      supplierReferenceNumber: json['Supplier_Reference_Number'],
      updatedAt: json['Updated_At'],
      createdAt: json['Created_At'],
      customerPerssonId: json['Customer_Persson_ID'] != null
          ? int.tryParse(json['Customer_Persson_ID'].toString())
          : null,
      copyCount: int.tryParse(json['copy_count']?.toString() ?? '0') ?? 0,
      batteryCount: int.tryParse(json['battery_count']?.toString() ?? '0') ?? 0,
    );
  }
}

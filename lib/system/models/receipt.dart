class ReceiptModel {
  final int receiptId;
  final int customerId;
  final String customerName;
  final String? customerNaw;
  final int warehouseId;
  final String warehouseName;
  final String receivedByName;
  final String? receivedByPhone;
  final String? receiverIdImagePath;
  final String? notes;
  final String? receiptDate;
  final String generatedByName;
  final int itemsCount;
  final String? customerMobil;

  ReceiptModel({
    required this.receiptId,
    required this.customerId,
    required this.customerName,
    this.customerNaw,
    required this.warehouseId,
    required this.warehouseName,
    required this.receivedByName,
    this.receivedByPhone,
    this.receiverIdImagePath,
    this.notes,
    this.receiptDate,
    required this.generatedByName,
    required this.itemsCount,
    this.customerMobil,
  });

  factory ReceiptModel.fromJson(Map<String, dynamic> json) {
    return ReceiptModel(
      receiptId: int.parse(json['Receipt_ID'].toString()),
      customerId: int.parse(json['Customer_Persson_ID']?.toString() ?? '0'),
      customerName: json['Customer_Name'] ?? 'N/A',
      customerNaw: json['Customer_Naw'],
      warehouseId: int.parse(json['Receiving_Warehouse_ID']?.toString() ?? '0'),
      warehouseName: json['Warehouse_Name'] ?? 'N/A',
      receivedByName: json['Received_By_Name'] ?? '',
      receivedByPhone: json['Received_By_Phone'],
      receiverIdImagePath: json['Receiver_ID_ImagePath'],
      notes: json['Notes'],
      receiptDate: json['Receipt_Date'],
      generatedByName: json['Generated_By_Name'] ?? 'Staff',
      itemsCount: int.parse(json['Items_Count']?.toString() ?? '0'),
      customerMobil: json['Customer_Phone'],
    );
  }
}

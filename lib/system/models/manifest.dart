class Manifest {
  final int id;
  final String manifestNumber;
  final String? blNumber;
  final String manifestType;
  final String? containerNumber;
  final String? truckNumber;
  final String? departureWarehouse;
  final String? arrivalWarehouse;
  final String? departureDate;
  final String? arrivalDate;
  final int totalShipments;
  final String status;
  final String? carrierName;
  final String? shipmentMode;
  final String? containerType;
  final String? incoterm;
  final String? portOfLoading;
  final String? portOfDischarge;
  final String? clearingAgent;
  final String? actualArrivalDate;
  final String? createdAt;
  final String? consigneeCompany;
  final String? notifyParty;

  final String? additionalNotes;
  final String? customerName;

  final String? sealNumber;
  final String? vesselArrivalDate;
  final double? clearanceFee;
  final String? currency;
  final String? cargoDescription;
  final double? weightKg;
  final int? numberOfPackages;
  final double? cbm;
  final String? documentsPath; // JSON string
  final String? merchantKurdishName;
  final String? customerCode;
  final String? customerPhone;

  Manifest({
    required this.id,
    required this.manifestNumber,
    this.blNumber,
    required this.manifestType,
    this.containerNumber,
    this.truckNumber,
    this.departureWarehouse,
    this.arrivalWarehouse,
    this.departureDate,
    this.arrivalDate,
    required this.totalShipments,
    required this.status,
    this.carrierName,
    this.shipmentMode,
    this.containerType,
    this.incoterm,
    this.portOfLoading,
    this.portOfDischarge,
    this.clearingAgent,
    this.actualArrivalDate,
    this.createdAt,
    this.consigneeCompany,
    this.notifyParty,
    this.additionalNotes,
    this.customerName,
    this.sealNumber,
    this.vesselArrivalDate,
    this.clearanceFee,
    this.currency,
    this.cargoDescription,
    this.weightKg,
    this.numberOfPackages,
    this.cbm,
    this.documentsPath,
    this.merchantKurdishName,
    this.customerCode,
    this.customerPhone,
  });

  factory Manifest.fromJson(Map<String, dynamic> json) {
    return Manifest(
      id: int.parse(json['Manifest_ID'].toString()),
      manifestNumber: json['Manifest_Number'] ?? '',
      blNumber: json['BL_Number'],
      manifestType: json['Manifest_Type'] ?? 'INTERNATIONAL',
      containerNumber: json['Container_Number'],
      truckNumber: json['Truck_Number'],
      departureWarehouse: json['Departure_Warehouse'],
      arrivalWarehouse: json['Arrival_Warehouse'],
      departureDate: json['Departure_Date'],
      arrivalDate: json['Estimated_Arrival_Date'],
      totalShipments: int.parse((json['Total_Shipments'] ?? 0).toString()),
      status: json['Status'] ?? 'Draft',
      carrierName: json['Carrier_Name'],
      shipmentMode: json['Shipment_Mode'] ?? json['Mode'],
      containerType: json['Container_Type_Name'] ?? json['Container_Type'],
      incoterm: json['Incoterm'],
      portOfLoading: json['Port_Of_Loading_Name'] ?? json['Port_Of_Loading'],
      portOfDischarge:
          json['Port_Of_Discharge_Name'] ?? json['Port_Of_Discharge'],
      clearingAgent: json['Clearing_Agent_Name'] ?? json['Clearing_Agent'],
      actualArrivalDate: json['Actual_Arrival_Date'],
      createdAt: json['Created_At'],
      consigneeCompany:
          json['consignee_company_name'] ?? json['Consignee_Company'],
      notifyParty: json['Notify_Party_Name'] ?? json['Notify_Party'],
      additionalNotes: json['Additional_Notes'] ?? json['Notes'],
      customerName: json['Customer_Name'] ?? json['Merchant_Name'],
      sealNumber: json['Seal_Number'],
      vesselArrivalDate: json['Vessel_Arrival_Date'],
      clearanceFee: double.tryParse(json['Clearance_Fee'].toString()),
      currency: json['Currency'],
      cargoDescription: json['Cargo_Description'],
      weightKg: double.tryParse(json['Weight_KG'].toString()),
      numberOfPackages: int.tryParse(json['Number_Of_Packages'].toString()),
      cbm: double.tryParse(json['CBM'].toString()),
      documentsPath: json['Documents_Path'],
      merchantKurdishName:
          json['Merchant_Kurdish_Name'] ?? json['Customer_Naw'],
      customerCode: json['Customer_Code'] ?? json['persson_code'],
      customerPhone: json['Customer_Phone'] ?? json['Mobil'],
    );
  }
}

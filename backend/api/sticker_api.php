<?php
/**
 * Sticker API - Provides shipment sticker data for printing
 */

header('Access-Control-Allow-Origin: *');
header('Access-Control-Allow-Methods: GET, POST, OPTIONS');
header('Access-Control-Allow-Headers: Content-Type, Authorization, X-Requested-With');
header('Content-Type: application/json; charset=utf-8');

if ($_SERVER['REQUEST_METHOD'] === 'OPTIONS') {
    exit(0);
}

require_once __DIR__ . '/../config/database.php';

function sendResponse($success, $message, $data = null) {
    echo json_encode([
        'success' => $success,
        'message' => $message,
        'data' => $data
    ], JSON_UNESCAPED_UNICODE);
    exit;
}

$shipmentId = intval($_REQUEST['shipment_id'] ?? 0);

if (!$shipmentId) {
    sendResponse(false, 'Shipment ID is required');
}

try {
    // Fetch shipment details for sticker
    $stmt = $pdo->prepare("SELECT s.*, 
                        p.Name_en as Customer_Name, p.Naw as Customer_Name_Ku, p.Mobil as Customer_Phone,
                        ow.Warehouse_Name as Origin_Warehouse,
                        dw.Warehouse_Name as Destination_Warehouse,
                        ct.Commodity_Name_en as Commodity_Type
                    FROM shipments_tb s
                    LEFT JOIN persson_tb p ON s.Customer_Persson_ID = p.id
                    LEFT JOIN warehouses_tb ow ON s.Origin_Warehouse_ID = ow.Warehouse_ID
                    LEFT JOIN warehouses_tb dw ON s.Final_Destination_Warehouse_ID = dw.Warehouse_ID
                    LEFT JOIN commoditytypes_tb ct ON s.Default_Commodity_Type_ID = ct.CommodityType_ID
                    WHERE s.Shipment_ID = ?");
    $stmt->execute([$shipmentId]);
    $shipment = $stmt->fetch(PDO::FETCH_ASSOC);
    
    if (!$shipment) {
        sendResponse(false, 'Shipment not found');
    }
    
    sendResponse(true, 'Sticker data retrieved', $shipment);
    
} catch (PDOException $e) {
    sendResponse(false, 'Database error: ' . $e->getMessage());
}

<?php
header('Content-Type: application/json');
header('Access-Control-Allow-Origin: *');
header('Access-Control-Allow-Methods: GET, POST, PUT, DELETE');
header('Access-Control-Allow-Headers: Content-Type');

require_once '../../config/database.php';

if ($_SERVER['REQUEST_METHOD'] !== 'PUT') {
    http_response_code(405);
    echo json_encode(['success' => false, 'error' => 'Method not allowed']);
    exit;
}

try {
    $input = json_decode(file_get_contents('php://input'), true);
    
    if (!$input) {
        throw new Exception('Invalid JSON input');
    }
    
    $warehouse_id = $input['id'] ?? '';
    $name = $input['name'] ?? '';
    $location = $input['location'] ?? '';
    $phone = $input['phone'] ?? '';
    $maps_link = $input['maps_link'] ?? '';
    $address_details = $input['address_details'] ?? '';
    $manager_name = $input['manager_name'] ?? '';
    $services = $input['services'] ?? '';
    $is_active = $input['is_active'] ?? 1;
    $display_order = $input['display_order'] ?? 0;
    
    if (empty($warehouse_id) || empty($name) || empty($location)) {
        throw new Exception('ID, name and location are required');
    }
    
    // Use the unified Database connection from config/database.php
    if (!isset($pdo) || !($pdo instanceof PDO)) {
        $db = new Database();               // create Database helper
        $pdo = $db->getConnection();        // obtain shared PDO
    }
    
    $stmt = $pdo->prepare("UPDATE warehouses_tb SET name = ?, location = ?, phone = ?, maps_link = ?, address_details = ?, manager_name = ?, services = ?, is_active = ?, display_order = ? WHERE id = ?");
    $stmt->execute([$name, $location, $phone, $maps_link, $address_details, $manager_name, $services, $is_active, $display_order, $warehouse_id]);
    
    if ($stmt->rowCount() > 0) {
        echo json_encode([
            'success' => true,
            'message' => 'Warehouse updated successfully'
        ]);
    } else {
        throw new Exception('Warehouse not found or no changes made');
    }
} catch(Exception $e) {
    http_response_code(400);
    echo json_encode([
        'success' => false,
        'error' => $e->getMessage()
    ]);
}
?>

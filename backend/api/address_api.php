<?php
/**
 * Address API - Provides address/location data for dropdowns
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

$action = $_REQUEST['action'] ?? '';

switch ($action) {
    case 'getAddressesForDropdown':
        try {
            // Fetch all addresses for dropdown
            $stmt = $pdo->query("SELECT id, address_name, address_name_en, address_name_ku, address_name_ar 
                               FROM addresses_tb 
                               WHERE is_active = 1 
                               ORDER BY address_name ASC");
            $addresses = $stmt->fetchAll(PDO::FETCH_ASSOC);
            sendResponse(true, 'Addresses retrieved', $addresses);
        } catch (PDOException $e) {
            // If table doesn't exist, return empty array
            sendResponse(true, 'No addresses available', []);
        }
        break;
        
    case 'getAddress':
        $id = intval($_REQUEST['id'] ?? 0);
        if (!$id) {
            sendResponse(false, 'Address ID is required');
        }
        try {
            $stmt = $pdo->prepare("SELECT * FROM addresses_tb WHERE id = ?");
            $stmt->execute([$id]);
            $address = $stmt->fetch(PDO::FETCH_ASSOC);
            
            if (!$address) {
                sendResponse(false, 'Address not found');
            }
            
            sendResponse(true, 'Address retrieved', $address);
        } catch (PDOException $e) {
            sendResponse(false, 'Database error: ' . $e->getMessage());
        }
        break;
        
    case 'getAddressDesignSettings':
        $addressId = intval($_REQUEST['address_id'] ?? 0);
        if (!$addressId) {
            sendResponse(false, 'Address ID is required');
        }
        try {
            $stmt = $pdo->prepare("SELECT design_settings FROM addresses_tb WHERE id = ?");
            $stmt->execute([$addressId]);
            $settings = $stmt->fetchColumn();
            
            if ($settings) {
                sendResponse(true, 'Design settings retrieved', json_decode($settings, true));
            } else {
                sendResponse(true, 'No design settings found', []);
            }
        } catch (PDOException $e) {
            sendResponse(true, 'No design settings available', []);
        }
        break;
        
    default:
        sendResponse(false, 'Invalid action');
        break;
}

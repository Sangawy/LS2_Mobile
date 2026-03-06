<?php
/**
 * Activity Logger Helper
 * فانکشنی تۆمارکردنی چالاکیەکان
 */

/**
 * Log an activity to the activity_logs_tb table
 * 
 * @param PDO $pdo Database connection
 * @param string $activityType Type of activity (login, logout, create, update, delete, view, etc.)
 * @param string $description Description of the activity
 * @param string|null $tableName Name of the affected table
 * @param int|null $recordId ID of the affected record
 * @param int|null $userId User ID (uses session if not provided)
 * @return bool Success status
 */
function logActivity($pdo, $activityType, $description, $tableName = null, $recordId = null, $userId = null) {
    try {
        // Get user ID from session if not provided
        if ($userId === null) {
            $userId = (isset($_SESSION['user_id']) ? $_SESSION['user_id'] : null);
        }
        
        // Get IP address
        $ipAddress = getClientIP();
        
        $sql = "INSERT INTO activity_logs_tb 
                (User_ID, Activity_Type, Description, IP_Address, Table_Name, Record_ID, Created_At) 
                VALUES 
                (:user_id, :activity_type, :description, :ip_address, :table_name, :record_id, NOW())";
        
        $stmt = $pdo->prepare($sql);
        $stmt->execute([
            ':user_id' => $userId,
            ':activity_type' => $activityType,
            ':description' => $description,
            ':ip_address' => $ipAddress,
            ':table_name' => $tableName,
            ':record_id' => $recordId
        ]);
        
        return true;
    } catch (Exception $e) {
        error_log("Activity Logger Error: " . $e->getMessage());
        return false;
    }
}

/**
 * Get client IP address
 * 
 * @return string IP address
 */
function getClientIP() {
    $ipKeys = [
        'HTTP_CLIENT_IP',
        'HTTP_X_FORWARDED_FOR',
        'HTTP_X_FORWARDED',
        'HTTP_X_CLUSTER_CLIENT_IP',
        'HTTP_FORWARDED_FOR',
        'HTTP_FORWARDED',
        'REMOTE_ADDR'
    ];
    
    foreach ($ipKeys as $key) {
        if (!empty($_SERVER[$key])) {
            $ip = $_SERVER[$key];
            // If it's a comma-separated list (proxies), get the first one
            if (strpos($ip, ',') !== false) {
                $ip = trim(explode(',', $ip)[0]);
            }
            // Validate IP
            if (filter_var($ip, FILTER_VALIDATE_IP)) {
                return $ip;
            }
        }
    }
    
    return '0.0.0.0';
}

/**
 * Log login activity
 */
function logLogin($pdo, $userId, $userName) {
    return logActivity($pdo, 'login', "User $userName logged in", 'users_tb', $userId, $userId);
}

/**
 * Log logout activity
 */
function logLogout($pdo, $userId = null, $userName = null) {
    if ($userId === null) {
        $userId = (isset($_SESSION['user_id']) ? $_SESSION['user_id'] : null);
        $userName = (isset($_SESSION['user_fullname']) ? $_SESSION['user_fullname'] : 'Unknown');
    }
    return logActivity($pdo, 'logout', "User $userName logged out", 'users_tb', $userId, $userId);
}

/**
 * Log create activity
 */
function logCreate($pdo, $tableName, $recordId, $description) {
    return logActivity($pdo, 'create', $description, $tableName, $recordId);
}

/**
 * Log update activity
 */
function logUpdate($pdo, $tableName, $recordId, $description) {
    return logActivity($pdo, 'update', $description, $tableName, $recordId);
}

/**
 * Log delete activity
 */
function logDelete($pdo, $tableName, $recordId, $description) {
    return logActivity($pdo, 'delete', $description, $tableName, $recordId);
}

/**
 * Log view activity
 */
function logView($pdo, $tableName, $recordId, $description) {
    return logActivity($pdo, 'view', $description, $tableName, $recordId);
}

/**
 * Log export activity
 */
function logExport($pdo, $tableName, $description) {
    return logActivity($pdo, 'export', $description, $tableName, null);
}

/**
 * Log payment activity
 */
function logPayment($pdo, $recordId, $description) {
    return logActivity($pdo, 'payment', $description, 'payments', $recordId);
}

/**
 * Log voucher activity
 */
function logVoucher($pdo, $recordId, $description) {
    return logActivity($pdo, 'voucher', $description, 'erp_journal_vouchers_tb', $recordId);
}

/**
 * Log shipment activity
 */
function logShipment($pdo, $recordId, $description) {
    return logActivity($pdo, 'shipment', $description, 'shipments_tb', $recordId);
}

/**
 * Log manifest activity
 */
function logManifest($pdo, $recordId, $description) {
    return logActivity($pdo, 'manifest', $description, 'manifests_tb', $recordId);
}

/**
 * Log backup activity
 */
function logBackup($pdo, $description) {
    return logActivity($pdo, 'backup', $description, null, null);
}

/**
 * Log settings change
 */
function logSettings($pdo, $description) {
    return logActivity($pdo, 'settings', $description, 'settings_tb', null);
}

/**
 * Log password change
 */
function logPasswordChange($pdo, $userId) {
    return logActivity($pdo, 'password_change', "User changed password", 'users_tb', $userId, $userId);
}

/**
 * Log error
 */
function logError($pdo, $description, $tableName = null, $recordId = null) {
    return logActivity($pdo, 'error', $description, $tableName, $recordId);
}

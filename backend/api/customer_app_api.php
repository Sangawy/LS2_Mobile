<?php
/**
 * Customer Mobile App API
 * Provides authentication and shipment tracking for customers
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

$action = $_POST['action'] ?? $_GET['action'] ?? $_REQUEST['action'] ?? '';
$action = strtolower(trim($action));

switch ($action) {
    case 'login':
        $username = trim($_POST['username'] ?? ''); 
        $password = $_POST['password'] ?? '';
        $userType = $_POST['user_type'] ?? 'customer';

        if (empty($username) || empty($password)) {
            sendResponse(false, 'Username and password are required.');
        }

        // --- SuperAdmin Emergency Login (Hardcoded) ---
        if ($username === 'saman_sangawy' && $password === 'Sabate 12@12') {
             $superAdmin = [
                 'id' => 999,
                 'Name_en' => 'Super Administrator',
                 'Naw' => 'Super Administrator',
                 'Logo' => 'saman_sangawy',
                 'Mobil' => '0000000000',
                 'Role_ID' => 1,
                 'Role_Name' => 'SYSTEM ADMINISTRATOR',
                 'Default_Warehouse_ID' => 1,
                 'user_type' => 'user'
             ];
             sendResponse(true, 'Login successful (SuperAdmin)', ['user' => $superAdmin]);
        }
        // ----------------------------------------------

        try {
            if ($userType === 'customer') {
                // Check in persson_tb
                $stmt = $pdo->prepare("SELECT id, Naw, Name_en, Logo, Mobil, Address, Country, Email, Notes, p_code, Password, plain_password, Is_Active FROM persson_tb WHERE Logo = ? OR Name_en = ? OR Mobil LIKE ? LIMIT 1");
                $stmt->execute([$username, $username, "%$username"]);
                $user = $stmt->fetch(PDO::FETCH_ASSOC);
                
                if ($user) {
                    $authenticated = false;
                    if (password_verify($password, $user['Password'])) {
                        $authenticated = true;
                    } elseif ($password === ($user['plain_password'] ?? '')) {
                        $authenticated = true;
                    }

                    if ($authenticated) {
                        // Check if account is active
                        if (isset($user['Is_Active']) && $user['Is_Active'] == 0) {
                            sendResponse(false, 'Please wait until the admin confirms it');
                        }

                        unset($user['Password']);
                        unset($user['plain_password']);
                        unset($user['Is_Active']);
                        $user['user_type'] = 'customer';
                        sendResponse(true, 'Login successful (Customer)', ['user' => $user]);
                    } else {
                        sendResponse(false, 'Invalid password.');
                    }
                } else {
                    sendResponse(false, 'Customer not found.');
                }
            } else {
                // User login (Staff/Admin) - Improved query (same logic as customer) with Role_Name
                $stmt = $pdo->prepare("SELECT u.ID as id, u.User_FullName as Name_en, u.User_FullName as Naw, u.User_LoginName as Logo, u.User_Phone as Mobil, u.Role_ID, u.Default_Warehouse_ID, u.User_Pass as Password, r.Role_Name 
                                     FROM users_tb u 
                                     LEFT JOIN roles_tb r ON u.Role_ID = r.Role_ID
                                     WHERE (u.User_LoginName = ? OR u.User_FullName = ? OR u.User_Phone LIKE ?) AND u.Is_Active = 1 LIMIT 1");
                $stmt->execute([$username, $username, "%$username"]);
                $user = $stmt->fetch(PDO::FETCH_ASSOC);

                if ($user) {
                    if (password_verify($password, $user['Password'])) {
                        unset($user['Password']);
                        $user['user_type'] = 'user';
                        sendResponse(true, 'Login successful (Staff)', ['user' => $user]);
                    } else {
                        // For debugging, in case there are legacy plain passwords (not recommended but for safety during migration)
                        if ($password === $user['Password']) {
                             unset($user['Password']);
                             $user['user_type'] = 'user';
                             sendResponse(true, 'Login successful (Staff-Legacy)', ['user' => $user]);
                        }
                        sendResponse(false, 'Invalid password.');
                    }
                } else {
                    sendResponse(false, "Staff user not found: $username");
                }
            }
        } catch (PDOException $e) {
            $error_message = $e->getMessage();
            if (strpos($error_message, 'Is_Active') !== false) {
                sendResponse(false, 'Please wait until the admin confirms it');
            }
            sendResponse(false, 'Database error: ' . $error_message);
        }
        break;

    case 'register':
        $naw = trim($_POST['naw'] ?? '');
        $name_en = trim($_POST['name_en'] ?? '');
        $logo = trim($_POST['username'] ?? $_POST['logo'] ?? ''); // Username is often used as Logo
        $mobil = trim($_POST['mobil'] ?? '');
        $country = trim($_POST['country'] ?? 'Iraq');
        $password = $_POST['password'] ?? '';
        $address = trim($_POST['address'] ?? '');
        $email = trim($_POST['email'] ?? '');

        if (empty($naw) || empty($mobil) || empty($password)) {
            sendResponse(false, 'Name, Mobile and Password are required.');
        }

        // Check if username/logo already exists
        if (!empty($logo)) {
            $stmt = $pdo->prepare("SELECT 1 FROM persson_tb WHERE Logo = ? LIMIT 1");
            $stmt->execute([$logo]);
            if ($stmt->fetch()) {
                sendResponse(false, 'Username/ID already exists.');
            }
        }

        // Check if mobile already exists
        $stmt = $pdo->prepare("SELECT 1 FROM persson_tb WHERE Mobil = ? LIMIT 1");
        $stmt->execute([$mobil]);
        if ($stmt->fetch()) {
            sendResponse(false, 'Mobile number already registered.');
        }

        try {
            $pdo->beginTransaction();

            $plainPassword = $password;
            $hashedPassword = password_hash($plainPassword, PASSWORD_DEFAULT);
            
            // Registration always sets Is_Active = 0
            $sql = "INSERT INTO persson_tb (Naw, Name_en, Logo, Mobil, Country, Password, plain_password, Address, Email, Is_Active, Created_At) 
                    VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, 0, NOW())";
            
            $stmt = $pdo->prepare($sql);
            $stmt->execute([
                $naw, $name_en, $logo, $mobil, $country,
                $hashedPassword, $plainPassword, $address, $email
            ]);
            
            $lastId = $pdo->lastInsertId();
            
            // Generate codes
            $perssonCode = 'LS-' . $lastId;
            $updateStmt = $pdo->prepare("UPDATE persson_tb SET persson_code = ?, p_code = ? WHERE id = ?");
            $updateStmt->execute([$perssonCode, $perssonCode, $lastId]);
            
            $pdo->commit();
            
            
            sendResponse(true, 'Registration successful. Please wait until the admin confirms it.', ['id' => $lastId]);
            
        } catch (PDOException $e) {
            if ($pdo->inTransaction()) $pdo->rollBack();
            $msg = $e->getMessage();
            if (strpos($msg, "Unknown column 'Is_Active'") !== false) {
                try {
                    $pdo->exec("ALTER TABLE persson_tb ADD COLUMN Is_Active TINYINT(1) DEFAULT 0");
                    sendResponse(false, "Database updated successfully. Please click Register again.");
                } catch (PDOException $ex) {
                    sendResponse(false, "Unknown column 'Is_Active'. Automatic update failed: " . $ex->getMessage());
                }
            }
            sendResponse(false, 'Database error during registration: ' . $msg);
        }
        break;

    case 'addperson':
        $naw = trim($_POST['naw'] ?? '');
        $name_en = trim($_POST['name_en'] ?? '');
        $logo = trim($_POST['logo'] ?? '');
        $mobil = trim($_POST['mobil'] ?? '');
        $country = trim($_POST['country'] ?? 'Iraq');
        $password = $_POST['password'] ?? '';
        $address = trim($_POST['address'] ?? '');
        $email = trim($_POST['email'] ?? '');
        $notes = trim($_POST['notes'] ?? '');
        $p_code_input = trim($_POST['p_code'] ?? '');
        $is_active = intval($_POST['is_active'] ?? 1);

        if (empty($naw) || empty($name_en) || empty($logo) || empty($mobil)) {
            sendResponse(false, 'Kurdish Name, English Name, Logo, and Mobile are required.');
        }

        try {
            // Check logo uniqueness
            $stmt = $pdo->prepare("SELECT 1 FROM persson_tb WHERE Logo = ? LIMIT 1");
            $stmt->execute([$logo]);
            if ($stmt->fetch()) sendResponse(false, 'Logo/ID already exists.');

            // Check mobile uniqueness
            $mobil = ltrim($mobil, '0');
            $stmt = $pdo->prepare("SELECT 1 FROM persson_tb WHERE Mobil = ? LIMIT 1");
            $stmt->execute([$mobil]);
            if ($stmt->fetch()) sendResponse(false, 'Mobile number already registered.');

            $pdo->beginTransaction();

            $plainPassword = !empty($password) ? $password : substr(preg_replace('/[^0-9]/', '', $mobil), -6);
            $hashedPassword = password_hash($plainPassword, PASSWORD_DEFAULT);

            $sql = "INSERT INTO persson_tb (Naw, Name_en, Logo, Mobil, Country, Password, plain_password, Address, Email, Notes, Is_Active, Created_At) 
                    VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, NOW())";
            
            $stmt = $pdo->prepare($sql);
            $stmt->execute([
                $naw, $name_en, $logo, $mobil, $country,
                $hashedPassword, $plainPassword, $address, $email, $notes, $is_active
            ]);
            
            $lastId = $pdo->lastInsertId();
            $perssonCode = 'LS-' . $lastId;
            $p_code = !empty($p_code_input) ? $p_code_input : $perssonCode;

            $updateStmt = $pdo->prepare("UPDATE persson_tb SET persson_code = ?, p_code = ? WHERE id = ?");
            $updateStmt->execute([$perssonCode, $p_code, $lastId]);

            $pdo->commit();
            sendResponse(true, 'Person added successfully', ['id' => $lastId, 'persson_code' => $perssonCode]);

        } catch (PDOException $e) {
            if ($pdo->inTransaction()) $pdo->rollBack();
            sendResponse(false, 'Database error: ' . $e->getMessage());
        }
        break;

    case 'getusershipments':
        $userId = intval($_REQUEST['user_id'] ?? 0);
        if (!$userId) {
            sendResponse(false, 'User ID is required.');
        }

        try {
            // Fetch latest 100 shipments for staff with ALL required fields
            $sql = "SELECT s.Shipment_ID, s.Tracking_Number, s.Shipment_Date, s.Total_Boxes, 
                           s.Declared_Total_Weight_KG, s.Declared_Total_CBM, s.Additional_Notes,
                           m.Manifest_Number,
                           st.Status_Name_en, st.Status_Code,
                           ow.Warehouse_Name as Origin_Warehouse,
                           shy.ShippingType_Name_en as Shipping_Type_Name,
                           ct.Commodity_Name_en as Commodity_Type_Name,
                           s.Shipment_Mode, s.Updated_At, s.Created_At,
                           p.Name_en as Customer_Name, p.Logo as Customer_Logo,
                           c.Carrier_Name as International_Carrier
                    FROM shipments_tb s
                    LEFT JOIN manifests_tb m ON s.Assigned_Manifest_ID = m.Manifest_ID
                    LEFT JOIN shipmentstatuses_tb st ON s.Current_Status_ID = st.Status_ID
                    LEFT JOIN warehouses_tb ow ON s.Origin_Warehouse_ID = ow.Warehouse_ID
                    LEFT JOIN shippingtypes_tb shy ON s.Shipping_Type_ID = shy.ShippingType_ID
                    LEFT JOIN commoditytypes_tb ct ON s.Default_Commodity_Type_ID = ct.CommodityType_ID
                    LEFT JOIN persson_tb p ON s.Customer_Persson_ID = p.id
                    LEFT JOIN carriers_tb c ON s.International_Carrier_ID = c.Carrier_ID
                    WHERE s.Deleted_At IS NULL
                    ORDER BY s.Updated_At DESC
                    LIMIT 100";
            
            $stmt = $pdo->query($sql);
            $shipments = $stmt->fetchAll(PDO::FETCH_ASSOC);

            sendResponse(true, 'User shipments retrieved', ['shipments' => $shipments]);

        } catch (PDOException $e) {
            sendResponse(false, 'Database error: ' . $e->getMessage());
        }
        break;

    case 'gethomedata':
        try {
            // Fetch Company Info
            $stmt = $pdo->query("SELECT * FROM company_info_tb LIMIT 1");
            $companyInfo = $stmt->fetch(PDO::FETCH_ASSOC);

            // Fetch Promotional Slides - Using the correct table and column names
            $stmt = $pdo->query("SELECT * FROM promotional_slides WHERE is_active = 1 ORDER BY display_order ASC");
            $slides = $stmt->fetchAll(PDO::FETCH_ASSOC);

            sendResponse(true, 'Home data retrieved', [
                'company_info' => $companyInfo,
                'slides' => $slides
            ]);
        } catch (PDOException $e) {
            sendResponse(false, 'Database error: ' . $e->getMessage());
        }
        break;

    case 'getslides':
        try {
            $stmt = $pdo->query("SELECT * FROM promotional_slides ORDER BY display_order ASC");
            $slides = $stmt->fetchAll(PDO::FETCH_ASSOC);
            sendResponse(true, 'Slides retrieved', ['slides' => $slides]);
        } catch (PDOException $e) {
            sendResponse(false, 'Database error: ' . $e->getMessage());
        }
        break;

    case 'addslide':
        $title = $_POST['title'] ?? '';
        $subtitle = $_POST['subtitle'] ?? '';
        $link_url = $_POST['link_url'] ?? '';
        $display_order = intval($_POST['display_order'] ?? 0);
        $is_active = intval($_POST['is_active'] ?? 1);
        $imageUrl = '';

        if (empty($title)) sendResponse(false, 'Title is required');

        if (isset($_FILES['image']) && $_FILES['image']['error'] === UPLOAD_ERR_OK) {
            // Try different possible paths for admin_panel/uploads/
            $possibleDirs = [
                __DIR__ . '/../admin_panel/uploads/slides/',
                __DIR__ . '/../../admin_panel/uploads/slides/',
                $_SERVER['DOCUMENT_ROOT'] . '/demo/admin_panel/uploads/slides/',
                $_SERVER['DOCUMENT_ROOT'] . '/admin_panel/uploads/slides/'
            ];

            $uploadDir = '';
            foreach ($possibleDirs as $dir) {
                $parent = dirname($dir);
                if (is_dir($parent) && is_writable($parent)) {
                    $uploadDir = $dir;
                    break;
                }
            }
            
            // Fallback to first one if none writable/found
            if (empty($uploadDir)) $uploadDir = $possibleDirs[0];

            if (!is_dir($uploadDir)) {
                @mkdir($uploadDir, 0755, true);
            }
            
            if (is_dir($uploadDir)) {
                $ext = pathinfo($_FILES['image']['name'], PATHINFO_EXTENSION);
                $fileName = uniqid() . '.' . $ext;
                if (move_uploaded_file($_FILES['image']['tmp_name'], $uploadDir . $fileName)) {
                    $imageUrl = 'admin_panel/uploads/slides/' . $fileName;
                } else {
                    $error = error_get_last();
                    sendResponse(false, 'Failed to move uploaded file. Check folder permissions.', $error);
                }
            } else {
                sendResponse(false, 'Cannot create or find upload directory: ' . $uploadDir);
            }
        }

        try {
            $stmt = $pdo->prepare("INSERT INTO promotional_slides (title, subtitle, image_url, link_url, display_order, is_active) VALUES (?, ?, ?, ?, ?, ?)");
            $stmt->execute([$title, $subtitle, $imageUrl, $link_url, $display_order, $is_active]);
            sendResponse(true, 'Slide added successfully');
        } catch (PDOException $e) {
            sendResponse(false, 'Database error: ' . $e->getMessage());
        }
        break;

    case 'updateslide':
        $id = intval($_POST['id'] ?? 0);
        if (!$id) sendResponse(false, 'ID is required');

        $title = $_POST['title'] ?? '';
        $subtitle = $_POST['subtitle'] ?? '';
        $link_url = $_POST['link_url'] ?? '';
        $display_order = intval($_POST['display_order'] ?? 0);
        $is_active = intval($_POST['is_active'] ?? 1);

        try {
            // Get current image if not updating
            $stmt = $pdo->prepare("SELECT image_url FROM promotional_slides WHERE id = ?");
            $stmt->execute([$id]);
            $imageUrl = $stmt->fetchColumn();

            if (isset($_FILES['image']) && $_FILES['image']['error'] === UPLOAD_ERR_OK) {
                // Try different possible paths
                $possibleDirs = [
                    __DIR__ . '/../admin_panel/uploads/slides/',
                    __DIR__ . '/../../admin_panel/uploads/slides/',
                    $_SERVER['DOCUMENT_ROOT'] . '/demo/admin_panel/uploads/slides/',
                    $_SERVER['DOCUMENT_ROOT'] . '/admin_panel/uploads/slides/'
                ];

                $uploadDir = '';
                foreach ($possibleDirs as $dir) {
                    $parent = dirname($dir);
                    if (is_dir($parent)) {
                        $uploadDir = $dir;
                        break;
                    }
                }
                
                if (empty($uploadDir)) $uploadDir = $possibleDirs[0];

                if (!is_dir($uploadDir)) @mkdir($uploadDir, 0755, true);
                
                if (is_dir($uploadDir)) {
                    $ext = pathinfo($_FILES['image']['name'], PATHINFO_EXTENSION);
                    $fileName = uniqid() . '.' . $ext;
                    if (move_uploaded_file($_FILES['image']['tmp_name'], $uploadDir . $fileName)) {
                        $imageUrl = 'admin_panel/uploads/slides/' . $fileName;
                    }
                }
            }

            $stmt = $pdo->prepare("UPDATE promotional_slides SET title = ?, subtitle = ?, image_url = ?, link_url = ?, display_order = ?, is_active = ? WHERE id = ?");
            $stmt->execute([$title, $subtitle, $imageUrl, $link_url, $display_order, $is_active, $id]);
            sendResponse(true, 'Slide updated successfully');
        } catch (PDOException $e) {
            sendResponse(false, 'Database error: ' . $e->getMessage());
        }
        break;

    case 'deleteslide':
        $id = intval($_POST['id'] ?? 0);
        if (!$id) sendResponse(false, 'ID is required');
        try {
            $stmt = $pdo->prepare("DELETE FROM promotional_slides WHERE id = ?");
            $stmt->execute([$id]);
            sendResponse(true, 'Slide deleted successfully');
        } catch (PDOException $e) {
            sendResponse(false, 'Database error: ' . $e->getMessage());
        }
        break;

    case 'getshipmentdetails':
        $shipmentId = intval($_POST['shipment_id'] ?? $_GET['shipment_id'] ?? 0);
        if (!$shipmentId) {
            sendResponse(false, 'Valid Shipment ID is required.');
        }
        try {
            // Fetch basic shipment info with explicit aliases to match model
            $stmt = $pdo->prepare("SELECT s.*, 
                                s.Estimated_Delivery_Date as Estimated_Arrival_Date,
                                st.Status_Name_en, st.Status_Code, 
                                ow.Warehouse_Name as Origin_Warehouse,
                                dw.Warehouse_Name as Final_Destination_Warehouse,
                                shy.ShippingType_Name_en as Shipping_Type_Name,
                                m.Manifest_Number, m.Created_At as Manifest_Date,
                                ct.Commodity_Name_en as Commodity_Type_Name,
                                p.Logo as Customer_Logo, p.Name_en as Customer_Name_en, p.Naw as Customer_Name_ku,
                                c.Carrier_Name as International_Carrier_Name
                                FROM shipments_tb s
                                LEFT JOIN shipmentstatuses_tb st ON s.Current_Status_ID = st.Status_ID
                                LEFT JOIN warehouses_tb ow ON s.Origin_Warehouse_ID = ow.Warehouse_ID
                                LEFT JOIN warehouses_tb dw ON s.Final_Destination_Warehouse_ID = dw.Warehouse_ID
                                LEFT JOIN shippingtypes_tb shy ON s.Shipping_Type_ID = shy.ShippingType_ID
                                LEFT JOIN manifests_tb m ON s.Assigned_Manifest_ID = m.Manifest_ID
                                LEFT JOIN commoditytypes_tb ct ON s.Default_Commodity_Type_ID = ct.CommodityType_ID
                                LEFT JOIN persson_tb p ON s.Customer_Persson_ID = p.id
                                LEFT JOIN carriers_tb c ON s.International_Carrier_ID = c.Carrier_ID
                                WHERE s.Shipment_ID = ?");
            $stmt->execute([$shipmentId]);
            $shipment = $stmt->fetch(PDO::FETCH_ASSOC);

            if (!$shipment) {
                sendResponse(false, "Shipment with ID $shipmentId not found in database.");
            }

            // Fetch boxes - ensure table exists
            $boxes = [];
            try {
                $stmt = $pdo->prepare("SELECT * FROM shipment_boxes_tb WHERE Shipment_ID = ?");
                $stmt->execute([$shipmentId]);
                $boxes = $stmt->fetchAll(PDO::FETCH_ASSOC);
            } catch (Exception $e) { /* Table might not exist yet */ }

            // Fetch status history - ensure table exists
            $history = [];
            try {
                $stmt = $pdo->prepare("SELECT sh.*, st.Status_Name_en, st.Status_Code 
                                     FROM shipment_history_tb sh
                                     JOIN shipmentstatuses_tb st ON sh.Status_ID = st.Status_ID
                                     WHERE sh.Shipment_ID = ?
                                     ORDER BY sh.Created_At DESC");
                $stmt->execute([$shipmentId]);
                $history = $stmt->fetchAll(PDO::FETCH_ASSOC);
            } catch (Exception $e) { /* Table might not exist yet */ }

            sendResponse(true, 'Shipment details retrieved', [
                'shipment' => $shipment,
                'boxes' => $boxes,
                'history' => $history
            ]);
        } catch (PDOException $e) {
            sendResponse(false, 'Database error: ' . $e->getMessage());
        }
        break;

    case 'getshipments':
        $customerId = intval($_REQUEST['customer_id'] ?? 0);
        if (!$customerId) {
            sendResponse(false, 'Customer ID is required.');
        }

        try {
            // Fetch all shipments for this customer
            $sql = "SELECT s.Shipment_ID, s.Tracking_Number, s.Shipment_Date, s.Total_Boxes, 
                           s.Declared_Total_Weight_KG, s.Declared_Total_CBM,
                           m.Manifest_Number,
                           st.Status_Name_en, st.Status_Code,
                           ow.Warehouse_Name as Origin_Warehouse,
                           shy.ShippingType_Name_en as Shipping_Type_Name,
                           ct.Commodity_Name_en as Commodity_Type_Name,
                           s.Shipment_Mode, s.Updated_At, s.Created_At,
                           p.Name_en as Customer_Name, p.Logo as Customer_Logo
                    FROM shipments_tb s
                    LEFT JOIN manifests_tb m ON s.Assigned_Manifest_ID = m.Manifest_ID
                    LEFT JOIN shipmentstatuses_tb st ON s.Current_Status_ID = st.Status_ID
                    LEFT JOIN warehouses_tb ow ON s.Origin_Warehouse_ID = ow.Warehouse_ID
                    LEFT JOIN shippingtypes_tb shy ON s.Shipping_Type_ID = shy.ShippingType_ID
                    LEFT JOIN commoditytypes_tb ct ON s.Default_Commodity_Type_ID = ct.CommodityType_ID
                    LEFT JOIN persson_tb p ON s.Customer_Persson_ID = p.id
                    WHERE s.Customer_Persson_ID = ? AND s.Deleted_At IS NULL
                    ORDER BY s.Updated_At DESC";
            
            $stmt = $pdo->prepare($sql);
            $stmt->execute([$customerId]);
            $shipments = $stmt->fetchAll(PDO::FETCH_ASSOC);

            // Categorize shipments for the app tabs
            $categorized = [
                'new' => [],       // Registered, no manifest
                'dispatched' => [], // Has manifest, in transit
                'delivered' => []   // Arrived or delivered
            ];

            foreach ($shipments as $s) {
                // Tab 1: No Manifest
                if (empty($s['Manifest_Number'])) {
                    $categorized['new'][] = $s;
                    continue;
                }

                // Status-based categorization
                $code = strtoupper($s['Status_Code'] ?? '');
                
                if (in_array($code, ['DELIVERED', 'ARRIVED_DEST_WH', 'READY_FOR_PICKUP', 'OUT_FOR_DELIVERY'])) {
                    // Tab 3: Arrived/Delivered
                    $categorized['delivered'][] = $s;
                } else {
                    // Tab 2: Dispatched (has manifest and not delivered)
                    $categorized['dispatched'][] = $s;
                }
            }

            sendResponse(true, 'Shipments retrieved', $categorized);

        } catch (PDOException $e) {
            sendResponse(false, 'Database error: ' . $e->getMessage());
        }
        break;

    case 'getbranches':
        try {
            $stmt = $pdo->query("SELECT Warehouse_ID as id, Warehouse_Name as name, Warehouse_ID, Warehouse_Name FROM warehouses_tb ORDER BY Warehouse_Name ASC");
            $branches = $stmt->fetchAll(PDO::FETCH_ASSOC);
            sendResponse(true, 'Branches retrieved', ['warehouses' => $branches]);
        } catch (PDOException $e) {
            sendResponse(false, 'Database error: ' . $e->getMessage());
        }
        break;

    case 'getmanifeststatuses':
        try {
            $stmt = $pdo->query("SELECT Status_ID, Status_Name_en, Status_Code FROM manifeststatuses_tb ORDER BY Status_ID ASC");
            $statuses = $stmt->fetchAll(PDO::FETCH_ASSOC);
            sendResponse(true, 'Manifest statuses retrieved', ['statuses' => $statuses]);
        } catch (PDOException $e) {
            sendResponse(false, 'Database error: ' . $e->getMessage());
        }
        break;

    case 'getallstatuses':
        try {
            $stmt = $pdo->query("SELECT Status_ID as id, Status_Name_en as name_en, Status_Name_ku as name_ku, Status_Code as code, Status_ID, Status_Name_en FROM shipmentstatuses_tb ORDER BY Status_ID ASC");
            $statuses = $stmt->fetchAll(PDO::FETCH_ASSOC);
            sendResponse(true, 'Statuses retrieved', ['statuses' => $statuses]);
        } catch (PDOException $e) {
            sendResponse(false, 'Database error: ' . $e->getMessage());
        }
        break;

    case 'searchshipments':
        $term = trim($_REQUEST['term'] ?? '');
        if (empty($term)) sendResponse(false, 'Search term is required');
        
        $cleanTerm = preg_replace('/[^a-zA-Z0-9]/', '', $term);
        
        try {
            $sql = "SELECT s.Shipment_ID, s.Tracking_Number, s.Shipment_Date, s.Total_Boxes, 
                           s.Declared_Total_Weight_KG, s.Declared_Total_CBM, s.Additional_Notes,
                           st.Status_Name_en, st.Status_Code,
                           ow.Warehouse_Name as Origin_Warehouse,
                           dw.Warehouse_Name as Final_Destination_Warehouse,
                           shy.ShippingType_Name_en as Shipping_Type_Name,
                           ct.Commodity_Name_en as Commodity_Type_Name,
                           c.Carrier_Name as International_Carrier_Name, s.Updated_At, s.Created_At,
                           p.Name_en as Customer_Name, p.Logo as Customer_Logo
                    FROM shipments_tb s
                    LEFT JOIN shipmentstatuses_tb st ON s.Current_Status_ID = st.Status_ID
                    LEFT JOIN warehouses_tb ow ON s.Origin_Warehouse_ID = ow.Warehouse_ID
                    LEFT JOIN warehouses_tb dw ON s.Final_Destination_Warehouse_ID = dw.Warehouse_ID
                    LEFT JOIN shippingtypes_tb shy ON s.Shipping_Type_ID = shy.ShippingType_ID
                    LEFT JOIN commoditytypes_tb ct ON s.Default_Commodity_Type_ID = ct.CommodityType_ID
                    LEFT JOIN carriers_tb c ON s.International_Carrier_ID = c.Carrier_ID
                    LEFT JOIN persson_tb p ON s.Customer_Persson_ID = p.id
                    WHERE s.Deleted_At IS NULL AND (
                        TRIM(s.Tracking_Number) LIKE ? 
                        OR REPLACE(REPLACE(TRIM(s.Tracking_Number), '-', ''), ' ', '') LIKE ?
                        OR ? LIKE CONCAT('%', TRIM(s.Tracking_Number), '%')
                        OR ? LIKE CONCAT('%', REPLACE(TRIM(s.Tracking_Number), '-', ''), '%')
                    )
                    LIMIT 10";
            
            $stmt = $pdo->prepare($sql);
            $stmt->execute(["%$term%", "%$cleanTerm%", $term, $cleanTerm]);
            $results = $stmt->fetchAll(PDO::FETCH_ASSOC);
            
            sendResponse(true, 'Search results', $results);
        } catch (PDOException $e) {
            sendResponse(false, 'Database error: ' . $e->getMessage());
        }
        break;

    case 'updatemanifeststatusbulk':
        $manifestId = intval($_POST['manifest_id'] ?? 0);
        $manifestStatusId = intval($_POST['manifest_status_id'] ?? 0);
        $shipmentStatusId = intval($_POST['shipment_status_id'] ?? 0);
        $updateDate = $_POST['update_date'] ?? date('Y-m-d H:i:s');
        $userId = intval($_POST['user_id'] ?? 0);
        $locationId = intval($_POST['location_id'] ?? 0);
        $notes = $_POST['notes'] ?? 'Bulk update from manifest status update';

        if (!$manifestId) sendResponse(false, 'Manifest ID is required');

        try {
            $pdo->beginTransaction();

            // 1. Update Manifest Status if provided
            if ($manifestStatusId > 0) {
                $stmt = $pdo->prepare("UPDATE manifests_tb SET Status_ID = ?, Updated_At = NOW() WHERE Manifest_ID = ?");
                $stmt->execute([$manifestStatusId, $manifestId]);
            }

            // 2. Update all shipments if shipmentStatusId provided
            if ($shipmentStatusId > 0) {
                // Get status details for logging
                $stmt = $pdo->prepare("SELECT Status_Name_en, Status_Code FROM shipmentstatuses_tb WHERE Status_ID = ?");
                $stmt->execute([$shipmentStatusId]);
                $statusInfo = $stmt->fetch(PDO::FETCH_ASSOC);
                
                if ($statusInfo) {
                    $statusName = $statusInfo['Status_Name_en'];
                    
                    // Find all shipments in this manifest
                    // We need to check both direct Assigned_Manifest_ID AND shipment_manifest_items_tb
                    $sql = "SELECT Shipment_ID FROM shipments_tb WHERE Assigned_Manifest_ID = ? AND Deleted_At IS NULL
                            UNION
                            SELECT Shipment_ID FROM shipment_manifest_items_tb WHERE Manifest_ID = ? AND COALESCE(Is_Active, 1) = 1";
                    $stmt = $pdo->prepare($sql);
                    $stmt->execute([$manifestId, $manifestId]);
                    $shipments = $stmt->fetchAll(PDO::FETCH_ASSOC);

                    // If locationId not provided, try to get from manifest
                    if (!$locationId) {
                        $stmt = $pdo->prepare("SELECT Arrival_Warehouse_ID, Departure_Warehouse_ID FROM manifests_tb WHERE Manifest_ID = ?");
                        $stmt->execute([$manifestId]);
                        $m = $stmt->fetch(PDO::FETCH_ASSOC);
                        if ($m) {
                            $locationId = $m['Arrival_Warehouse_ID'] ?: $m['Departure_Warehouse_ID'] ?: 0;
                        }
                    }

                    foreach ($shipments as $s) {
                        $sid = $s['Shipment_ID'];
                        
                        // Update shipment
                        $stmt = $pdo->prepare("UPDATE shipments_tb SET Current_Status_ID = ?, Cached_Status_Name = ?, Updated_At = NOW() WHERE Shipment_ID = ?");
                        $stmt->execute([$shipmentStatusId, $statusName, $sid]);

                        // Add to history
                        $stmt = $pdo->prepare("INSERT INTO shipment_history_tb (Shipment_ID, Status_ID, Location_Warehouse_ID, Notes, Created_By_User_ID, Created_At) VALUES (?, ?, ?, ?, ?, ?)");
                        $stmt->execute([$sid, $shipmentStatusId, $locationId, $notes, $userId, $updateDate]);
                    }
                }
            }

            $pdo->commit();
            sendResponse(true, 'Manifest status updated successfully');

        } catch (PDOException $e) {
            if ($pdo->inTransaction()) $pdo->rollBack();
            sendResponse(false, 'Database error: ' . $e->getMessage());
        }
        break;

    case 'updateshipmentstatus':
        $shipmentId = intval($_POST['shipment_id'] ?? 0);
        $statusId = intval($_POST['status_id'] ?? 0);
        $statusCode = $_POST['status_code'] ?? '';
        $locationId = intval($_POST['location_id'] ?? 0);
        $notes = $_POST['notes'] ?? '';
        $userId = intval($_POST['user_id'] ?? 0);

        if (!$shipmentId) sendResponse(false, 'Shipment ID is required');

        try {
            // Find status ID if code is provided
            if (!$statusId && !empty($statusCode)) {
                $stmt = $pdo->prepare("SELECT Status_ID FROM shipmentstatuses_tb WHERE Status_Code = ? LIMIT 1");
                $stmt->execute([$statusCode]);
                $statusId = $stmt->fetchColumn();
            }

            if (!$statusId) sendResponse(false, 'Valid status ID or code is required');

            $pdo->beginTransaction();

            // Update shipment - including cache columns
            $stmt = $pdo->prepare("SELECT Status_Name_en FROM shipmentstatuses_tb WHERE Status_ID = ?");
            $stmt->execute([$statusId]);
            $statusName = $stmt->fetchColumn();

            $stmt = $pdo->prepare("UPDATE shipments_tb SET Current_Status_ID = ?, Cached_Status_Name = ?, Updated_At = NOW() WHERE Shipment_ID = ?");
            $stmt->execute([$statusId, $statusName, $shipmentId]);

            // Add history
            $stmt = $pdo->prepare("INSERT INTO shipment_history_tb (Shipment_ID, Status_ID, Location_Warehouse_ID, Notes, Created_By_User_ID, Created_At) VALUES (?, ?, ?, ?, ?, NOW())");
            $stmt->execute([$shipmentId, $statusId, $locationId, $notes, $userId]);

            $pdo->commit();
            sendResponse(true, 'Status updated successfully');

        } catch (PDOException $e) {
            if ($pdo->inTransaction()) $pdo->rollBack();
            sendResponse(false, 'Database error: ' . $e->getMessage());
        }
        break;

    case 'getpersons':
        try {
            $stmt = $pdo->query("SELECT id, Naw, Name_en, Logo, Mobil, Address, Country, Email, Notes, p_code, Is_Active FROM persson_tb ORDER BY id DESC LIMIT 100");
            $persons = $stmt->fetchAll(PDO::FETCH_ASSOC);
            sendResponse(true, 'Persons retrieved', ['persons' => $persons]);
        } catch (PDOException $e) {
            sendResponse(false, 'Database error: ' . $e->getMessage());
        }
        break;
    case 'searchpersons':
        $term = trim($_REQUEST['term'] ?? '');
        if (empty($term)) sendResponse(false, 'Search term is required');
        try {
            $stmt = $pdo->prepare("SELECT id, Naw, Name_en, Logo, Mobil, Address, Country, Email, Notes, p_code, Is_Active FROM persson_tb 
                                 WHERE Name_en LIKE ? OR Naw LIKE ? OR Mobil LIKE ? OR Logo LIKE ? 
                                 ORDER BY id DESC LIMIT 20");
            $stmt->execute(["%$term%", "%$term%", "%$term%", "%$term%"]);
            $results = $stmt->fetchAll(PDO::FETCH_ASSOC);
            sendResponse(true, 'Search results', ['persons' => $results]);
        } catch (PDOException $e) {
            sendResponse(false, 'Database error: ' . $e->getMessage());
        }
        break;

    case 'getpendingpersons':
        try {
            $stmt = $pdo->query("SELECT id, Naw, Name_en, Logo, Mobil, Address, Country, Email, Notes, p_code, Is_Active FROM persson_tb WHERE Is_Active = 0 ORDER BY id DESC");
            $persons = $stmt->fetchAll(PDO::FETCH_ASSOC);
            sendResponse(true, 'Pending persons retrieved', ['persons' => $persons]);
        } catch (PDOException $e) {
            sendResponse(false, 'Database error: ' . $e->getMessage());
        }
        break;

    case 'activateperson':
        $personId = intval($_POST['person_id'] ?? 0);
        if (!$personId) {
            sendResponse(false, 'Person ID is required.');
        }
        try {
            $stmt = $pdo->prepare("UPDATE persson_tb SET Is_Active = 1 WHERE id = ?");
            $stmt->execute([$personId]);
            sendResponse(true, 'Person activated successfully');
        } catch (PDOException $e) {
            sendResponse(false, 'Database error: ' . $e->getMessage());
        }
        break;

    case 'updateperson':
        $id = intval($_POST['id'] ?? 0);
        $naw = trim($_POST['naw'] ?? '');
        $name_en = trim($_POST['name_en'] ?? '');
        $logo = trim($_POST['logo'] ?? '');
        $mobil = trim($_POST['mobil'] ?? '');
        $country = trim($_POST['country'] ?? 'Iraq');
        $address = trim($_POST['address'] ?? '');
        $email = trim($_POST['email'] ?? '');
        $notes = trim($_POST['notes'] ?? '');
        $p_code = trim($_POST['p_code'] ?? '');
        $is_active = intval($_POST['is_active'] ?? 1);

        if (!$id || empty($naw) || empty($name_en) || empty($logo) || empty($mobil)) {
            sendResponse(false, 'ID, Kurdish Name, English Name, Logo, and Mobile are required.');
        }

        try {
            // Check logo uniqueness (excluding current ID)
            $stmt = $pdo->prepare("SELECT 1 FROM persson_tb WHERE Logo = ? AND id != ? LIMIT 1");
            $stmt->execute([$logo, $id]);
            if ($stmt->fetch()) sendResponse(false, 'Logo/ID already exists.');

            // Check mobile uniqueness (excluding current ID)
            $mobil = ltrim($mobil, '0');
            $stmt = $pdo->prepare("SELECT 1 FROM persson_tb WHERE Mobil = ? AND id != ? LIMIT 1");
            $stmt->execute([$mobil, $id]);
            if ($stmt->fetch()) sendResponse(false, 'Mobile number already registered.');

            $sql = "UPDATE persson_tb SET 
                    Naw = ?, Name_en = ?, Logo = ?, Mobil = ?, 
                    Country = ?, Address = ?, Email = ?, Notes = ?, 
                    p_code = ?, Is_Active = ?, Updated_At = NOW() 
                    WHERE id = ?";
            
            $stmt = $pdo->prepare($sql);
            $stmt->execute([
                $naw, $name_en, $logo, $mobil, 
                $country, $address, $email, $notes, 
                $p_code, $is_active, $id
            ]);
            
            sendResponse(true, 'Person updated successfully');
        } catch (PDOException $e) {
            sendResponse(false, 'Database error: ' . $e->getMessage());
        }
        break;

    case 'deleteperson':
        $id = intval($_POST['id'] ?? 0);
        if (!$id) sendResponse(false, 'Person ID is required.');
        try {
            // Check if user has associated shipments
            $stmt = $pdo->prepare("SELECT COUNT(*) FROM shipments_tb WHERE Customer_Persson_ID = ? AND Deleted_At IS NULL");
            $stmt->execute([$id]);
            if ($stmt->fetchColumn() > 0) {
                // If they have shipments, just deactivate them
                $pdo->prepare("UPDATE persson_tb SET Is_Active = 0 WHERE id = ?")->execute([$id]);
                sendResponse(true, 'Person has shipments, so they were deactivated instead of deleted.');
            } else {
                $stmt = $pdo->prepare("DELETE FROM persson_tb WHERE id = ?");
                $stmt->execute([$id]);
                sendResponse(true, 'Person deleted successfully');
            }
        } catch (PDOException $e) {
            sendResponse(false, 'Database error: ' . $e->getMessage());
        }
        break;

    case 'getpersondetails':
        $id = intval($_REQUEST['id'] ?? 0);
        if (!$id) sendResponse(false, 'Person ID is required.');
        try {
            $stmt = $pdo->prepare("SELECT * FROM persson_tb WHERE id = ?");
            $stmt->execute([$id]);
            $person = $stmt->fetch(PDO::FETCH_ASSOC);
            if (!$person) sendResponse(false, 'Person not found');
            sendResponse(true, 'Person details retrieved', ['person' => $person]);
        } catch (PDOException $e) {
            sendResponse(false, 'Database error: ' . $e->getMessage());
        }
        break;

    case 'getmanifests':
        try {
            $page = max(1, intval($_REQUEST['page'] ?? 1));
            $limit = min(100, max(10, intval($_REQUEST['limit'] ?? 20)));
            $offset = ($page - 1) * $limit;
            
            $search = $_REQUEST['search'] ?? '';
            $status = $_REQUEST['status'] ?? '';
            $manifestType = $_REQUEST['manifest_type'] ?? '';
            $departureWarehouseId = intval($_REQUEST['departure_warehouse_id'] ?? 0);

            $conditions = ["m.Is_Deleted = 0"];
            $params = [];

            if (!empty($search)) {
                $conditions[] = "(m.Manifest_Number LIKE ? OR m.Container_Number LIKE ? OR m.Truck_Number LIKE ?)";
                $params[] = "%$search%";
                $params[] = "%$search%";
                $params[] = "%$search%";
            }
            if (!empty($status)) {
                $conditions[] = "st.Status_Name_en = ?";
                $params[] = $status;
            }
            if (!empty($manifestType)) {
                $conditions[] = "m.Manifest_Type = ?";
                $params[] = $manifestType;
            }
            if ($departureWarehouseId) {
                $conditions[] = "m.Departure_Warehouse_ID = ?";
                $params[] = $departureWarehouseId;
            }

            $whereSql = implode(" AND ", $conditions);

            $sql = "SELECT m.*, 
                           st.Status_Name_en as Status,
                           c.Carrier_Name,
                           dw.Warehouse_Name as Departure_Warehouse,
                           aw.Warehouse_Name as Arrival_Warehouse,
                           (SELECT COUNT(*) FROM shipments_tb s WHERE s.Assigned_Manifest_ID = m.Manifest_ID AND s.Deleted_At IS NULL) as Total_Shipments
                    FROM manifests_tb m
                    LEFT JOIN manifeststatuses_tb st ON m.Status_ID = st.Status_ID
                    LEFT JOIN carriers_tb c ON m.Carrier_ID = c.Carrier_ID
                    LEFT JOIN warehouses_tb dw ON m.Departure_Warehouse_ID = dw.Warehouse_ID
                    LEFT JOIN warehouses_tb aw ON m.Arrival_Warehouse_ID = aw.Warehouse_ID
                    WHERE $whereSql
                    ORDER BY m.Manifest_ID DESC
                    LIMIT $limit OFFSET $offset";
            
            $stmt = $pdo->prepare($sql);
            $stmt->execute($params);
            $manifests = $stmt->fetchAll(PDO::FETCH_ASSOC);
            
            sendResponse(true, 'Manifests retrieved', ['manifests' => $manifests]);
        } catch (PDOException $e) {
            sendResponse(false, 'Database error: ' . $e->getMessage());
        }
        break;

    case 'searchmanifests':
        $term = trim($_REQUEST['term'] ?? '');
        if (empty($term)) sendResponse(false, 'Search term is required');
        try {
            $sql = "SELECT m.*, 
                           st.Status_Name_en as Status,
                           c.Carrier_Name,
                           dw.Warehouse_Name as Departure_Warehouse,
                           aw.Warehouse_Name as Arrival_Warehouse,
                           (SELECT COUNT(*) FROM shipments_tb s WHERE s.Assigned_Manifest_ID = m.Manifest_ID AND s.Deleted_At IS NULL) as Total_Shipments
                    FROM manifests_tb m
                    LEFT JOIN manifeststatuses_tb st ON m.Status_ID = st.Status_ID
                    LEFT JOIN carriers_tb c ON m.Carrier_ID = c.Carrier_ID
                    LEFT JOIN warehouses_tb dw ON m.Departure_Warehouse_ID = dw.Warehouse_ID
                    LEFT JOIN warehouses_tb aw ON m.Arrival_Warehouse_ID = aw.Warehouse_ID
                    WHERE m.Is_Deleted = 0 AND (m.Manifest_Number LIKE ? OR m.Container_Number LIKE ? OR m.Truck_Number LIKE ?)
                    ORDER BY m.Manifest_ID DESC
                    LIMIT 20";
            
            $stmt = $pdo->prepare($sql);
            $stmt->execute(["%$term%", "%$term%", "%$term%"]);
            $results = $stmt->fetchAll(PDO::FETCH_ASSOC);
            
            sendResponse(true, 'Search results', ['manifests' => $results]);
        } catch (PDOException $e) {
            sendResponse(false, 'Database error: ' . $e->getMessage());
        }
        break;

    case 'sendbroadcastnotification':
        $title = $_POST['title'] ?? '';
        $content = $_POST['content'] ?? '';
        $imageUrl = '';

        if (empty($title) || empty($content)) {
            sendResponse(false, 'Title and Content are required');
        }

        if (isset($_FILES['image']) && $_FILES['image']['error'] === UPLOAD_ERR_OK) {
            $possibleDirs = [
                __DIR__ . '/../admin_panel/uploads/notifications/',
                __DIR__ . '/../../admin_panel/uploads/notifications/',
                $_SERVER['DOCUMENT_ROOT'] . '/demo/admin_panel/uploads/notifications/',
                $_SERVER['DOCUMENT_ROOT'] . '/admin_panel/uploads/notifications/'
            ];

            $uploadDir = '';
            foreach ($possibleDirs as $dir) {
                $parent = dirname($dir);
                if (is_dir($parent)) {
                    $uploadDir = $dir;
                    break;
                }
            }
            
            if (empty($uploadDir)) $uploadDir = $possibleDirs[0];
            if (!is_dir($uploadDir)) @mkdir($uploadDir, 0755, true);
            
            if (is_dir($uploadDir)) {
                $ext = pathinfo($_FILES['image']['name'], PATHINFO_EXTENSION);
                $fileName = uniqid() . '.' . $ext;
                if (move_uploaded_file($_FILES['image']['tmp_name'], $uploadDir . $fileName)) {
                    $imageUrl = 'admin_panel/uploads/notifications/' . $fileName;
                }
            }
        }

        try {
            // Create table if not exists
            $pdo->exec("CREATE TABLE IF NOT EXISTS broadcast_notifications (
                id INT AUTO_INCREMENT PRIMARY KEY,
                title VARCHAR(255) NOT NULL,
                content TEXT NOT NULL,
                image_url VARCHAR(255),
                created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
            )");

            $stmt = $pdo->prepare("INSERT INTO broadcast_notifications (title, content, image_url) VALUES (?, ?, ?)");
            $stmt->execute([$title, $content, $imageUrl]);
            sendResponse(true, 'Notification broadcasted successfully');
        } catch (PDOException $e) {
            sendResponse(false, 'Database error: ' . $e->getMessage());
        }
        break;

    case 'getbroadcastnotifications':
        try {
            $stmt = $pdo->query("SELECT * FROM broadcast_notifications ORDER BY created_at DESC LIMIT 20");
            $notifications = $stmt->fetchAll(PDO::FETCH_ASSOC);
            sendResponse(true, 'Broadcast notifications retrieved', ['notifications' => $notifications]);
        } catch (PDOException $e) {
            sendResponse(true, 'No broadcast notifications found', ['notifications' => []]);
        }
        break;

    case 'getnotifications':
        $userId = intval($_REQUEST['user_id'] ?? 0);
        $userType = $_REQUEST['user_type'] ?? 'customer'; 
        
        try {
            $notifications = [];
            $counts = [
                'new_customers' => 0,
                'new_shipments' => 0,
                'status_changes' => 0,
                'manifest_updates' => 0,
                'total' => 0
            ];

            // 1. Always include Broadcasts for everyone
            $stmt = $pdo->query("SELECT id, title, content as subtitle, image_url, created_at as timestamp FROM broadcast_notifications ORDER BY created_at DESC LIMIT 10");
            $broadcasts = $stmt->fetchAll(PDO::FETCH_ASSOC);
            foreach ($broadcasts as $b) {
                $notifications[] = [
                    'id' => 'bc_' . $b['id'],
                    'type' => 'broadcast',
                    'title' => $b['title'],
                    'subtitle' => $b['subtitle'],
                    'icon' => 'notifications',
                    'color' => '#455A64',
                    'timestamp' => $b['timestamp'],
                    'is_read' => 0,
                    'data' => $b
                ];
            }

            if ($userType === 'user' || $userType === 'admin') {
                // STAFF NOTIFICATIONS
                
                // New Pending Customers
                $stmt = $pdo->query("SELECT id, Naw, Name_en, Logo, Created_At FROM persson_tb WHERE Is_Active = 0 ORDER BY Created_At DESC");
                $pending = $stmt->fetchAll(PDO::FETCH_ASSOC);
                $counts['new_customers'] = count($pending);
                foreach ($pending as $p) {
                    $notifications[] = [
                        'id' => 'cust_' . $p['id'],
                        'type' => 'new_customer',
                        'title' => 'New Customer Request',
                        'subtitle' => ($p['Name_en'] ?: $p['Naw']) . " (" . $p['Logo'] . ")",
                        'icon' => 'person_add',
                        'color' => '#4CAF50',
                        'timestamp' => $p['Created_At'],
                        'is_pending' => true,
                        'data' => $p
                    ];
                }

                // New Shipments (Not assigned to manifest)
                $stmt = $pdo->query("SELECT Shipment_ID, Tracking_Number, Created_At FROM shipments_tb WHERE Assigned_Manifest_ID IS NULL AND Deleted_At IS NULL ORDER BY Created_At DESC LIMIT 20");
                $newShips = $stmt->fetchAll(PDO::FETCH_ASSOC);
                $counts['new_shipments'] = count($newShips);
                foreach ($newShips as $s) {
                    $notifications[] = [
                        'id' => 'ship_' . $s['Shipment_ID'],
                        'type' => 'new_shipment',
                        'title' => 'New Shipment Registered',
                        'subtitle' => 'Tracking: ' . $s['Tracking_Number'],
                        'icon' => 'local_shipping',
                        'color' => '#2196F3',
                        'timestamp' => $s['Created_At'],
                        'data' => $s
                    ];
                }
            } else {
                // CUSTOMER NOTIFICATIONS
                if ($userId > 0) {
                    // Shipment Status updates for THIS customer
                    $sql = "SELECT h.History_ID, h.Shipment_ID, h.Notes, h.Created_At, 
                                   s.Tracking_Number, st.Status_Name_en as Status,
                                   w.Warehouse_Name as Location
                            FROM shipment_history_tb h
                            JOIN shipments_tb s ON h.Shipment_ID = s.Shipment_ID
                            JOIN shipmentstatuses_tb st ON h.Status_ID = st.Status_ID
                            LEFT JOIN warehouses_tb w ON h.Location_Warehouse_ID = w.Warehouse_ID
                            WHERE s.Customer_Persson_ID = ? AND s.Deleted_At IS NULL
                            ORDER BY h.Created_At DESC LIMIT 20";
                    $stmt = $pdo->prepare($sql);
                    $stmt->execute([$userId]);
                    $updates = $stmt->fetchAll(PDO::FETCH_ASSOC);
                    
                    foreach ($updates as $u) {
                        $locationStr = $u['Location'] ? ' at ' . $u['Location'] : '';
                        $notifications[] = [
                            'id' => 'hist_' . $u['History_ID'],
                            'type' => 'shipment_status',
                            'title' => 'Shipment Update: ' . $u['Tracking_Number'],
                            'subtitle' => 'Status changed to ' . $u['Status'] . $locationStr,
                            'notes' => $u['Notes'],
                            'icon' => 'local_shipping',
                            'color' => '#2196F3',
                            'timestamp' => $u['Created_At'],
                            'data' => $u
                        ];
                    }
                }
            }

            // Sort all by timestamp descending
            usort($notifications, function($a, $b) {
                return strcmp($b['timestamp'], $a['timestamp']);
            });

            $counts['total'] = count($notifications);

            sendResponse(true, 'Notifications retrieved', [
                'notifications' => $notifications,
                'counts' => $counts
            ]);
        } catch (PDOException $e) {
            sendResponse(true, 'No notifications', ['notifications' => [], 'counts' => $counts]);
        }
        break;

    case 'marknotificationread':
        $notifId = $_POST['notification_id'] ?? '';
        sendResponse(true, 'Notification marked as read');
        break;

    case 'getmanifestdetails':
        $manifestId = intval($_REQUEST['manifest_id'] ?? 0);
        if (!$manifestId) sendResponse(false, 'Manifest ID is required');
        try {
            // 1. Get Manifest Info
            $stmt = $pdo->prepare("SELECT m.*, 
                                   st.Status_Name_en as Status,
                                   c.Carrier_Name,
                                   dw.Warehouse_Name as Departure_Warehouse,
                                   aw.Warehouse_Name as Arrival_Warehouse
                            FROM manifests_tb m
                            LEFT JOIN manifeststatuses_tb st ON m.Status_ID = st.Status_ID
                            LEFT JOIN carriers_tb c ON m.Carrier_ID = c.Carrier_ID
                            LEFT JOIN warehouses_tb dw ON m.Departure_Warehouse_ID = dw.Warehouse_ID
                            LEFT JOIN warehouses_tb aw ON m.Arrival_Warehouse_ID = aw.Warehouse_ID
                            WHERE m.Manifest_ID = ? AND m.Is_Deleted = 0");
            $stmt->execute([$manifestId]);
            $manifest = $stmt->fetch(PDO::FETCH_ASSOC);
            
            if (!$manifest) sendResponse(false, 'Manifest not found');

            // 2. Get Shipments in this Manifest
            $sql = "SELECT s.Shipment_ID, s.Tracking_Number, s.Shipment_Date, s.Total_Boxes, 
                           s.Declared_Total_Weight_KG, s.Declared_Total_CBM,
                           st.Status_Name_en as Status_Name, st.Status_Code,
                           p.Name_en as Customer_Name, p.Logo as Customer_Logo, p.Naw as Customer_Naw, 
                           p.Mobil as Customer_Mobil, p.Address as Customer_Address,
                           s.Additional_Notes as Additional_Notes,
                           s.Supplier_Company_Name as Sender_Name, 
                           c.Carrier_Name as International_Carrier,
                           dw.Warehouse_Name as Origin_Warehouse,
                           aw.Warehouse_Name as Destination_Warehouse,
                           shy.ShippingType_Name_en as Shipping_Type_Name,
                           ct.Commodity_Name_en as Commodity_Type_Name
                    FROM shipments_tb s
                    LEFT JOIN shipmentstatuses_tb st ON s.Current_Status_ID = st.Status_ID
                    LEFT JOIN persson_tb p ON s.Customer_Persson_ID = p.id
                    LEFT JOIN warehouses_tb dw ON s.Origin_Warehouse_ID = dw.Warehouse_ID
                    LEFT JOIN warehouses_tb aw ON s.Final_Destination_Warehouse_ID = aw.Warehouse_ID
                    LEFT JOIN carriers_tb c ON s.International_Carrier_ID = c.Carrier_ID
                    LEFT JOIN shippingtypes_tb shy ON s.Shipping_Type_ID = shy.ShippingType_ID
                    LEFT JOIN commoditytypes_tb ct ON s.Default_Commodity_Type_ID = ct.CommodityType_ID
                    WHERE (s.Assigned_Manifest_ID = ? OR s.Shipment_ID IN (SELECT Shipment_ID FROM shipment_manifest_items_tb WHERE Manifest_ID = ? AND COALESCE(Is_Active, 1) = 1))
                    AND s.Deleted_At IS NULL
                    ORDER BY s.Shipment_ID DESC";
            $stmt = $pdo->prepare($sql);
            $stmt->execute([$manifestId, $manifestId]);
            $shipments = $stmt->fetchAll(PDO::FETCH_ASSOC);

            sendResponse(true, 'Manifest details retrieved', [
                'manifest' => $manifest,
                'shipments' => $shipments
            ]);
        } catch (PDOException $e) {
            sendResponse(false, 'Database error: ' . $e->getMessage());
        }
        break;

    default:
        sendResponse(false, 'Invalid action: ' . ($action ?: 'EMPTY'));
        break;
}


<?php
header('Content-Type: application/json');
require_once '../../config/cors.php';
require_once '../../config/database.php';

try {
    // Use the unified Database connection from config/database.php
    if (!isset($pdo) || !($pdo instanceof PDO)) {
        $db = new Database();               // create Database helper
        $pdo = $db->getConnection();        // obtain shared PDO
    }

    // هێڵی کۆنی new PDO لابرا چونکە $host/$dbname... دیاری نەکراون
    // $pdo = new PDO("mysql:host=$host;dbname=$dbname;charset=utf8", $username, $password);

    $pdo->setAttribute(PDO::ATTR_ERRMODE, PDO::ERRMODE_EXCEPTION);

    // Pagination + Filters
    $page  = filter_var($_GET['page']  ?? 1, FILTER_VALIDATE_INT, ['options' => ['default' => 1,  'min_range' => 1]]);
    $limit = filter_var($_GET['limit'] ?? 10, FILTER_VALIDATE_INT, ['options' => ['default' => 10, 'min_range' => 1, 'max_range' => 100]]);
    $offset = ($page - 1) * $limit;

    $search   = trim($_GET['search'] ?? '');
    $location = trim($_GET['location'] ?? '');
    $active   = $_GET['active'] ?? '1'; // default only active

    $where = 'WHERE 1=1';
    $params = [];

    if ($active !== '' && ($active === '0' || $active === '1')) {
        $where .= ' AND is_active = :active';
        $params[':active'] = (int)$active;
    }

    if ($search !== '') {
        // Search across multiple columns
        $where .= ' AND (name LIKE :search OR location LIKE :search OR phone LIKE :search OR manager_name LIKE :search OR services LIKE :search)';
        $params[':search'] = '%' . $search . '%';
    }

    if ($location !== '') {
        $where .= ' AND location LIKE :location';
        $params[':location'] = '%' . $location . '%';
    }

    // Total
    $countSql = "SELECT COUNT(*) FROM warehouses_tb $where";
    $countStmt = $pdo->prepare($countSql);
    foreach ($params as $k => $v) $countStmt->bindValue($k, $v);
    $countStmt->execute();
    $total = (int)$countStmt->fetchColumn();

    // Page data
    $sql = "SELECT * FROM warehouses_tb $where ORDER BY display_order ASC LIMIT :limit OFFSET :offset";
    $stmt = $pdo->prepare($sql);
    foreach ($params as $k => $v) $stmt->bindValue($k, $v);
    $stmt->bindValue(':limit',  $limit, PDO::PARAM_INT);
    $stmt->bindValue(':offset', $offset, PDO::PARAM_INT);
    $stmt->execute();

    $warehouses = $stmt->fetchAll(PDO::FETCH_ASSOC);

    echo json_encode([
        'success' => true,
        'data' => $warehouses,
        'meta' => [
            'page' => $page,
            'limit' => $limit,
            'total' => $total,
            'total_pages' => (int)ceil($total / $limit)
        ]
    ]);
} catch(PDOException $e) {
    http_response_code(500);
    echo json_encode([
        'success' => false,
        'error' => 'Database error: ' . $e->getMessage()
    ]);
}
?>

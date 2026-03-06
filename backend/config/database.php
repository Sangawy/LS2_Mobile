<?php
// Unified database configuration and connection helper
// Policy: enforce lowercase table names across the codebase
if (!defined('LSX_TABLE_CASE_POLICY')) {
    define('LSX_TABLE_CASE_POLICY', 'lowercase_only');
}

// Helper to safely read JSON config files
function lsx_read_json_config($relativePath) {
	$fullPath = __DIR__ . DIRECTORY_SEPARATOR . $relativePath;
	if (!is_readable($fullPath)) {
		return null;
	}
	$raw = file_get_contents($fullPath);
	if ($raw === false) {
		return null;
	}
	$decoded = json_decode($raw, true);
	return is_array($decoded) ? $decoded : null;
}

// Helper functions that need to be defined before Database class
if (!function_exists('lsx_table_exists')) {
	function lsx_table_exists($pdo, $tableName) {
		try {
			// Primary check: SHOW TABLES LIKE (fast path; may be case-sensitive on Linux)
			$escapedTableName = $pdo->quote($tableName);
			$stmt = $pdo->query("SHOW TABLES LIKE {$escapedTableName}");
			if ($stmt && $stmt->rowCount() > 0) {
				return true;
			}
			// Fallback check: INFORMATION_SCHEMA with case-insensitive comparison
			$fallback = $pdo->prepare(
				"SELECT 1 FROM INFORMATION_SCHEMA.TABLES 
				 WHERE TABLE_SCHEMA = DATABASE() 
				   AND LOWER(TABLE_NAME) = LOWER(?) LIMIT 1"
			);
			$fallback->execute([$tableName]);
			return (bool)$fallback->fetchColumn();
		} catch (Exception $e) {
			return false;
		}
	}
}

if (!function_exists('lsx_resolve_table')) {
    /**
     * Resolve a table name across case/canonical variants in environments
     * where table names may be case-sensitive (Linux) vs insensitive (Windows).
     *
     * Usage: $Statuses = lsx_resolve_table($pdo, ['ShipmentStatuses_tb','shipmentstatuses_tb']);
     * Returns the first existing table. If none found, returns the first variant (optimistic).
     */
    function lsx_resolve_table($pdo, $variants) {
        static $cache = [];
        // Normalize input to array while preserving original for policy handling
        $orig = [];
        if (is_string($variants)) {
            if (strpos($variants, '|') !== false) {
                $orig = explode('|', $variants);
            } else {
                $orig = [$variants];
            }
        } else {
            $orig = (array)$variants;
        }

        // Enforce lowercase-only policy if enabled
        $use = (defined('LSX_TABLE_CASE_POLICY') && LSX_TABLE_CASE_POLICY === 'lowercase_only')
            ? array_values(array_unique(array_map('strtolower', $orig)))
            : $orig;

        $key = implode('|', $use);
        if (isset($cache[$key])) {
            return $cache[$key];
        }

        foreach ($use as $t) {
            if (lsx_table_exists($pdo, $t)) {
                return $cache[$key] = $t;
            }
        }
        // Nothing found – fall back to first lowercase variant to avoid injection risk
        return $cache[$key] = $use[0];
    }
}

// Provide a Database class for backward compatibility across the codebase
if (!class_exists('Database')) {
	class Database {
		private $host;
		private $port;
		private $dbname;
		private $username;
		private $password;
		private $charset = 'utf8mb4';
		private $options;
		private static $sharedPdo = null;

		public function __construct() {
			$this->options = [
				PDO::ATTR_ERRMODE => PDO::ERRMODE_EXCEPTION,
				PDO::ATTR_DEFAULT_FETCH_MODE => PDO::FETCH_ASSOC,
				PDO::ATTR_EMULATE_PREPARES => false,
				PDO::ATTR_TIMEOUT => 5, // 5 second timeout
			];

			// Decide environment
			$httpHost = isset($_SERVER['HTTP_HOST']) ? $_SERVER['HTTP_HOST'] : '';
			$isLocal = ($httpHost === 'localhost' || 
                        strpos($httpHost, '127.0.0.1') !== false || 
                        strpos($httpHost, '172.') === 0 || 
                        strpos($httpHost, '192.168.') === 0 || 
                        strpos($httpHost, '10.') === 0 || 
                        $httpHost === '');

			// Preferred config based on environment
			$cfgPrimary = $isLocal ? lsx_read_json_config('database_local.json') : lsx_read_json_config('database_production.json');
			// Prevent fallback to production config on local environment to avoid accidental connections
			$cfgSecondary = $isLocal ? null : lsx_read_json_config('database_local.json');

			// Defaults for the test environment (fallbacks if JSON not found)
			$defaultsLocal = [
				'host' => '3.78.47.142',
				'port' => '3306',
				'dbname' => 'lsshaho_testdb',
				'username' => 'lsshaho_testdb',
				'password' => 'Sabate  12@12',
				'charset' => 'utf8mb4',
			];

			// Merge config with sensible fallbacks
			$config = $cfgPrimary ?: ($cfgSecondary ?: $defaultsLocal);

			$this->host = isset($config['host']) ? $config['host'] : '3.78.47.142';
			$this->port = isset($config['port']) ? $config['port'] : '3306';
			$this->dbname = isset($config['dbname']) ? $config['dbname'] : 'lsshaho_testdb';
			$this->username = isset($config['username']) ? $config['username'] : 'lsshaho_testdb';
			$this->password = isset($config['password']) ? $config['password'] : 'Sabate  12@12';
			$this->charset = isset($config['charset']) ? $config['charset'] : 'utf8mb4';

			// --- DISABLED: Manual DB Overrides from App ---
			/**
			 * We are disabling these overrides to ensure the system strictly uses the 
			 * server-side test database configuration and cannot be forced back to production 
			 * by the mobile app's stored settings.
			 */
			/*
			if (isset($_SERVER['HTTP_X_DB_HOST']) && !empty($_SERVER['HTTP_X_DB_HOST'])) {
				$this->host = $_SERVER['HTTP_X_DB_HOST'];
			}
			if (isset($_SERVER['HTTP_X_DB_PORT']) && !empty($_SERVER['HTTP_X_DB_PORT'])) {
				$this->port = $_SERVER['HTTP_X_DB_PORT'];
			}
			if (isset($_SERVER['HTTP_X_DB_NAME']) && !empty($_SERVER['HTTP_X_DB_NAME'])) {
				$this->dbname = $_SERVER['HTTP_X_DB_NAME'];
			}
			if (isset($_SERVER['HTTP_X_DB_USER']) && !empty($_SERVER['HTTP_X_DB_USER'])) {
				$this->username = $_SERVER['HTTP_X_DB_USER'];
			}
			if (isset($_SERVER['HTTP_X_DB_PASS']) && !empty($_SERVER['HTTP_X_DB_PASS'])) {
				$this->password = $_SERVER['HTTP_X_DB_PASS'];
			}
			*/
		}

		public function getConnection() {
			if (self::$sharedPdo instanceof PDO) {
				return self::$sharedPdo;
			}

			try {
				$dsn = "mysql:host={$this->host};port={$this->port};dbname={$this->dbname};charset={$this->charset}";
				$pdo = new PDO($dsn, $this->username, $this->password, $this->options);

				/**
				 * DISABLED DYNAMIC OVERRIDE:
				 * We are disabling the database-level config override to ensure the system strictly 
				 * uses the test database credentials provided in the JSON/Defaults.
				 */
				/*
				// Determine environment locally
				$httpHost = isset($_SERVER['HTTP_HOST']) ? $_SERVER['HTTP_HOST'] : '';
				$isLocalEnv = ($httpHost === 'localhost' || 
                              strpos($httpHost, '127.0.0.1') !== false || 
                              strpos($httpHost, '172.') === 0 || 
                              strpos($httpHost, '192.168.') === 0 || 
                              strpos($httpHost, '10.') === 0 || 
                              $httpHost === '');

				// Try to override with active config stored in DB (if available) - ONLY if NOT local
				// We force local config on localhost to prevent accidental production connection
				if (!$isLocalEnv) {
					try {
						$configTable = lsx_resolve_table($pdo, ['databaseconfigs_tb']);
						$tableCheck = $pdo->query("SHOW TABLES LIKE '{$configTable}'");
						if ($tableCheck && $tableCheck->rowCount() > 0) {
							// Only start session if not already started and not in CLI mode
							if (session_status() === PHP_SESSION_NONE && php_sapi_name() !== 'cli') {
								session_start();
							}
							if (isset($_SESSION['active_config_id'])) {
								$stmtCfg = $pdo->prepare("SELECT * FROM {$configTable} WHERE Config_ID = ? LIMIT 1");
								$stmtCfg->execute([intval($_SESSION['active_config_id'])]);
							} else {
								$stmtCfg = $pdo->query("SELECT * FROM {$configTable} WHERE Is_Active = 1 LIMIT 1");
							}
							$activeCfg = $stmtCfg->fetch(PDO::FETCH_ASSOC);
							if ($activeCfg) {
								$activeHost = $activeCfg['Host'];
								$activePort = isset($activeCfg['Port']) && $activeCfg['Port'] ? $activeCfg['Port'] : '3306';
								$activeDb   = $activeCfg['DBName'];
								$activeUser = $activeCfg['Username'];
								$activePass = $activeCfg['Password'];

								// Reconnect if different
								if ($activeHost !== $this->host || $activeDb !== $this->dbname || $activeUser !== $this->username) {
									$dsnActive = "mysql:host={$activeHost};port={$activePort};dbname={$activeDb};charset={$this->charset}";
									$pdo = new PDO($dsnActive, $activeUser, $activePass, $this->options);
								}
							}
						}
					} catch (Exception $ignore) {
						// Keep the original connection if override fails
					}
				}
				*/

				self::$sharedPdo = $pdo;
				return self::$sharedPdo;
			} catch (PDOException $primaryEx) {
				// As a safety net, attempt the opposite JSON config once if first attempt failed
				$httpHost = isset($_SERVER['HTTP_HOST']) ? $_SERVER['HTTP_HOST'] : '';
				$isLocal = ($httpHost === 'localhost' || 
                           strpos($httpHost, '127.0.0.1') !== false || 
                           strpos($httpHost, '172.') === 0 || 
                           strpos($httpHost, '192.168.') === 0 || 
                           strpos($httpHost, '10.') === 0 || 
                           $httpHost === '');
				$alt = $isLocal ? lsx_read_json_config('database_production.json') : lsx_read_json_config('database_local.json');
				if (is_array($alt) && !$isLocal) {
					try {
						$dsn = "mysql:host={$alt['host']};port={$alt['port']};dbname={$alt['dbname']};charset=" . (isset($alt['charset']) ? $alt['charset'] : 'utf8mb4');
						$pdo = new PDO($dsn, $alt['username'], $alt['password'], $this->options);
						self::$sharedPdo = $pdo;
						return self::$sharedPdo;
					} catch (PDOException $secondaryEx) {
						error_log('Database connection failed (primary and fallback): ' . $primaryEx->getMessage() . ' | ' . $secondaryEx->getMessage());
						throw $secondaryEx; // Re-throw for outer handler below
					}
				}
				// No alternate config worked
				throw $primaryEx;
			}
		}
	}
}

// Provide a ready-to-use $pdo for files that include this script and expect it
try {
	if (!isset($pdo) || !($pdo instanceof PDO)) {
		$db = new Database();
		$pdo = $db->getConnection();
		
		// Clear any output buffer that might have been created
		if (ob_get_level()) {
			ob_clean();
		}
	}
} catch (Exception $e) {
	// Log and output a safe error if included by an API endpoint
	error_log('Database Connection Error: ' . $e->getMessage());
	$phpSelf = isset($_SERVER['PHP_SELF']) ? $_SERVER['PHP_SELF'] : '';
	if (basename($phpSelf) !== 'database.php') {
		// Clear any output buffer before sending error response
		while (ob_get_level()) {
			ob_end_clean();
		}
		if (!headers_sent()) {
			header('Content-Type: application/json');
		}
		echo json_encode([
			'success' => false,
			'message' => 'Database connection error. Please contact administrator.'
		]);
		exit;
	} else {
		die('Database connection failed. Please check configuration.');
	}
}

// $pdo is available and Database class exists for backwards compatibility
// ---- Cross-environment helpers (safe to include multiple times) ----

// Global helper function for backward compatibility
function getDatabaseConnection() {
    $database = new Database();
    return $database->getConnection();
}

?>

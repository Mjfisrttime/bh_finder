<!-- includes/admin_dashboard_view.php -->
<!-- ADMIN DASHBOARD - VIEW LAYER -->
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title><?php echo $page_title ?? 'Admin Dashboard'; ?></title>
    
    <!-- Bootstrap 5 CSS -->
    <link href="https://cdn.jsdelivr.net/npm/bootstrap@5.3.0/dist/css/bootstrap.min.css" rel="stylesheet">
    <link rel="stylesheet" href="https://cdn.jsdelivr.net/npm/bootstrap-icons@1.10.0/font/bootstrap-icons.css">
    
    <style>
        :root {
            --primary: #667eea;
            --secondary: #764ba2;
            --success: #28a745;
            --info: #17a2b8;
            --warning: #ffc107;
            --danger: #dc3545;
        }
        
        body {
            background-color: #f8f9fa;
            margin: 0;
            padding: 0;
        }
        
        .navbar {
            background: linear-gradient(135deg, var(--primary) 0%, var(--secondary) 100%);
            box-shadow: 0 2px 10px rgba(0,0,0,0.1);
        }
        
        .sidebar {
            background: white;
            min-height: 100vh;
            padding: 20px;
            box-shadow: 2px 0 5px rgba(0,0,0,0.1);
        }
        
        .nav-link {
            color: #333;
            margin-bottom: 10px;
            padding: 12px 15px;
            border-radius: 5px;
            transition: all 0.3s ease;
        }
        
        .nav-link:hover {
            background-color: #f0f0f0;
            color: var(--primary);
        }
        
        .nav-link.active {
            background: linear-gradient(135deg, var(--primary) 0%, var(--secondary) 100%);
            color: white;
        }
        
        .main-content {
            padding: 30px;
        }
        
        .stat-card {
            background: white;
            border-radius: 10px;
            padding: 20px;
            margin-bottom: 20px;
            box-shadow: 0 2px 10px rgba(0,0,0,0.1);
            border-left: 4px solid;
            transition: transform 0.3s ease;
        }
        
        .stat-card:hover {
            transform: translateY(-5px);
            box-shadow: 0 5px 15px rgba(0,0,0,0.15);
        }
        
        .stat-card.bh-card {
            border-left-color: var(--primary);
        }
        
        .stat-card.rooms-card {
            border-left-color: var(--info);
        }
        
        .stat-card.available-card {
            border-left-color: var(--success);
        }
        
        .stat-card.owners-card {
            border-left-color: var(--warning);
        }
        
        .stat-card.occupied-card {
            border-left-color: var(--danger);
        }
        
        .stat-number {
            font-size: 2.5rem;
            font-weight: bold;
            color: var(--primary);
            margin: 10px 0;
        }
        
        .bh-card .stat-number {
            color: var(--primary);
        }
        
        .rooms-card .stat-number {
            color: var(--info);
        }
        
        .available-card .stat-number {
            color: var(--success);
        }
        
        .owners-card .stat-number {
            color: var(--warning);
        }
        
        .occupied-card .stat-number {
            color: var(--danger);
        }
        
        .stat-label {
            font-size: 0.95rem;
            color: #666;
            font-weight: 500;
        }
        
        .stat-icon {
            font-size: 2rem;
            opacity: 0.3;
            float: right;
        }
        
        .welcome-section {
            background: linear-gradient(135deg, var(--primary) 0%, var(--secondary) 100%);
            color: white;
            padding: 30px;
            border-radius: 10px;
            margin-bottom: 30px;
            box-shadow: 0 5px 15px rgba(0,0,0,0.2);
        }
        
        .welcome-section h1 {
            margin: 0;
            font-size: 2rem;
            font-weight: bold;
        }
        
        .welcome-section p {
            margin: 5px 0 0 0;
            opacity: 0.9;
        }
        
        .action-buttons {
            margin-top: 30px;
            padding: 20px;
            background: white;
            border-radius: 10px;
            box-shadow: 0 2px 10px rgba(0,0,0,0.1);
        }
        
        .action-buttons h3 {
            color: #333;
            margin-bottom: 20px;
            font-weight: bold;
        }
        
        .action-btn {
            background: linear-gradient(135deg, var(--primary) 0%, var(--secondary) 100%);
            color: white;
            border: none;
            padding: 12px 30px;
            border-radius: 5px;
            margin-right: 10px;
            margin-bottom: 10px;
            font-weight: 600;
            cursor: pointer;
            transition: all 0.3s ease;
            text-decoration: none;
            display: inline-block;
        }
        
        .action-btn:hover {
            transform: translateY(-2px);
            box-shadow: 0 5px 15px rgba(102, 126, 234, 0.4);
            color: white;
            text-decoration: none;
        }
        
        .logout-btn {
            background: linear-gradient(135deg, var(--danger) 0%, #c82333 100%);
            margin-top: 10px;
        }
        
        .logout-btn:hover {
            box-shadow: 0 5px 15px rgba(220, 53, 69, 0.4);
        }
        
        .navbar-brand {
            font-weight: bold;
            font-size: 1.5rem;
        }
    </style>
</head>
<body>

<!-- NAVBAR -->
<nav class="navbar navbar-expand-lg navbar-dark">
    <div class="container-fluid">
        <span class="navbar-brand">
            <i class="bi bi-house-door-fill"></i> BH Finder
        </span>
        <div class="ms-auto">
            <span class="text-white me-3">
                <i class="bi bi-person-circle"></i> 
                <?php echo htmlspecialchars($admin_name ?? 'Admin'); ?>
            </span>
            <a href="../auth/logout.php" class="btn btn-light btn-sm">
                <i class="bi bi-box-arrow-right"></i> Logout
            </a>
        </div>
    </div>
</nav>

<div class="container-fluid">
    <div class="row">
        <!-- SIDEBAR -->
        <div class="col-md-3 col-lg-2 sidebar">
            <div class="mb-4">
                <h5 class="text-dark">
                    <i class="bi bi-speedometer2"></i> Menu
                </h5>
                <hr>
            </div>
            
            <nav class="nav flex-column">
                <a class="nav-link active" href="dashboard.php">
                    <i class="bi bi-speedometer2"></i> Dashboard
                </a>
                <a class="nav-link" href="boarding_houses.php">
                    <i class="bi bi-building"></i> Boarding Houses
                </a>
                <a class="nav-link" href="#">
                    <i class="bi bi-door-open"></i> Rooms
                </a>
                <a class="nav-link" href="#">
                    <i class="bi bi-people"></i> Users
                </a>
                <a class="nav-link" href="#">
                    <i class="bi bi-gear"></i> Settings
                </a>
                
                <!-- ✅ NEW: TEST SECTION -->
                <hr>
                <h6 style="padding: 10px 15px; color: #667eea; font-weight: 700;">
                    <i class="bi bi-flask"></i> Testing Tools
                </h6>
                
                <a class="nav-link" href="../test_analytics.php" target="_blank">
                    <i class="bi bi-graph-up"></i> Test Analytics
    </a>
                
                <!-- END TEST SECTION -->
                <hr>
                <a class="nav-link logout-btn" href="../auth/logout.php">
                    <i class="bi bi-box-arrow-right"></i> Logout
                </a>
            </nav>
        </div>
        
        <!-- MAIN CONTENT -->
        <div class="col-md-9 col-lg-10 main-content">
            
            <!-- WELCOME SECTION -->
            <div class="welcome-section">
                <h1><i class="bi bi-speedometer2"></i> Admin Dashboard</h1>
                <p>Welcome back, <?php echo htmlspecialchars($admin_name ?? 'Administrator'); ?>!</p>
                <small>Manage all boarding houses, rooms, and users from here.</small>
            </div>
            
            <!-- ERROR MESSAGE -->
            <?php if (isset($error)): ?>
                <div class="alert alert-danger alert-dismissible fade show" role="alert">
                    <i class="bi bi-exclamation-triangle"></i> <?php echo htmlspecialchars($error); ?>
                    <button type="button" class="btn-close" data-bs-dismiss="alert"></button>
                </div>
            <?php endif; ?>
            
            <!-- STATISTICS SECTION -->
            <h3 class="mb-3" style="color: #333; font-weight: bold;">
                <i class="bi bi-graph-up"></i> Platform Statistics
            </h3>
            
            <div class="row">
                <!-- Total Boarding Houses -->
                <div class="col-md-6 col-lg-4">
                    <div class="stat-card bh-card">
                        <i class="bi bi-building stat-icon"></i>
                        <div class="stat-label">Total Boarding Houses</div>
                        <div class="stat-number"><?php echo $total_bh ?? 0; ?></div>
                        <small class="text-muted">All properties in the system</small>
                    </div>
                </div>
                
                <!-- Total Rooms -->
                <div class="col-md-6 col-lg-4">
                    <div class="stat-card rooms-card">
                        <i class="bi bi-door-open stat-icon"></i>
                        <div class="stat-label">Total Rooms</div>
                        <div class="stat-number"><?php echo $total_rooms ?? 0; ?></div>
                        <small class="text-muted">All rooms across all properties</small>
                    </div>
                </div>
                
                <!-- Available Rooms -->
                <div class="col-md-6 col-lg-4">
                    <div class="stat-card available-card">
                        <i class="bi bi-check-circle stat-icon"></i>
                        <div class="stat-label">Available Rooms</div>
                        <div class="stat-number"><?php echo $available_rooms ?? 0; ?></div>
                        <small class="text-muted">Ready for booking</small>
                    </div>
                </div>
                
                <!-- Total Owners -->
                <div class="col-md-6 col-lg-4">
                    <div class="stat-card owners-card">
                        <i class="bi bi-people stat-icon"></i>
                        <div class="stat-label">Total Owners</div>
                        <div class="stat-number"><?php echo $total_owners ?? 0; ?></div>
                        <small class="text-muted">Registered boarding house owners</small>
                    </div>
                </div>
                
                <!-- Occupied Rooms -->
                <div class="col-md-6 col-lg-4">
                    <div class="stat-card occupied-card">
                        <i class="bi bi-x-circle stat-icon"></i>
                        <div class="stat-label">Occupied Rooms</div>
                        <div class="stat-number"><?php echo $occupied_rooms ?? 0; ?></div>
                        <small class="text-muted">Currently occupied</small>
                    </div>
                </div>
                
                <!-- Occupancy Rate -->
                <div class="col-md-6 col-lg-4">
                    <div class="stat-card" style="border-left-color: #6c757d;">
                        <i class="bi bi-percent stat-icon" style="color: #6c757d;"></i>
                        <div class="stat-label">Occupancy Rate</div>
                        <div class="stat-number" style="color: #6c757d;">
                            <?php 
                            if ($total_rooms > 0) {
                                echo round(($occupied_rooms / $total_rooms) * 100) . '%';
                            } else {
                                echo 'N/A';
                            }
                            ?>
                        </div>
                        <small class="text-muted">Overall occupancy percentage</small>
                    </div>
                </div>
            </div>
            
            <!-- ACTION BUTTONS SECTION -->
            <div class="action-buttons">
                <h3><i class="bi bi-lightning-fill"></i> Quick Actions</h3>
                
                <a href="boarding_houses.php" class="action-btn">
                    <i class="bi bi-building"></i> Manage Boarding Houses
                </a>
                
                <a href="boarding_houses.php" class="action-btn">
                    <i class="bi bi-plus-circle"></i> Add New Boarding House
                </a>
                
                <a href="#" class="action-btn">
                    <i class="bi bi-door-open"></i> Manage Rooms
                </a>
                
                <a href="#" class="action-btn">
                    <i class="bi bi-people"></i> Manage Users
                </a>
                
                <a href="../auth/logout.php" class="action-btn logout-btn">
                    <i class="bi bi-box-arrow-right"></i> Logout
                </a>
            </div>
            
        </div>
    </div>
</div>

<!-- Bootstrap JS Bundle -->
<script src="https://cdn.jsdelivr.net/npm/bootstrap@5.3.0/dist/js/bootstrap.bundle.min.js"></script>

</body>
</html>
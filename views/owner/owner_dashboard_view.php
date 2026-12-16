<?php
/**
 * ==========================================================
 * BH FINDER - Owner Dashboard View (Redesigned)
 * ==========================================================
 * Modern, responsive, clean design
 * MVC Pattern - View
 * ----------------------------------------------------------
 * File: includes/owner_dashboard_view.php
 * Version: 2.0 (Day 16 - Modern Responsive Design)
 */
?>

<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Owner Dashboard - BH FINDER</title>
    <link href="https://cdnjs.cloudflare.com/ajax/libs/bootstrap/5.3.3/css/bootstrap.min.css" rel="stylesheet">
    <link rel="stylesheet" href="https://cdnjs.cloudflare.com/ajax/libs/font-awesome/6.4.0/css/all.min.css">
    <style>
        :root {
            --primary: #667eea;
            --secondary: #764ba2;
            --success: #10b981;
            --success-light: #34d399;
            --warning: #f59e0b;
            --danger: #ef4444;
            --bg-light: #f5f7fa;
            --card-bg: rgba(255, 255, 255, 0.95);
        }

        * {
            margin: 0;
            padding: 0;
            box-sizing: border-box;
        }

        body {
            background: linear-gradient(135deg, var(--bg-light) 0%, #c3cfe2 100%);
            min-height: 100vh;
            font-family: 'Segoe UI', Tahoma, Geneva, Verdana, sans-serif;
        }

        /* ===== SIDEBAR ===== */
        .sidebar {
            background: linear-gradient(135deg, var(--primary) 0%, var(--secondary) 100%);
            color: white;
            min-height: 100vh;
            padding: clamp(1.5rem, 4vw, 2rem) 0;
            position: fixed;
            left: 0;
            top: 0;
            width: clamp(200px, 20vw, 250px);
            overflow-y: auto;
            box-shadow: 4px 0 20px rgba(102, 126, 234, 0.2);
            z-index: 1000;
        }

        .sidebar-brand {
            padding: 0 clamp(1rem, 3vw, 1.5rem);
            margin-bottom: clamp(2rem, 4vw, 2.5rem);
            font-weight: 700;
            font-size: clamp(1.1rem, 3vw, 1.4rem);
            display: flex;
            align-items: center;
            gap: clamp(0.5rem, 1vw, 0.75rem);
        }

        .sidebar-brand i {
            font-size: clamp(1.25rem, 3vw, 1.6rem);
        }

        .sidebar-nav {
            list-style: none;
            padding: 0 clamp(0.75rem, 2vw, 1rem);
            display: flex;
            flex-direction: column;
            gap: clamp(0.5rem, 1vw, 0.75rem);
        }

        .sidebar-nav a {
            display: flex;
            align-items: center;
            gap: clamp(0.75rem, 2vw, 1rem);
            padding: clamp(0.75rem, 2vw, 1rem) clamp(1rem, 2vw, 1.25rem);
            color: rgba(255, 255, 255, 0.85);
            text-decoration: none;
            border-radius: clamp(6px, 1vw, 8px);
            transition: all 0.3s ease;
            font-size: clamp(0.8rem, 2vw, 0.95rem);
            font-weight: 500;
        }

        .sidebar-nav a:hover,
        .sidebar-nav a.active {
            background: rgba(255, 255, 255, 0.2);
            color: white;
            transform: translateX(4px);
        }

        .sidebar-nav i {
            font-size: clamp(1rem, 2vw, 1.25rem);
            min-width: clamp(1rem, 2vw, 1.25rem);
        }

        /* ===== MAIN CONTENT ===== */
        .main-content {
            margin-left: clamp(200px, 20vw, 250px);
            padding: clamp(1.5rem, 4vw, 2rem);
            min-height: 100vh;
        }

        /* ===== TOP BAR ===== */
        .top-bar {
            background: var(--card-bg);
            backdrop-filter: blur(10px);
            padding: clamp(1.5rem, 3vw, 2rem);
            border-radius: clamp(10px, 2vw, 15px);
            margin-bottom: clamp(1.5rem, 3vw, 2rem);
            box-shadow: 0 4px 20px rgba(0, 0, 0, 0.08);
            border: 1px solid rgba(102, 126, 234, 0.1);
            display: flex;
            justify-content: space-between;
            align-items: center;
            flex-wrap: wrap;
            gap: clamp(1rem, 2vw, 1.5rem);
        }

        .top-bar h2 {
            margin: 0;
            background: linear-gradient(135deg, var(--primary) 0%, var(--secondary) 100%);
            -webkit-background-clip: text;
            -webkit-text-fill-color: transparent;
            background-clip: text;
            font-weight: 700;
            font-size: clamp(1.5rem, 5vw, 2rem);
        }

        .top-bar-actions {
            display: flex;
            gap: clamp(0.5rem, 1vw, 1rem);
            flex-wrap: wrap;
        }

        .btn-logout {
            background: var(--danger);
            color: white;
            border: none;
            padding: clamp(0.6rem, 1.5vw, 0.75rem) clamp(1rem, 2vw, 1.25rem);
            border-radius: clamp(6px, 1vw, 8px);
            font-weight: 600;
            font-size: clamp(0.8rem, 2vw, 0.9rem);
            transition: all 0.3s ease;
            cursor: pointer;
            display: flex;
            align-items: center;
            gap: 0.5rem;
        }

        .btn-logout:hover {
            transform: translateY(-2px);
            box-shadow: 0 4px 15px rgba(239, 68, 68, 0.3);
            color: white;
            text-decoration: none;
        }

        /* ===== ALERTS ===== */
        .alert {
            border-radius: clamp(10px, 2vw, 15px);
            border: 1px solid rgba(102, 126, 234, 0.15);
            padding: clamp(1rem, 2vw, 1.25rem);
            margin-bottom: clamp(1.5rem, 3vw, 2rem);
            font-size: clamp(0.85rem, 2vw, 0.95rem);
        }

        .alert-danger {
            background: rgba(239, 68, 68, 0.08);
            color: #991b1b;
        }

        /* ===== STAT CARDS ===== */
        .stat-card {
            background: var(--card-bg);
            border-radius: clamp(10px, 2vw, 15px);
            padding: clamp(1.25rem, 3vw, 1.75rem);
            box-shadow: 0 4px 15px rgba(0, 0, 0, 0.08);
            border: 1px solid rgba(102, 126, 234, 0.1);
            text-align: center;
            margin-bottom: clamp(1.25rem, 2vw, 1.75rem);
            transition: all 0.4s cubic-bezier(0.175, 0.885, 0.32, 1.275);
            backdrop-filter: blur(10px);
        }

        .stat-card:hover {
            transform: translateY(-8px);
            box-shadow: 0 15px 40px rgba(102, 126, 234, 0.15);
        }

        .stat-icon {
            font-size: clamp(2rem, 6vw, 2.8rem);
            margin-bottom: clamp(0.75rem, 2vw, 1rem);
            background: linear-gradient(135deg, var(--primary) 0%, var(--secondary) 100%);
            -webkit-background-clip: text;
            -webkit-text-fill-color: transparent;
            background-clip: text;
        }

        .stat-number {
            font-size: clamp(1.8rem, 5vw, 2.5rem);
            font-weight: 700;
            background: linear-gradient(135deg, var(--primary) 0%, var(--secondary) 100%);
            -webkit-background-clip: text;
            -webkit-text-fill-color: transparent;
            background-clip: text;
            margin: clamp(0.5rem, 1vw, 0.75rem) 0;
        }

        .stat-label {
            color: #666;
            font-weight: 600;
            font-size: clamp(0.8rem, 2vw, 0.9rem);
        }

        .stat-badge {
            display: inline-block;
            background: var(--success);
            color: white;
            padding: clamp(0.3rem, 0.75vw, 0.5rem) clamp(0.5rem, 1vw, 0.75rem);
            border-radius: 12px;
            font-size: clamp(0.65rem, 1.5vw, 0.75rem);
            font-weight: 600;
            margin-top: clamp(0.5rem, 1vw, 0.75rem);
        }

        /* ===== QUICK ACTIONS ===== */
        .quick-actions {
            background: var(--card-bg);
            backdrop-filter: blur(10px);
            padding: clamp(1.5rem, 3vw, 2rem);
            border-radius: clamp(10px, 2vw, 15px);
            box-shadow: 0 4px 20px rgba(0, 0, 0, 0.08);
            border: 1px solid rgba(102, 126, 234, 0.1);
            margin-bottom: clamp(1.5rem, 3vw, 2rem);
        }

        .quick-actions h4 {
            background: linear-gradient(135deg, var(--primary) 0%, var(--secondary) 100%);
            -webkit-background-clip: text;
            -webkit-text-fill-color: transparent;
            background-clip: text;
            font-weight: 700;
            margin-bottom: clamp(1rem, 2vw, 1.5rem);
            font-size: clamp(1rem, 3vw, 1.2rem);
            display: flex;
            align-items: center;
            gap: 0.5rem;
        }

        .action-buttons {
            display: grid;
            grid-template-columns: repeat(auto-fit, minmax(clamp(140px, 40vw, 200px), 1fr));
            gap: clamp(0.75rem, 2vw, 1.25rem);
        }

        .action-btn {
            display: flex;
            align-items: center;
            justify-content: center;
            gap: clamp(0.5rem, 1vw, 0.75rem);
            background: linear-gradient(135deg, var(--primary) 0%, var(--secondary) 100%);
            color: white;
            padding: clamp(0.85rem, 2vw, 1.1rem) clamp(1rem, 2vw, 1.5rem);
            border-radius: clamp(8px, 1.5vw, 12px);
            text-decoration: none;
            font-weight: 600;
            font-size: clamp(0.8rem, 2vw, 0.9rem);
            transition: all 0.3s ease;
            border: none;
            cursor: pointer;
            box-shadow: 0 4px 15px rgba(102, 126, 234, 0.2);
        }

        .action-btn:hover {
            transform: translateY(-4px);
            box-shadow: 0 8px 25px rgba(102, 126, 234, 0.3);
            color: white;
            text-decoration: none;
        }

        .action-btn.secondary {
            background: linear-gradient(135deg, var(--success) 0%, var(--success-light) 100%);
        }

        .action-btn.secondary:hover {
            box-shadow: 0 8px 25px rgba(16, 185, 129, 0.3);
        }

        .action-btn i {
            font-size: clamp(0.9rem, 2vw, 1.1rem);
        }

        /* ===== INFO SECTION ===== */
        .info-section {
            background: var(--card-bg);
            backdrop-filter: blur(10px);
            padding: clamp(1.5rem, 3vw, 2rem);
            border-radius: clamp(10px, 2vw, 15px);
            box-shadow: 0 4px 20px rgba(0, 0, 0, 0.08);
            border: 1px solid rgba(102, 126, 234, 0.1);
        }

        .info-section h4 {
            background: linear-gradient(135deg, var(--primary) 0%, var(--secondary) 100%);
            -webkit-background-clip: text;
            -webkit-text-fill-color: transparent;
            background-clip: text;
            font-weight: 700;
            margin-bottom: clamp(1rem, 2vw, 1.5rem);
            font-size: clamp(1rem, 3vw, 1.2rem);
            display: flex;
            align-items: center;
            gap: 0.5rem;
        }

        .info-item {
            display: flex;
            justify-content: space-between;
            padding: clamp(0.75rem, 2vw, 1rem) 0;
            border-bottom: 1px solid rgba(102, 126, 234, 0.1);
            font-size: clamp(0.85rem, 2vw, 0.95rem);
            flex-wrap: wrap;
            gap: 1rem;
        }

        .info-item:last-child {
            border-bottom: none;
        }

        .info-label {
            font-weight: 600;
            color: #333;
        }

        .info-value {
            color: var(--primary);
            font-weight: 700;
        }

        /* ===== RESPONSIVE ===== */
        @media (max-width: 1024px) {
            .sidebar {
                width: 180px;
            }

            .main-content {
                margin-left: 180px;
                padding: 1rem;
            }
        }

        @media (max-width: 768px) {
            .sidebar {
                position: fixed;
                left: 0;
                top: 0;
                width: 100%;
                height: auto;
                padding: 1rem 0;
                min-height: auto;
                z-index: 1050;
            }

            .sidebar-brand {
                padding: 0 1rem;
                margin-bottom: 1rem;
                font-size: 1.1rem;
            }

            .sidebar-nav {
                padding: 0 1rem;
                flex-direction: row;
                flex-wrap: wrap;
                gap: 0.5rem;
            }

            .sidebar-nav a {
                padding: 0.6rem 0.75rem;
                font-size: 0.75rem;
                gap: 0.35rem;
            }

            .sidebar-nav i {
                display: none;
            }

            .main-content {
                margin-left: 0;
                margin-top: 80px;
                padding: 1rem;
            }

            .top-bar {
                flex-direction: column;
                align-items: flex-start;
            }

            .top-bar h2 {
                font-size: 1.4rem;
                width: 100%;
            }

            .top-bar-actions {
                width: 100%;
            }

            .action-buttons {
                grid-template-columns: repeat(2, 1fr);
            }

            .info-item {
                flex-direction: column;
                gap: 0.5rem;
            }
        }

        @media (max-width: 480px) {
            .sidebar {
                padding: 0.75rem 0;
            }

            .sidebar-brand {
                padding: 0 0.75rem;
                font-size: 1rem;
            }

            .sidebar-nav {
                padding: 0 0.75rem;
                gap: 0.35rem;
            }

            .sidebar-nav a {
                padding: 0.5rem 0.5rem;
                font-size: 0.7rem;
            }

            .main-content {
                margin-top: 70px;
                padding: 0.75rem;
            }

            .top-bar {
                padding: 1rem;
            }

            .top-bar h2 {
                font-size: 1.2rem;
            }

            .stat-card {
                padding: 1rem;
                margin-bottom: 1rem;
            }

            .quick-actions {
                padding: 1rem;
                margin-bottom: 1rem;
            }

            .action-buttons {
                grid-template-columns: 1fr;
                gap: 0.5rem;
            }

            .action-btn {
                padding: 0.75rem 1rem;
                font-size: 0.8rem;
            }

            .info-section {
                padding: 1rem;
            }
        }
    </style>
</head>
<body>

    <!-- SIDEBAR -->
    <div class="sidebar">
        <div class="sidebar-brand">
            <i class="fas fa-home"></i> <span>BH FINDER</span>
        </div>
        <ul class="sidebar-nav">
            <li><a href="dashboard.php" class="active"><i class="fas fa-chart-line"></i> Dashboard</a></li>
            <li><a href="boarding_houses.php"><i class="fas fa-building"></i> My BH</a></li>
            <li><a href="pricing_insights.php"><i class="fas fa-chart-bar"></i> Pricing</a></li>
            <li><a href="../index.php"><i class="fas fa-globe"></i> Public Site</a></li>
            <li><a href="../auth/logout.php"><i class="fas fa-sign-out-alt"></i> Logout</a></li>
        </ul>
    </div>

    <!-- MAIN CONTENT -->
    <div class="main-content">
        <!-- TOP BAR -->
        <div class="top-bar">
            <h2>👋 Welcome, <?php echo htmlspecialchars($ownerName); ?>!</h2>
            <div class="top-bar-actions">
                <a href="../auth/logout.php" class="btn-logout">
                    <i class="fas fa-sign-out-alt"></i> Logout
                </a>
            </div>
        </div>

        <!-- ERROR MESSAGE -->
        <?php if (isset($error)): ?>
            <div class="alert alert-danger alert-dismissible fade show" role="alert">
                <i class="fas fa-exclamation-circle"></i> <?php echo htmlspecialchars($error); ?>
                <button type="button" class="btn-close" data-bs-dismiss="alert"></button>
            </div>
        <?php endif; ?>

        <!-- STATISTICS -->
        <div class="row g-3 g-md-4">
            <div class="col-lg-3 col-md-6">
                <div class="stat-card">
                    <div class="stat-icon"><i class="fas fa-home"></i></div>
                    <div class="stat-number"><?php echo $totalBH; ?></div>
                    <div class="stat-label">Boarding Houses</div>
                </div>
            </div>
            <div class="col-lg-3 col-md-6">
                <div class="stat-card">
                    <div class="stat-icon"><i class="fas fa-door-open"></i></div>
                    <div class="stat-number"><?php echo $totalRooms; ?></div>
                    <div class="stat-label">Total Rooms</div>
                </div>
            </div>
            <div class="col-lg-3 col-md-6">
                <div class="stat-card">
                    <div class="stat-icon"><i class="fas fa-check-circle"></i></div>
                    <div class="stat-number"><?php echo $availableRooms; ?></div>
                    <div class="stat-label">Available</div>
                    <span class="stat-badge">Ready to Rent</span>
                </div>
            </div>
            <div class="col-lg-3 col-md-6">
                <div class="stat-card">
                    <div class="stat-icon"><i class="fas fa-lock"></i></div>
                    <div class="stat-number"><?php echo $occupiedRooms; ?></div>
                    <div class="stat-label">Occupied</div>
                    <span class="stat-badge" style="background: #f59e0b;">Rented Out</span>
                </div>
            </div>
        </div>

        <!-- QUICK ACTIONS -->
        <div class="quick-actions">
            <h4>⚡ Quick Actions</h4>
            <div class="action-buttons">
                <a href="add_boarding_house.php" class="action-btn">
                    <i class="fas fa-plus-circle"></i> Add BH
                </a>
                <a href="boarding_houses.php" class="action-btn secondary">
                    <i class="fas fa-list"></i> My BH
                </a>
                <a href="pricing_insights.php" class="action-btn" style="background: linear-gradient(135deg, #f59e0b 0%, #fbbf24 100%);">
                    <i class="fas fa-chart-bar"></i> Pricing
                </a>
                <a href="../index.php" class="action-btn" style="background: linear-gradient(135deg, #8b5cf6 0%, #a78bfa 100%);">
                    <i class="fas fa-search"></i> Browse
                </a>
            </div>
        </div>

        <!-- ADDITIONAL INFO -->
        <div class="info-section">
            <h4>📊 Account Overview</h4>
            <div class="info-item">
                <span class="info-label">Average Room Price:</span>
                <span class="info-value">₱<?php echo number_format($avgPrice, 0); ?></span>
            </div>
            <div class="info-item">
                <span class="info-label">Occupancy Rate:</span>
                <span class="info-value"><?php echo $totalRooms > 0 ? round(($occupiedRooms / $totalRooms) * 100) : 0; ?>%</span>
            </div>
            <div class="info-item">
                <span class="info-label">Account Email:</span>
                <span class="info-value"><?php echo htmlspecialchars($ownerEmail); ?></span>
            </div>
        </div>
    </div>

    <script src="https://cdnjs.cloudflare.com/ajax/libs/bootstrap/5.3.3/js/bootstrap.bundle.min.js"></script>
</body>
</html>
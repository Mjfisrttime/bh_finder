<?php
/**
 * ==========================================================
 * BH FINDER - Owner: Boarding Houses List View (Redesigned)
 * ==========================================================
 * Modern, responsive, clean design
 * MVC Pattern - View
 * ----------------------------------------------------------
 * File: includes/owner_bh_list_view.php
 * Version: 2.0 (Day 16 - Modern Responsive Design)
 */
?>

<!DOCTYPE html>
<html lang="en">

<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>My Boarding Houses - BH FINDER</title>
    <link href="https://cdnjs.cloudflare.com/ajax/libs/bootstrap/5.3.3/css/bootstrap.min.css" rel="stylesheet">
    <link rel="stylesheet" href="https://cdnjs.cloudflare.com/ajax/libs/font-awesome/6.4.0/css/all.min.css">
    <style>
        :root {
            --primary: #667eea;
            --secondary: #764ba2;
            --success: #10b981;
            --success-light: #34d399;
            --danger: #ef4444;
            --danger-light: #fecaca;
            --warning: #f59e0b;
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

        .btn-add {
            background: linear-gradient(135deg, var(--success) 0%, var(--success-light) 100%);
            color: white;
            border: none;
            padding: clamp(0.65rem, 1.5vw, 0.85rem) clamp(1rem, 2vw, 1.5rem);
            border-radius: clamp(8px, 1.5vw, 12px);
            font-weight: 600;
            font-size: clamp(0.8rem, 2vw, 0.95rem);
            transition: all 0.3s ease;
            display: flex;
            align-items: center;
            gap: clamp(0.5rem, 1vw, 0.75rem);
            text-decoration: none;
            cursor: pointer;
            box-shadow: 0 4px 15px rgba(16, 185, 129, 0.2);
        }

        .btn-add:hover {
            transform: translateY(-3px);
            box-shadow: 0 8px 25px rgba(16, 185, 129, 0.3);
            color: white;
            text-decoration: none;
        }

        .btn-add i {
            font-size: clamp(0.9rem, 2vw, 1.1rem);
        }

        /* ===== ALERT ===== */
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

        /* ===== BH CARD ===== */
        .bh-card {
            background: var(--card-bg);
            backdrop-filter: blur(10px);
            padding: clamp(1.25rem, 3vw, 1.75rem);
            border-radius: clamp(10px, 2vw, 15px);
            box-shadow: 0 4px 15px rgba(0, 0, 0, 0.08);
            border: 1px solid rgba(102, 126, 234, 0.1);
            margin-bottom: clamp(1.25rem, 2vw, 1.75rem);
            transition: all 0.4s cubic-bezier(0.175, 0.885, 0.32, 1.275);
            display: grid;
            grid-template-columns: auto 1fr;
            gap: clamp(1rem, 3vw, 1.5rem);
            align-items: start;
        }

        .bh-card:hover {
            transform: translateY(-6px);
            box-shadow: 0 15px 40px rgba(102, 126, 234, 0.15);
        }

        .bh-icon {
            font-size: clamp(2.5rem, 6vw, 3rem);
            background: linear-gradient(135deg, var(--primary) 0%, var(--secondary) 100%);
            -webkit-background-clip: text;
            -webkit-text-fill-color: transparent;
            background-clip: text;
            flex-shrink: 0;
        }

        .bh-content {
            display: flex;
            flex-direction: column;
            gap: clamp(0.75rem, 2vw, 1rem);
        }

        .bh-header {
            display: flex;
            justify-content: space-between;
            align-items: flex-start;
            gap: 1rem;
            flex-wrap: wrap;
        }

        .bh-card h5 {
            color: #333;
            margin: 0;
            font-weight: 700;
            font-size: clamp(1rem, 3vw, 1.2rem);
        }

        .room-badge {
            display: inline-flex;
            align-items: center;
            gap: clamp(0.35rem, 0.75vw, 0.5rem);
            background: linear-gradient(135deg, rgba(102, 126, 234, 0.1) 0%, rgba(118, 75, 162, 0.1) 100%);
            color: var(--primary);
            padding: clamp(0.4rem, 1vw, 0.5rem) clamp(0.75rem, 1.5vw, 1rem);
            border-radius: clamp(15px, 2vw, 20px);
            font-size: clamp(0.7rem, 1.5vw, 0.8rem);
            font-weight: 700;
            white-space: nowrap;
        }

        .bh-info {
            color: #666;
            font-size: clamp(0.8rem, 2vw, 0.9rem);
            display: grid;
            grid-template-columns: repeat(auto-fit, minmax(250px, 1fr));
            gap: clamp(0.75rem, 1.5vw, 1rem);
        }

        .bh-info-item {
            display: flex;
            align-items: flex-start;
            gap: clamp(0.5rem, 1vw, 0.75rem);
        }

        .bh-info-item i {
            color: var(--primary);
            margin-top: clamp(0.2rem, 0.5vw, 0.3rem);
            font-size: clamp(0.8rem, 1.5vw, 0.95rem);
            flex-shrink: 0;
        }

        .bh-info-text {
            display: flex;
            flex-direction: column;
            gap: clamp(0.2rem, 0.5vw, 0.3rem);
        }

        .bh-info-label {
            font-weight: 600;
            color: #333;
        }

        .bh-info-value {
            color: #666;
            word-break: break-word;
        }

        /* ===== ACTION BUTTONS ===== */
        .action-buttons {
            display: grid;
            grid-template-columns: repeat(auto-fit, minmax(clamp(100px, 25vw, 140px), 1fr));
            gap: clamp(0.5rem, 1vw, 0.75rem);
            padding-top: clamp(0.75rem, 1.5vw, 1rem);
            border-top: 1px solid rgba(102, 126, 234, 0.1);
        }

        .btn-action {
            padding: clamp(0.6rem, 1.5vw, 0.75rem) clamp(0.75rem, 1.5vw, 1rem);
            border-radius: clamp(6px, 1vw, 8px);
            font-size: clamp(0.75rem, 1.5vw, 0.85rem);
            font-weight: 600;
            text-decoration: none;
            cursor: pointer;
            border: none;
            transition: all 0.3s ease;
            display: flex;
            align-items: center;
            justify-content: center;
            gap: clamp(0.35rem, 0.75vw, 0.5rem);
        }

        .btn-action i {
            font-size: clamp(0.8rem, 1.5vw, 0.95rem);
        }

        .btn-view {
            background: linear-gradient(135deg, var(--primary) 0%, var(--secondary) 100%);
            color: white;
            box-shadow: 0 2px 8px rgba(102, 126, 234, 0.15);
        }

        .btn-view:hover {
            transform: translateY(-2px);
            box-shadow: 0 4px 12px rgba(102, 126, 234, 0.25);
            color: white;
            text-decoration: none;
        }

        .btn-edit {
            background: linear-gradient(135deg, var(--warning) 0%, #fbbf24 100%);
            color: white;
            box-shadow: 0 2px 8px rgba(245, 158, 11, 0.15);
        }

        .btn-edit:hover {
            transform: translateY(-2px);
            box-shadow: 0 4px 12px rgba(245, 158, 11, 0.25);
            color: white;
            text-decoration: none;
        }

        .btn-delete {
            background: linear-gradient(135deg, var(--danger) 0%, #fca5a5 100%);
            color: white;
            box-shadow: 0 2px 8px rgba(239, 68, 68, 0.15);
        }

        .btn-delete:hover {
            transform: translateY(-2px);
            box-shadow: 0 4px 12px rgba(239, 68, 68, 0.25);
            color: white;
            text-decoration: none;
        }

        /* ===== NO DATA ===== */
        .no-data {
            text-align: center;
            padding: clamp(2rem, 6vw, 4rem) clamp(1rem, 4vw, 2rem);
            background: var(--card-bg);
            border-radius: clamp(10px, 2vw, 15px);
            box-shadow: 0 4px 20px rgba(0, 0, 0, 0.08);
            border: 1px solid rgba(102, 126, 234, 0.1);
        }

        .no-data-icon {
            font-size: clamp(3rem, 10vw, 4.5rem);
            color: rgba(102, 126, 234, 0.2);
            margin-bottom: clamp(1rem, 2vw, 1.5rem);
        }

        .no-data h3 {
            color: #333;
            font-weight: 700;
            margin-bottom: clamp(0.5rem, 1vw, 0.75rem);
            font-size: clamp(1.2rem, 4vw, 1.5rem);
        }

        .no-data p {
            color: #666;
            margin-bottom: clamp(1rem, 2vw, 1.5rem);
            font-size: clamp(0.9rem, 2vw, 1rem);
        }

        .no-data .btn {
            padding: clamp(0.7rem, 1.5vw, 0.9rem) clamp(1.25rem, 2.5vw, 1.75rem);
            font-size: clamp(0.85rem, 2vw, 0.95rem);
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

            .bh-card {
                grid-template-columns: 1fr;
                gap: 0.75rem;
            }

            .bh-header {
                flex-direction: column;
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

            .bh-card {
                grid-template-columns: 1fr;
                gap: 0.75rem;
            }

            .bh-icon {
                font-size: 2.5rem;
            }

            .bh-info {
                grid-template-columns: 1fr;
                gap: 0.5rem;
            }

            .action-buttons {
                grid-template-columns: repeat(3, 1fr);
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

            .bh-card {
                padding: 1rem;
                margin-bottom: 1rem;
            }

            .action-buttons {
                grid-template-columns: 1fr;
                gap: 0.5rem;
            }

            .btn-action {
                width: 100%;
            }

            .no-data {
                padding: 2rem 1rem;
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
            <li><a href="dashboard.php"><i class="fas fa-chart-line"></i> Dashboard</a></li>
            <li><a href="boarding_houses.php" class="active"><i class="fas fa-building"></i> My BH</a></li>
            <li><a href="pricing_insights.php"><i class="fas fa-chart-bar"></i> Pricing</a></li>
            <li><a href="../index.php"><i class="fas fa-globe"></i> Public Site</a></li>
            <li><a href="../auth/logout.php"><i class="fas fa-sign-out-alt"></i> Logout</a></li>
        </ul>
    </div>

    <!-- MAIN CONTENT -->
    <div class="main-content">
        <!-- TOP BAR -->
        <div class="top-bar">
            <h2>🏢 My Boarding Houses</h2>
            <a href="add_boarding_house.php" class="btn-add">
                <i class="fas fa-plus-circle"></i> Add New
            </a>
        </div>

        <!-- ERROR MESSAGE -->
        <?php if (isset($error)): ?>
            <div class="alert alert-danger alert-dismissible fade show" role="alert">
                <i class="fas fa-exclamation-circle"></i> <?php echo htmlspecialchars($error); ?>
                <button type="button" class="btn-close" data-bs-dismiss="alert"></button>
            </div>
        <?php endif; ?>

        <!-- BOARDING HOUSES LIST -->
        <?php if (empty($boardingHouses)): ?>
            <div class="no-data">
                <div class="no-data-icon">
                    <i class="fas fa-inbox"></i>
                </div>
                <h3>No Boarding Houses Yet</h3>
                <p>You haven't added any boarding houses. Start by adding your first one!</p>
                <a href="add_boarding_house.php" class="btn btn-primary"
                    style="background: linear-gradient(135deg, var(--success) 0%, var(--success-light) 100%); color: white; border: none;">
                    <i class="fas fa-plus-circle"></i> Add Your First BH
                </a>
            </div>
        <?php else: ?>
            <?php foreach ($boardingHouses as $bh): ?>
                <div class="bh-card">
                    <!-- ICON -->
                    <div class="bh-icon">
                        <i class="fas fa-building"></i>
                    </div>

                    <!-- CONTENT -->
                    <div class="bh-content">
                        <!-- HEADER -->
                        <div class="bh-header">
                            <h5><?php echo htmlspecialchars($bh['name']); ?></h5>
                            <span class="room-badge">
                                <i class="fas fa-door-open"></i> <?php echo $bh['room_count']; ?> rooms
                            </span>
                        </div>

                        <!-- INFO -->
                        <div class="bh-info">
                            <div class="bh-info-item">
                                <i class="fas fa-map-marker-alt"></i>
                                <div class="bh-info-text">
                                    <span class="bh-info-label">Location</span>
                                    <span class="bh-info-value"><?php echo htmlspecialchars($bh['address']); ?>,
                                        <?php echo htmlspecialchars($bh['city']); ?></span>
                                </div>
                            </div>

                            <div class="bh-info-item">
                                <i class="fas fa-phone"></i>
                                <div class="bh-info-text">
                                    <span class="bh-info-label">Contact</span>
                                    <span
                                        class="bh-info-value"><?php echo htmlspecialchars($bh['contact_number'] ?? 'N/A'); ?></span>
                                </div>
                            </div>
                        </div>

                        <!-- DESCRIPTION -->
                        <?php if (!empty($bh['description'])): ?>
                            <div class="bh-info-item">
                                <i class="fas fa-file-alt"></i>
                                <div class="bh-info-text">
                                    <span class="bh-info-label">Description</span>
                                    <span
                                        class="bh-info-value"><?php echo htmlspecialchars(substr($bh['description'], 0, 80)); ?>...</span>
                                </div>
                            </div>
                        <?php endif; ?>

                        <!-- ACTIONS -->
                        <div class="action-buttons">
                            <a href="rooms.php?bh_id=<?php echo $bh['id']; ?>" class="btn-action btn-view">
                                <i class="fas fa-list"></i> Rooms
                            </a>
                            <a href="edit_boarding_house.php?id=<?php echo $bh['id']; ?>" class="btn-action btn-edit">
                                <i class="fas fa-edit"></i> Edit
                            </a>
                            <form action="delete_boarding_house.php" method="POST" style="display:inline;"
                                onsubmit="return confirm('Are you sure? This will delete all associated rooms.');">
                                <input type="hidden" name="id" value="<?php echo $bh['id']; ?>">
                                <?php echo csrfField(); ?>
                                <button type="submit" class="btn-action btn-delete">
                                    <i class="fas fa-trash"></i> Delete
                                </button>
                            </form>
                        </div>
                    </div>
                </div>
            <?php endforeach; ?>
        <?php endif; ?>
    </div>

    <script src="https://cdnjs.cloudflare.com/ajax/libs/bootstrap/5.3.3/js/bootstrap.bundle.min.js"></script>
</body>

</html>
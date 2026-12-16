<?php
/**
 * ==========================================================
 * BH FINDER - Pricing Insights (Redesigned)
 * ==========================================================
 * Modern, responsive, data-driven pricing recommendations
 * ----------------------------------------------------------
 * File: owner/pricing_insights.php
 * Version: 2.0 (Day 16 - Modern Responsive Design)
 */
?>

<!DOCTYPE html>
<html lang="en">

<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Pricing Insights - BH FINDER</title>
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

        /* ===== HEADER ===== */
        .header {
            background: var(--card-bg);
            backdrop-filter: blur(10px);
            padding: clamp(1.5rem, 3vw, 2rem);
            border-radius: clamp(10px, 2vw, 15px);
            margin-bottom: clamp(1.5rem, 3vw, 2rem);
            box-shadow: 0 4px 20px rgba(0, 0, 0, 0.08);
            border: 1px solid rgba(102, 126, 234, 0.1);
        }

        .header h1 {
            background: linear-gradient(135deg, var(--primary) 0%, var(--secondary) 100%);
            -webkit-background-clip: text;
            -webkit-text-fill-color: transparent;
            background-clip: text;
            font-weight: 700;
            margin: 0 0 clamp(0.5rem, 1vw, 0.75rem) 0;
            font-size: clamp(1.5rem, 5vw, 2rem);
            display: flex;
            align-items: center;
            gap: clamp(0.5rem, 1vw, 0.75rem);
        }

        .header h1 i {
            font-size: clamp(1.25rem, 4vw, 1.75rem);
        }

        .header p {
            color: #666;
            margin: 0;
            font-size: clamp(0.85rem, 2vw, 0.95rem);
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

        /* ===== NO ROOMS ===== */
        .no-rooms {
            text-align: center;
            padding: clamp(2rem, 6vw, 4rem) clamp(1rem, 4vw, 2rem);
            background: var(--card-bg);
            border-radius: clamp(10px, 2vw, 15px);
            box-shadow: 0 4px 20px rgba(0, 0, 0, 0.08);
            border: 1px solid rgba(102, 126, 234, 0.1);
        }

        .no-rooms i {
            font-size: clamp(3rem, 10vw, 4.5rem);
            color: rgba(102, 126, 234, 0.2);
            margin-bottom: clamp(1rem, 2vw, 1.5rem);
        }

        .no-rooms h3 {
            color: #333;
            font-weight: 700;
            margin-bottom: clamp(0.5rem, 1vw, 0.75rem);
            font-size: clamp(1.2rem, 4vw, 1.5rem);
        }

        .no-rooms p {
            color: #666;
            margin-bottom: clamp(1rem, 2vw, 1.5rem);
            font-size: clamp(0.9rem, 2vw, 1rem);
        }

        /* ===== INSIGHT CARD ===== */
        .insight-card {
            background: var(--card-bg);
            backdrop-filter: blur(10px);
            border-radius: clamp(10px, 2vw, 15px);
            padding: clamp(1.25rem, 3vw, 1.75rem);
            margin-bottom: clamp(1.25rem, 2vw, 1.75rem);
            box-shadow: 0 4px 15px rgba(0, 0, 0, 0.08);
            border: 2px solid rgba(102, 126, 234, 0.1);
            border-left: clamp(4px, 1vw, 6px) solid var(--primary);
            transition: all 0.4s cubic-bezier(0.175, 0.885, 0.32, 1.275);
        }

        .insight-card:hover {
            transform: translateY(-4px);
            box-shadow: 0 12px 30px rgba(102, 126, 234, 0.15);
        }

        .insight-card.optimal {
            border-left-color: var(--success);
        }

        .insight-card.high {
            border-left-color: var(--danger);
        }

        .insight-card.low {
            border-left-color: var(--warning);
        }

        .room-header {
            display: flex;
            justify-content: space-between;
            align-items: flex-start;
            gap: clamp(1rem, 2vw, 1.5rem);
            margin-bottom: clamp(1rem, 2vw, 1.5rem);
            padding-bottom: clamp(1rem, 2vw, 1.5rem);
            border-bottom: 1px solid rgba(102, 126, 234, 0.1);
            flex-wrap: wrap;
        }

        .room-header h5 {
            margin: 0;
            color: #333;
            font-weight: 700;
            font-size: clamp(1rem, 3vw, 1.2rem);
        }

        .room-header small {
            color: #666;
            font-size: clamp(0.75rem, 1.5vw, 0.85rem);
        }

        .confidence-badge {
            display: inline-block;
            padding: clamp(0.4rem, 1vw, 0.5rem) clamp(0.75rem, 1.5vw, 1rem);
            border-radius: 20px;
            font-size: clamp(0.7rem, 1.5vw, 0.8rem);
            font-weight: 700;
            white-space: nowrap;
        }

        .confidence-badge.high {
            background: rgba(16, 185, 129, 0.15);
            color: #059669;
        }

        .confidence-badge.medium {
            background: rgba(245, 158, 11, 0.15);
            color: #d97706;
        }

        .confidence-badge.low {
            background: rgba(239, 68, 68, 0.15);
            color: #dc2626;
        }

        /* ===== PRICE DISPLAY ===== */
        .price-display {
            display: grid;
            grid-template-columns: repeat(auto-fit, minmax(clamp(120px, 25vw, 160px), 1fr));
            gap: clamp(0.75rem, 1.5vw, 1.25rem);
            margin: clamp(1rem, 2vw, 1.5rem) 0;
        }

        .price-item {
            text-align: center;
            padding: clamp(1rem, 2vw, 1.5rem);
            background: linear-gradient(135deg, rgba(102, 126, 234, 0.08) 0%, rgba(118, 75, 162, 0.08) 100%);
            border-radius: clamp(8px, 1.5vw, 12px);
            border: 1px solid rgba(102, 126, 234, 0.1);
        }

        .price-item .label {
            font-size: clamp(0.7rem, 1.5vw, 0.8rem);
            color: #666;
            margin-bottom: clamp(0.35rem, 0.75vw, 0.5rem);
            text-transform: uppercase;
            letter-spacing: 0.5px;
            font-weight: 600;
        }

        .price-item .amount {
            font-size: clamp(1.3rem, 4vw, 1.75rem);
            font-weight: 700;
            color: var(--primary);
        }

        /* ===== AMENITIES GRID ===== */
        .amenities-grid {
            display: grid;
            grid-template-columns: repeat(auto-fit, minmax(clamp(80px, 20vw, 110px), 1fr));
            gap: clamp(0.5rem, 1vw, 0.75rem);
            margin-top: clamp(1rem, 2vw, 1.5rem);
        }

        .amenity-badge {
            padding: clamp(0.6rem, 1.5vw, 0.8rem);
            border-radius: clamp(6px, 1vw, 8px);
            text-align: center;
            font-size: clamp(0.75rem, 1.5vw, 0.85rem);
            font-weight: 600;
            background: rgba(102, 126, 234, 0.08);
            color: #333;
            border: 1px solid rgba(102, 126, 234, 0.15);
            display: flex;
            flex-direction: column;
            align-items: center;
            gap: clamp(0.35rem, 0.75vw, 0.5rem);
            transition: all 0.3s ease;
        }

        .amenity-badge i {
            font-size: clamp(1rem, 2vw, 1.2rem);
        }

        .amenity-badge.active {
            background: rgba(16, 185, 129, 0.15);
            color: #059669;
            border-color: rgba(16, 185, 129, 0.3);
        }

        /* ===== MARKET INSIGHTS ===== */
        .market-insights {
            background: linear-gradient(135deg, rgba(102, 126, 234, 0.08) 0%, rgba(118, 75, 162, 0.08) 100%);
            padding: clamp(1rem, 2vw, 1.5rem);
            border-radius: clamp(8px, 1.5vw, 12px);
            margin-top: clamp(1rem, 2vw, 1.5rem);
            border: 1px solid rgba(102, 126, 234, 0.15);
        }

        .market-insights-title {
            font-weight: 700;
            color: var(--primary);
            margin-bottom: clamp(0.75rem, 1.5vw, 1rem);
            font-size: clamp(0.9rem, 2vw, 1rem);
            display: flex;
            align-items: center;
            gap: 0.5rem;
        }

        .insight-row {
            display: flex;
            justify-content: space-between;
            padding: clamp(0.6rem, 1.5vw, 0.85rem) 0;
            border-bottom: 1px solid rgba(102, 126, 234, 0.1);
            font-size: clamp(0.8rem, 1.5vw, 0.9rem);
            flex-wrap: wrap;
            gap: 1rem;
        }

        .insight-row:last-child {
            border-bottom: none;
        }

        .insight-label {
            color: #666;
            font-weight: 600;
        }

        .insight-value {
            color: var(--primary);
            font-weight: 700;
        }

        /* ===== ACTION BUTTONS ===== */
        .action-buttons {
            margin-top: clamp(1rem, 2vw, 1.5rem);
            display: flex;
            gap: clamp(0.5rem, 1vw, 0.75rem);
            flex-wrap: wrap;
        }

        .btn-action {
            padding: clamp(0.6rem, 1.5vw, 0.75rem) clamp(1rem, 2vw, 1.25rem);
            border-radius: clamp(6px, 1vw, 8px);
            font-size: clamp(0.75rem, 1.5vw, 0.85rem);
            font-weight: 600;
            text-decoration: none;
            border: none;
            transition: all 0.3s ease;
            display: inline-flex;
            align-items: center;
            gap: clamp(0.35rem, 0.75vw, 0.5rem);
            cursor: pointer;
        }

        .btn-action i {
            font-size: clamp(0.8rem, 1.5vw, 0.95rem);
        }

        .btn-edit {
            background: linear-gradient(135deg, var(--primary) 0%, var(--secondary) 100%);
            color: white;
            box-shadow: 0 2px 8px rgba(102, 126, 234, 0.15);
        }

        .btn-edit:hover {
            transform: translateY(-2px);
            box-shadow: 0 4px 12px rgba(102, 126, 234, 0.25);
            color: white;
            text-decoration: none;
        }

        .btn-copy {
            background: rgba(102, 126, 234, 0.1);
            color: var(--primary);
            border: 1px solid rgba(102, 126, 234, 0.2);
            box-shadow: none;
        }

        .btn-copy:hover {
            background: rgba(102, 126, 234, 0.15);
            border-color: rgba(102, 126, 234, 0.3);
            color: var(--primary);
            text-decoration: none;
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

            .room-header {
                flex-direction: column;
            }

            .price-display {
                grid-template-columns: repeat(2, 1fr);
            }

            .action-buttons {
                flex-direction: column;
            }

            .btn-action {
                width: 100%;
                justify-content: center;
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

            .header {
                padding: 1rem;
            }

            .insight-card {
                padding: 1rem;
            }

            .price-display {
                grid-template-columns: 1fr;
            }

            .amenities-grid {
                grid-template-columns: repeat(2, 1fr);
            }

            .no-rooms {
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
            <li><a href="boarding_houses.php"><i class="fas fa-building"></i> My BH</a></li>
            <li><a href="pricing_insights.php" class="active"><i class="fas fa-chart-bar"></i> Pricing</a></li>
            <li><a href="../index.php"><i class="fas fa-globe"></i> Public Site</a></li>
            <li><a href="../auth/logout.php"><i class="fas fa-sign-out-alt"></i> Logout</a></li>
        </ul>
    </div>

    <!-- MAIN CONTENT -->
    <div class="main-content">
        <!-- HEADER -->
        <div class="header">
            <h1><i class="fas fa-chart-bar"></i> Pricing Insights</h1>
            <p>AI-recommended prices based on market demand & seeker preferences</p>
        </div>

        <!-- ERROR MESSAGE -->
        <?php if (isset($error)): ?>
            <div class="alert alert-danger alert-dismissible fade show" role="alert">
                <i class="fas fa-exclamation-circle"></i> <?php echo htmlspecialchars($error); ?>
                <button type="button" class="btn-close" data-bs-dismiss="alert"></button>
            </div>
        <?php endif; ?>

        <!-- NO ROOMS -->
        <?php if (empty($bhRooms)): ?>
            <div class="no-rooms">
                <i class="fas fa-chart-line"></i>
                <h3>No Rooms Yet</h3>
                <p>Add boarding houses and rooms to get AI-powered pricing recommendations.</p>
                <a href="boarding_houses.php" class="btn btn-primary"
                    style="background: linear-gradient(135deg, var(--success) 0%, var(--success-light) 100%); color: white; border: none; font-size: clamp(0.8rem, 2vw, 0.9rem); padding: clamp(0.6rem, 1.5vw, 0.8rem) clamp(1rem, 2vw, 1.5rem);">
                    <i class="fas fa-plus-circle"></i> Add Boarding House
                </a>
            </div>
        <?php else: ?>

            <!-- ROOMS & RECOMMENDATIONS -->
            <?php foreach ($bhRooms as $bhId => $bh): ?>
                <?php if (empty($bh['rooms'])): ?>
                    <div class="insight-card">
                        <h5><?php echo htmlspecialchars($bh['bh_name']); ?></h5>
                        <p style="color: #666; margin: 0; font-size: clamp(0.85rem, 2vw, 0.95rem);">No rooms added yet.</p>
                    </div>
                <?php else: ?>

                    <?php foreach ($bh['rooms'] as $room): ?>
                        <?php
                        // Look up room tier from classifications
                        $tierStmt = $pdo->prepare("SELECT assigned_tier FROM room_tier_classifications WHERE room_id = ?");
                        $tierStmt->execute([$room['room_id']]);
                        $tierRow = $tierStmt->fetch(PDO::FETCH_ASSOC);
                        $roomTier = $tierRow['assigned_tier'] ?? null;

                        $amenities = [
                            'wifi' => $room['has_wifi'],
                            'ac' => $room['has_ac'],
                            'bathroom' => $room['has_bathroom'],
                            'kitchen' => $room['has_kitchen'],
                            'parking' => $room['has_parking'],
                            'tier' => $roomTier
                        ];

                        $recommendation = getRecommendedPrice(
                            $bh['city'],
                            $room['capacity'],
                            $amenities,
                            $pdo
                        );

                        $currentPrice = (int) $room['price'];
                        $recommendedPrice = $recommendation['recommended_price'] ?? 0;

                        if ($recommendedPrice === 0) {
                            $cardClass = '';
                        } elseif (abs($currentPrice - $recommendedPrice) <= ($recommendedPrice * 0.1)) {
                            $cardClass = 'optimal';
                        } elseif ($currentPrice > ($recommendedPrice * 1.2)) {
                            $cardClass = 'high';
                        } else {
                            $cardClass = 'low';
                        }

                        $confidence = $recommendation['confidence'] ?? 0;
                        $confidenceClass = $confidence >= 70 ? 'high' : ($confidence >= 40 ? 'medium' : 'low');
                        ?>

                        <div class="insight-card <?php echo $cardClass; ?>">
                            <div class="room-header">
                                <div>
                                    <h5><?php echo htmlspecialchars($bh['bh_name']); ?> - Room
                                        #<?php echo htmlspecialchars($room['room_number']); ?></h5>
                                    <small><?php echo htmlspecialchars($bh['city']); ?> • <?php echo $room['capacity']; ?>
                                        person(s)</small>
                                </div>
                                <?php if (!isset($recommendation['error']) && $confidence > 0): ?>
                                    <span class="confidence-badge <?php echo $confidenceClass; ?>">
                                        <?php echo $confidence; ?>% Confidence
                                    </span>
                                <?php else: ?>
                                    <span class="confidence-badge low">
                                        Not Trained
                                    </span>
                                <?php endif; ?>
                            </div>

                            <?php if (isset($recommendation['error'])): ?>
                                <div class="alert alert-info mb-3" style="margin-bottom: 1rem;">
                                    <i class="fas fa-info-circle"></i>
                                    <?php echo htmlspecialchars($recommendation['error']); ?>
                                </div>
                            <?php else: ?>

                                <!-- PRICE COMPARISON -->
                                <div class="price-display">
                                    <div class="price-item">
                                        <div class="label">Your Current</div>
                                        <div class="amount">₱<?php echo number_format($currentPrice); ?></div>
                                    </div>
                                    <div class="price-item">
                                        <div class="label">Recommended</div>
                                        <div class="amount" style="color: var(--success);">₱<?php echo number_format($recommendedPrice); ?>
                                        </div>
                                    </div>
                                    <div class="price-item">
                                        <div class="label">Market Range</div>
                                        <div class="amount" style="font-size: clamp(1.1rem, 3vw, 1.5rem);">
                                            ₱<?php echo number_format($recommendation['min_price']); ?> -
                                            ₱<?php echo number_format($recommendation['max_price']); ?></div>
                                    </div>
                                </div>

                                <!-- AMENITIES -->
                                <div class="amenities-grid">
                                    <div class="amenity-badge <?php echo $room['has_wifi'] ? 'active' : ''; ?>">
                                        <i class="fas fa-wifi"></i> <span>WiFi</span>
                                    </div>
                                    <div class="amenity-badge <?php echo $room['has_ac'] ? 'active' : ''; ?>">
                                        <i class="fas fa-fan"></i> <span>AC</span>
                                    </div>
                                    <div class="amenity-badge <?php echo $room['has_bathroom'] ? 'active' : ''; ?>">
                                        <i class="fas fa-droplet"></i> <span>Bath</span>
                                    </div>
                                    <div class="amenity-badge <?php echo $room['has_kitchen'] ? 'active' : ''; ?>">
                                        <i class="fas fa-utensils"></i> <span>Kitchen</span>
                                    </div>
                                    <div class="amenity-badge <?php echo $room['has_parking'] ? 'active' : ''; ?>">
                                        <i class="fas fa-car"></i> <span>Parking</span>
                                    </div>
                                </div>

                                <!-- MARKET INSIGHTS -->
                                <div class="market-insights">
                                    <div class="market-insights-title">
                                        <i class="fas fa-chart-pie"></i> Market Data for <?php echo htmlspecialchars($bh['city']); ?>
                                    </div>
                                    <div class="insight-row">
                                        <span class="insight-label">Search Results:</span>
                                        <span class="insight-value">
                                            <?php echo (int) ($recommendation['data_points'] ?? 0); ?>
                                        </span>
                                    </div>
                                    <div class="insight-row">
                                        <span class="insight-label">Market Average:</span>
                                        <span class="insight-value">₱<?php
                                        $marketAvg = 0;
                                        if (isset($citiesAnalysis[$bh['city']]['stats'])) {
                                            $marketAvg = (int) ($citiesAnalysis[$bh['city']]['stats']['avg_budget'] ?? 0);
                                        }
                                        echo number_format($marketAvg);
                                        ?></span>
                                    </div>
                                    <div class="insight-row">
                                        <span class="insight-label">WiFi Demand:</span>
                                        <span class="insight-value"><?php
                                        $wifiDemand = 0;
                                        if (isset($citiesAnalysis[$bh['city']]['amenities'])) {
                                            $wifiDemand = (int) ($citiesAnalysis[$bh['city']]['amenities']['wifi_pct'] ?? 0);
                                        }
                                        echo $wifiDemand;
                                        ?>%</span>
                                    </div>
                                    <div class="insight-row">
                                        <span class="insight-label">AC Demand:</span>
                                        <span class="insight-value"><?php
                                        $acDemand = 0;
                                        if (isset($citiesAnalysis[$bh['city']]['amenities'])) {
                                            $acDemand = (int) ($citiesAnalysis[$bh['city']]['amenities']['ac_pct'] ?? 0);
                                        }
                                        echo $acDemand;
                                        ?>%</span>
                                    </div>
                                    <div class="insight-row">
                                        <span class="insight-label">Bathroom Demand:</span>
                                        <span class="insight-value"><?php
                                        $bathroomDemand = 0;
                                        if (isset($citiesAnalysis[$bh['city']]['amenities'])) {
                                            $bathroomDemand = (int) ($citiesAnalysis[$bh['city']]['amenities']['bathroom_pct'] ?? 0);
                                        }
                                        echo $bathroomDemand;
                                        ?>%</span>
                                    </div>
                                    <div class="insight-row">
                                        <span class="insight-label">Kitchen Demand:</span>
                                        <span class="insight-value"><?php
                                        $kitchenDemand = 0;
                                        if (isset($citiesAnalysis[$bh['city']]['amenities'])) {
                                            $kitchenDemand = (int) ($citiesAnalysis[$bh['city']]['amenities']['kitchen_pct'] ?? 0);
                                        }
                                        echo $kitchenDemand;
                                        ?>%</span>
                                    </div>
                                    <div class="insight-row">
                                        <span class="insight-label">Parking Demand:</span>
                                        <span class="insight-value"><?php
                                        $parkingDemand = 0;
                                        if (isset($citiesAnalysis[$bh['city']]['amenities'])) {
                                            $parkingDemand = (int) ($citiesAnalysis[$bh['city']]['amenities']['parking_pct'] ?? 0);
                                        }
                                        echo $parkingDemand;
                                        ?>%</span>
                                    </div>
                                </div>

                                <!-- ACTION BUTTONS -->
                                <div class="action-buttons">
                                    <a href="edit_room.php?id=<?php echo $room['room_id']; ?>" class="btn-action btn-edit">
                                        <i class="fas fa-edit"></i> Edit Room
                                    </a>
                                    <button class="btn-action btn-copy"
                                        onclick="copyToClipboard('₱<?php echo number_format($recommendedPrice); ?>')">
                                        <i class="fas fa-copy"></i> Copy Price
                                    </button>
                                </div>

                            <?php endif; ?>
                        </div>
                    <?php endforeach; ?>

                <?php endif; ?>
            <?php endforeach; ?>

        <?php endif; ?>

    </div>

    <script src="https://cdnjs.cloudflare.com/ajax/libs/bootstrap/5.3.3/js/bootstrap.bundle.min.js"></script>
    <script>
        function copyToClipboard(text) {
            navigator.clipboard.writeText(text).then(function () {
                alert('Price copied: ' + text);
            }, function (err) {
                alert('Failed to copy price');
            });
        }
    </script>

</body>

</html>
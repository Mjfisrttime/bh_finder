<?php
/**
 * ==========================================================
 * BH FINDER - Owner: Rooms List View (REDESIGNED)
 * ==========================================================
 * MVC Pattern - View
 * Displays list of rooms for a boarding house
 * Matching the existing dashboard design style
 * ----------------------------------------------------------
 * File: includes/owner_rooms_list_view.php
 */
?>

<!DOCTYPE html>
<html lang="en">

<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Rooms - BH FINDER</title>
    <link href="https://cdn.jsdelivr.net/npm/bootstrap@5.3.3/dist/css/bootstrap.min.css" rel="stylesheet">
    <link rel="stylesheet" href="https://cdn.jsdelivr.net/npm/bootstrap-icons@1.11.0/font/bootstrap-icons.css">
    <style>
        @import url('https://fonts.googleapis.com/css2?family=Inter:wght@400;500;600;700;800&display=swap');

        * {
            margin: 0;
            padding: 0;
            box-sizing: border-box;
        }

        :root {
            --primary: #667eea;
            --secondary: #764ba2;
            --success: #10b981;
            --warning: #f59e0b;
            --danger: #ef4444;
            --dark: #2d3748;
            --light-bg: #f7fafc;
        }

        body {
            background: linear-gradient(135deg, #667eea15 0%, #764ba215 100%);
            font-family: 'Inter', sans-serif;
            color: var(--dark);
            min-height: 100vh;
        }

        /* ========== SIDEBAR (Matching Your Design) ========== */
        .sidebar {
            background: linear-gradient(180deg, #667eea 0%, #764ba2 100%);
            color: white;
            min-height: 100vh;
            padding: 0;
            position: fixed;
            left: 0;
            top: 0;
            width: 240px;
            z-index: 1000;
            box-shadow: 4px 0 20px rgba(0, 0, 0, 0.1);
        }

        .sidebar-brand {
            padding: 25px 20px;
            font-weight: 800;
            font-size: 1.4rem;
            display: flex;
            align-items: center;
            gap: 12px;
            border-bottom: 1px solid rgba(255, 255, 255, 0.15);
        }

        .sidebar-brand i {
            font-size: 1.8rem;
        }

        .sidebar-nav {
            list-style: none;
            padding: 15px 10px;
        }

        .sidebar-nav li {
            margin-bottom: 5px;
        }

        .sidebar-nav a {
            display: flex;
            align-items: center;
            gap: 12px;
            padding: 12px 15px;
            color: rgba(255, 255, 255, 0.85);
            text-decoration: none;
            border-radius: 10px;
            transition: all 0.3s ease;
            font-weight: 500;
            font-size: 0.95rem;
        }

        .sidebar-nav a i {
            font-size: 1.1rem;
            width: 22px;
        }

        .sidebar-nav a:hover,
        .sidebar-nav a.active {
            background: rgba(255, 255, 255, 0.2);
            color: white;
            transform: translateX(3px);
        }

        /* ========== MAIN CONTENT ========== */
        .main-content {
            margin-left: 240px;
            padding: 30px;
            animation: fadeIn 0.5s ease;
        }

        /* ========== TOP BAR ========== */
        .top-bar {
            background: white;
            padding: 25px 30px;
            border-radius: 15px;
            margin-bottom: 25px;
            box-shadow: 0 2px 15px rgba(0, 0, 0, 0.08);
            display: flex;
            justify-content: space-between;
            align-items: center;
        }

        .top-bar h2 {
            margin: 0;
            color: var(--primary);
            font-weight: 700;
            font-size: 1.6rem;
            display: flex;
            align-items: center;
            gap: 12px;
        }

        .btn-add-new {
            background: #10b981;
            color: white;
            padding: 12px 24px;
            border-radius: 10px;
            font-size: 0.95rem;
            font-weight: 600;
            text-decoration: none;
            border: none;
            display: inline-flex;
            align-items: center;
            gap: 8px;
            transition: all 0.3s ease;
            box-shadow: 0 4px 12px rgba(16, 185, 129, 0.3);
        }

        .btn-add-new:hover {
            background: #059669;
            transform: translateY(-2px);
            box-shadow: 0 6px 20px rgba(16, 185, 129, 0.4);
            color: white;
        }

        /* ========== ALERTS ========== */
        .alert {
            border-radius: 12px;
            border: none;
            padding: 16px 20px;
            margin-bottom: 20px;
            font-weight: 500;
        }

        .alert-success {
            background: linear-gradient(135deg, #d1fae5 0%, #a7f3d0 100%);
            color: #065f46;
        }

        .alert-danger {
            background: linear-gradient(135deg, #fee2e2 0%, #fecaca 100%);
            color: #991b1b;
        }

        /* ========== ROOM CARDS ========== */
        .room-card {
            background: white;
            padding: 0;
            border-radius: 15px;
            box-shadow: 0 2px 15px rgba(0, 0, 0, 0.08);
            margin-bottom: 20px;
            transition: all 0.3s ease;
            overflow: hidden;
            display: grid;
            grid-template-columns: 350px 1fr;
            gap: 0;
        }

        .room-card:hover {
            transform: translateY(-5px);
            box-shadow: 0 8px 30px rgba(0, 0, 0, 0.12);
        }

        /* Left Box - Image */
        .room-card-image-container {
            position: relative;
            overflow: hidden;
            background: linear-gradient(135deg, #e2e8f0 0%, #cbd5e1 100%);
        }

        .room-card-image {
            width: 100%;
            height: 100%;
            min-height: 350px;
            object-fit: cover;
            transition: transform 0.4s ease;
        }

        .room-card:hover .room-card-image {
            transform: scale(1.08);
        }

        .room-card-placeholder {
            background: linear-gradient(135deg, #e2e8f0 0%, #cbd5e1 100%);
            height: 100%;
            min-height: 350px;
            display: flex;
            flex-direction: column;
            align-items: center;
            justify-content: center;
            gap: 10px;
        }

        .room-card-placeholder i {
            font-size: 4rem;
            color: #94a3b8;
        }

        .room-card-placeholder span {
            color: #64748b;
            font-size: 0.9rem;
            font-weight: 500;
        }

        /* Right Box - Info */
        .room-card-body {
            padding: 25px;
            display: flex;
            flex-direction: column;
            justify-content: space-between;
        }

        .room-header {
            display: flex;
            justify-content: space-between;
            align-items: flex-start;
            margin-bottom: 20px;
            padding-bottom: 15px;
            border-bottom: 2px solid #f1f5f9;
        }

        .room-header h5 {
            color: var(--dark);
            margin: 0 0 8px 0;
            font-weight: 700;
            font-size: 1.3rem;
            display: flex;
            align-items: center;
            gap: 10px;
        }

        .room-count-badge {
            background: linear-gradient(135deg, #667eea 0%, #764ba2 100%);
            color: white;
            padding: 6px 14px;
            border-radius: 20px;
            font-size: 0.8rem;
            font-weight: 600;
            display: flex;
            align-items: center;
            gap: 6px;
        }

        .status-badge {
            display: inline-block;
            padding: 8px 16px;
            border-radius: 20px;
            font-size: 0.8rem;
            font-weight: 700;
            text-transform: uppercase;
            letter-spacing: 0.5px;
        }

        .status-available {
            background: linear-gradient(135deg, #10b981 0%, #059669 100%);
            color: white;
        }

        .status-occupied {
            background: linear-gradient(135deg, #ef4444 0%, #dc2626 100%);
            color: white;
        }

        /* Info Items */
        .info-grid {
            display: grid;
            grid-template-columns: 1fr 1fr;
            gap: 12px;
            margin-bottom: 18px;
        }

        .info-item {
            display: flex;
            align-items: center;
            gap: 10px;
            padding: 12px 15px;
            background: #f8fafc;
            border-radius: 10px;
            border-left: 3px solid var(--primary);
        }

        .info-item i {
            font-size: 1.3rem;
            color: var(--primary);
        }

        .info-item .text {
            flex: 1;
        }

        .info-item .label {
            color: #64748b;
            font-size: 0.8rem;
            font-weight: 500;
            display: block;
        }

        .info-item .value {
            color: var(--dark);
            font-size: 1rem;
            font-weight: 700;
            display: block;
        }

        /* Amenities */
        .amenities-section {
            margin-bottom: 18px;
        }

        .amenities-title {
            font-size: 0.85rem;
            font-weight: 700;
            color: #64748b;
            margin-bottom: 10px;
            text-transform: uppercase;
            letter-spacing: 0.5px;
        }

        .amenity-badges {
            display: flex;
            flex-wrap: wrap;
            gap: 8px;
        }

        .amenity-badge {
            display: inline-flex;
            align-items: center;
            gap: 6px;
            background: linear-gradient(135deg, #e0f2fe 0%, #bae6fd 100%);
            color: #075985;
            padding: 6px 12px;
            border-radius: 15px;
            font-size: 0.8rem;
            font-weight: 600;
        }

        .amenity-badge i {
            font-size: 0.9rem;
        }

        /* Description */
        .description-box {
            background: linear-gradient(135deg, #fef3c7 0%, #fde68a 100%);
            padding: 12px 15px;
            border-radius: 10px;
            margin-bottom: 18px;
            border-left: 3px solid var(--warning);
        }

        .description-box strong {
            color: #78350f;
            font-size: 0.8rem;
            text-transform: uppercase;
            letter-spacing: 0.5px;
            display: block;
            margin-bottom: 6px;
        }

        .description-box p {
            color: #92400e;
            margin: 0;
            font-size: 0.9rem;
            line-height: 1.5;
        }

        /* Action Buttons (Matching Dashboard Style) */
        .action-buttons {
            display: grid;
            grid-template-columns: 2fr 1fr 1fr;
            gap: 10px;
        }

        .btn-action {
            padding: 12px 20px;
            border-radius: 10px;
            font-size: 0.9rem;
            font-weight: 600;
            text-decoration: none;
            text-align: center;
            cursor: pointer;
            border: none;
            display: flex;
            align-items: center;
            justify-content: center;
            gap: 8px;
            transition: all 0.3s ease;
        }

        .btn-rooms {
            background: linear-gradient(90deg, #667eea 0%, #764ba2 100%);
            color: white;
        }

        .btn-rooms:hover {
            background: linear-gradient(90deg, #5568d3 0%, #6a3f92 100%);
            transform: translateY(-2px);
            box-shadow: 0 4px 12px rgba(102, 126, 234, 0.3);
            color: white;
        }

        .btn-edit {
            background: linear-gradient(90deg, #f59e0b 0%, #d97706 100%);
            color: white;
        }

        .btn-edit:hover {
            background: linear-gradient(90deg, #d97706 0%, #b45309 100%);
            transform: translateY(-2px);
            box-shadow: 0 4px 12px rgba(245, 158, 11, 0.3);
            color: white;
        }

        .btn-delete {
            background: linear-gradient(90deg, #ef4444 0%, #dc2626 100%);
            color: white;
        }

        .btn-delete:hover {
            background: linear-gradient(90deg, #dc2626 0%, #b91c1c 100%);
            transform: translateY(-2px);
            box-shadow: 0 4px 12px rgba(239, 68, 68, 0.3);
            color: white;
        }

        /* No Data State */
        .no-data {
            text-align: center;
            padding: 60px 40px;
            background: white;
            border-radius: 15px;
            box-shadow: 0 2px 15px rgba(0, 0, 0, 0.08);
        }

        .no-data i {
            font-size: 4rem;
            color: #cbd5e1;
            margin-bottom: 20px;
        }

        .no-data h3 {
            color: var(--dark);
            font-weight: 700;
            margin-bottom: 10px;
        }

        .no-data p {
            color: #64748b;
            margin-bottom: 25px;
        }

        /* Back Button */
        .back-section {
            margin-top: 30px;
        }

        .btn-back {
            padding: 12px 24px;
            border-radius: 10px;
            font-weight: 600;
            border: 2px solid #e2e8f0;
            color: #64748b;
            background: white;
            text-decoration: none;
            display: inline-flex;
            align-items: center;
            gap: 10px;
            transition: all 0.3s ease;
        }

        .btn-back:hover {
            border-color: var(--primary);
            color: var(--primary);
            transform: translateX(-5px);
        }

        /* Animations */
        @keyframes fadeIn {
            from {
                opacity: 0;
            }

            to {
                opacity: 1;
            }
        }

        @keyframes fadeInUp {
            from {
                opacity: 0;
                transform: translateY(20px);
            }

            to {
                opacity: 1;
                transform: translateY(0);
            }
        }

        /* Responsive */
        @media (max-width: 1200px) {
            .room-card {
                grid-template-columns: 300px 1fr;
            }
        }

        @media (max-width: 992px) {
            .room-card {
                grid-template-columns: 1fr;
            }

            .room-card-image,
            .room-card-placeholder {
                min-height: 280px;
            }

            .action-buttons {
                grid-template-columns: 1fr;
            }
        }

        @media (max-width: 768px) {
            .sidebar {
                width: 100%;
                min-height: auto;
                position: relative;
            }

            .main-content {
                margin-left: 0;
                padding: 20px;
            }

            .top-bar {
                flex-direction: column;
                gap: 15px;
            }

            .info-grid {
                grid-template-columns: 1fr;
            }
        }
    </style>
</head>

<body>

    <!-- SIDEBAR -->
    <div class="sidebar">
        <div class="sidebar-brand">
            <i class="bi bi-house-heart-fill"></i>
            <span>BH FINDER</span>
        </div>
        <ul class="sidebar-nav">
            <li><a href="dashboard.php"><i class="bi bi-speedometer2"></i> Dashboard</a></li>
            <li><a href="boarding_houses.php" class="active"><i class="bi bi-building"></i> My BH</a></li>
            <li><a href="pricing_insights.php"><i class="bi bi-graph-up"></i> Pricing</a></li>
            <li><a href="../index.php"><i class="bi bi-globe2"></i> Public Site</a></li>
            <li><a href="../auth/logout.php"><i class="bi bi-box-arrow-right"></i> Logout</a></li>
        </ul>
    </div>

    <!-- MAIN CONTENT -->
    <div class="main-content">
        <!-- TOP BAR -->
        <div class="top-bar">
            <h2>
                <i class="bi bi-door-open-fill"></i>
                <?php echo htmlspecialchars($bhName); ?>
            </h2>
            <a href="add_room.php?bh_id=<?php echo $bhId; ?>" class="btn-add-new">
                <i class="bi bi-plus-circle-fill"></i> Add New
            </a>
        </div>

        <!-- SUCCESS MESSAGE -->
        <?php if (isset($_SESSION['success_message'])): ?>
            <div class="alert alert-success alert-dismissible fade show" role="alert">
                <i class="bi bi-check-circle-fill"></i> <?php echo htmlspecialchars($_SESSION['success_message']); ?>
                <button type="button" class="btn-close" data-bs-dismiss="alert"></button>
            </div>
            <?php unset($_SESSION['success_message']); ?>
        <?php endif; ?>

        <!-- ERROR MESSAGE -->
        <?php if (isset($error)): ?>
            <div class="alert alert-danger alert-dismissible fade show" role="alert">
                <i class="bi bi-exclamation-circle-fill"></i> <?php echo htmlspecialchars($error); ?>
                <button type="button" class="btn-close" data-bs-dismiss="alert"></button>
            </div>
        <?php endif; ?>

        <!-- ROOMS LIST -->
        <?php if (empty($rooms)): ?>
            <div class="no-data">
                <i class="bi bi-door-closed"></i>
                <h3>No Rooms Yet</h3>
                <p>You haven't added any rooms to this boarding house yet.</p>
                <a href="add_room.php?bh_id=<?php echo $bhId; ?>" class="btn-add-new">
                    <i class="bi bi-plus-circle-fill"></i> Add First Room
                </a>
            </div>
        <?php else: ?>
            <?php foreach ($rooms as $room): ?>
                <div class="room-card">
                    <!-- LEFT BOX - Image -->
                    <div class="room-card-image-container">
                        <?php if (!empty($room['photo_filename'])): ?>
                            <img src="uploads/rooms/<?php echo htmlspecialchars($room['photo_filename']); ?>"
                                alt="Room <?php echo htmlspecialchars($room['room_number']); ?>" class="room-card-image">
                        <?php else: ?>
                            <div class="room-card-placeholder">
                                <i class="bi bi-image"></i>
                                <span>No Photo Available</span>
                            </div>
                        <?php endif; ?>
                    </div>

                    <!-- RIGHT BOX - Info -->
                    <div class="room-card-body">
                        <div>
                            <!-- Header -->
                            <div class="room-header">
                                <div>
                                    <h5>
                                        <i class="bi bi-door-closed-fill"></i>
                                        Room #<?php echo htmlspecialchars($room['room_number']); ?>
                                    </h5>
                                    <span
                                        class="status-badge <?php echo $room['status'] === 'available' ? 'status-available' : 'status-occupied'; ?>">
                                        <?php echo $room['status'] === 'available' ? '✓ Available' : '✕ Occupied'; ?>
                                    </span>
                                </div>
                            </div>

                            <!-- Info Grid -->
                            <div class="info-grid">
                                <div class="info-item">
                                    <i class="bi bi-cash-coin"></i>
                                    <div class="text">
                                        <span class="label">Monthly Rent</span>
                                        <span class="value">₱<?php echo number_format($room['price']); ?></span>
                                    </div>
                                </div>
                                <div class="info-item">
                                    <i class="bi bi-people-fill"></i>
                                    <div class="text">
                                        <span class="label">Capacity</span>
                                        <span class="value"><?php echo $room['capacity']; ?>
                                            <?php echo $room['capacity'] === 1 ? 'Person' : 'People'; ?></span>
                                    </div>
                                </div>
                            </div>

                            <!-- Amenities -->
                            <div class="amenities-section">
                                <div class="amenities-title">
                                    <i class="bi bi-stars"></i> Amenities
                                </div>
                                <div class="amenity-badges">
                                    <?php
                                    $amenities = [
                                        'has_wifi' => ['WiFi', 'wifi'],
                                        'has_ac' => ['AC', 'snow'],
                                        'has_bathroom' => ['Bathroom', 'droplet-fill'],
                                        'has_kitchen' => ['Kitchen', 'egg-fried'],
                                        'has_parking' => ['Parking', 'car-front-fill']
                                    ];

                                    $hasAmenities = false;
                                    foreach ($amenities as $key => $data):
                                        if ($room[$key]):
                                            $hasAmenities = true;
                                            ?>
                                            <span class="amenity-badge">
                                                <i class="bi bi-<?php echo $data[1]; ?>"></i>
                                                <?php echo $data[0]; ?>
                                            </span>
                                        <?php
                                        endif;
                                    endforeach;

                                    if (!$hasAmenities):
                                        ?>
                                        <span style="color: #94a3b8; font-style: italic;">No amenities</span>
                                    <?php endif; ?>
                                </div>
                            </div>

                            <!-- Description -->
                            <?php if (!empty($room['description'])): ?>
                                <div class="description-box">
                                    <strong><i class="bi bi-info-circle-fill"></i> Description</strong>
                                    <p><?php echo htmlspecialchars($room['description']); ?></p>
                                </div>
                            <?php endif; ?>
                        </div>

                        <!-- Action Buttons (Dashboard Style) -->
                        <div class="action-buttons">
                            <!--<a href="view_room.php?id=<?php echo $room['id']; ?>" class="btn-action btn-rooms">
                                <i class="bi bi-eye-fill"></i> View Details
                            </a>-->
                            <a href="edit_room.php?id=<?php echo $room['id']; ?>" class="btn-action btn-edit">
                                <i class="bi bi-pencil-fill"></i> Edit
                            </a>
                            <form action="delete_room.php" method="POST" style="display:inline;"
                                onsubmit="return confirm('Delete this room?');">
                                <input type="hidden" name="id" value="<?php echo $room['id']; ?>">
                                <?php echo csrfField(); ?>
                                <button type="submit" class="btn-action btn-delete">
                                    <i class="bi bi-trash-fill"></i> Delete
                                </button>
                            </form>
                        </div>
                    </div>
                </div>
            <?php endforeach; ?>
        <?php endif; ?>

        <!-- Back Button -->
        <div class="back-section">
            <a href="boarding_houses.php" class="btn-back">
                <i class="bi bi-arrow-left"></i> Back to My Boarding Houses
            </a>
        </div>
    </div>

    <script src="https://cdn.jsdelivr.net/npm/bootstrap@5.3.3/dist/js/bootstrap.bundle.min.js"></script>
</body>

</html>
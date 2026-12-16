<?php
/**
 * ==========================================================
 * BH FINDER - Owner: Boarding House Form View
 * ==========================================================
 * MVC Pattern - View
 * Reusable form for adding and editing boarding houses
 * NOW INCLUDES: Location Picker with Leaflet + OpenStreetMap
 * NO API KEY NEEDED - 100% FREE!
 * ----------------------------------------------------------
 * File: includes/owner_bh_form_view.php
 */
?>

<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title><?php echo htmlspecialchars($page_title); ?> - BH FINDER</title>
    <link href="https://cdn.jsdelivr.net/npm/bootstrap@5.3.3/dist/css/bootstrap.min.css" rel="stylesheet">
    <link rel="stylesheet" href="https://cdn.jsdelivr.net/npm/bootstrap-icons@1.11.0/font/bootstrap-icons.css">
    <style>
        :root {
            --primary: #667eea;
            --secondary: #764ba2;
        }

        body {
            background-color: #f8f9fa;
            font-family: 'Segoe UI', sans-serif;
        }

        .sidebar {
            background: linear-gradient(135deg, var(--primary) 0%, var(--secondary) 100%);
            color: white;
            min-height: 100vh;
            padding: 30px 0;
            position: fixed;
            left: 0;
            top: 0;
            width: 250px;
        }

        .sidebar-brand {
            padding: 0 20px;
            margin-bottom: 30px;
            font-weight: 700;
            font-size: 1.4rem;
        }

        .sidebar-nav {
            list-style: none;
            padding: 0 15px;
        }

        .sidebar-nav li {
            margin-bottom: 10px;
        }

        .sidebar-nav a {
            display: block;
            padding: 12px 15px;
            color: rgba(255, 255, 255, 0.9);
            text-decoration: none;
            border-radius: 8px;
            transition: all 0.3s ease;
        }

        .sidebar-nav a:hover,
        .sidebar-nav a.active {
            background: rgba(255, 255, 255, 0.2);
            color: white;
        }

        .main-content {
            margin-left: 250px;
            padding: 30px;
        }

        .form-container {
            background: white;
            padding: 30px;
            border-radius: 10px;
            box-shadow: 0 2px 10px rgba(0, 0, 0, 0.05);
            max-width: 900px;
            margin: 0 auto;
        }

        .form-container h2 {
            color: var(--primary);
            font-weight: 700;
            margin-bottom: 30px;
        }

        .form-group {
            margin-bottom: 20px;
        }

        .form-label {
            font-weight: 600;
            color: #343a40;
            margin-bottom: 8px;
            display: block;
        }

        .form-control, .form-select {
            border-radius: 6px;
            border: 2px solid #e9ecef;
            padding: 10px 15px;
            font-size: 1rem;
            transition: all 0.3s ease;
        }

        .form-control:focus, .form-select:focus {
            border-color: var(--primary);
            box-shadow: 0 0 0 0.2rem rgba(102, 126, 234, 0.25);
        }

        .form-control.is-invalid {
            border-color: #dc3545;
        }

        .form-text {
            color: #6c757d;
            font-size: 0.9rem;
        }

        .btn-group-custom {
            display: flex;
            gap: 10px;
            margin-top: 30px;
        }

        .btn-submit {
            background: linear-gradient(135deg, var(--primary) 0%, var(--secondary) 100%);
            color: white;
            padding: 12px 30px;
            border: none;
            border-radius: 6px;
            font-weight: 600;
            cursor: pointer;
            transition: transform 0.3s ease;
            flex: 1;
        }

        .btn-submit:hover {
            transform: scale(1.05);
            color: white;
        }

        .btn-cancel {
            background: #6c757d;
            color: white;
            padding: 12px 30px;
            border: none;
            border-radius: 6px;
            font-weight: 600;
            cursor: pointer;
            text-decoration: none;
            transition: all 0.3s ease;
            flex: 1;
            text-align: center;
        }

        .btn-cancel:hover {
            background: #5a6268;
            color: white;
        }

        .alert {
            margin-bottom: 20px;
        }

        .required::after {
            content: " *";
            color: #dc3545;
        }

        /* Location Picker Styles */
        .location-picker-section {
            margin-top: 30px;
            padding: 25px;
            background: #f8f9fa;
            border-radius: 12px;
            border-left: 4px solid var(--primary);
        }

        .location-picker-section h4 {
            color: var(--primary);
            font-weight: 700;
            margin-bottom: 20px;
        }

        .location-buttons {
            display: flex;
            gap: 10px;
            margin-bottom: 20px;
        }

        .btn-location {
            padding: 10px 15px;
            border: 2px solid var(--primary);
            background: white;
            color: var(--primary);
            border-radius: 6px;
            font-weight: 600;
            cursor: pointer;
            transition: all 0.3s ease;
            flex: 1;
        }

        .btn-location:hover {
            background: var(--primary);
            color: white;
        }

        .btn-location.active {
            background: var(--primary);
            color: white;
        }

        #location_map {
            width: 100%;
            height: 400px;
            border-radius: 8px;
            margin-bottom: 20px;
            border: 2px solid #e9ecef;
        }

        .coordinates-info {
            background: white;
            padding: 15px;
            border-radius: 8px;
            margin-bottom: 20px;
            border: 1px solid #e9ecef;
        }

        .coordinates-info p {
            margin: 5px 0;
            font-size: 0.95rem;
        }

        .coord-label {
            font-weight: 600;
            color: #343a40;
        }

        .coord-value {
            color: var(--primary);
            font-family: 'Courier New', monospace;
        }

        /* Leaflet specific styles */
        .leaflet-container {
            background: #f0f0f0;
            font-family: 'Segoe UI', Tahoma, Geneva, Verdana, sans-serif;
        }

        .leaflet-control-attribution {
            font-size: 0.75rem;
        }

        @media (max-width: 768px) {
            .sidebar {
                width: 100%;
                min-height: auto;
                padding: 15px 0;
            }

            .main-content {
                margin-left: 0;
                padding: 15px;
            }

            .form-container {
                padding: 20px;
                max-width: 100%;
            }

            .btn-group-custom {
                flex-direction: column;
            }

            #location_map {
                height: 300px;
            }

            .location-buttons {
                flex-direction: column;
            }
        }
    </style>
</head>
<body>

    <!-- SIDEBAR -->
    <div class="sidebar">
        <div class="sidebar-brand">
            <i class="bi bi-house-heart"></i> BH FINDER
        </div>
        <ul class="sidebar-nav">
            <li><a href="dashboard.php"><i class="bi bi-speedometer2"></i> Dashboard</a></li>
            <li><a href="boarding_houses.php"><i class="bi bi-building"></i> My Boarding Houses</a></li>
            <li><a href="../index.php"><i class="bi bi-house"></i> View Public Site</a></li>
            <li><a href="../auth/logout.php"><i class="bi bi-box-arrow-right"></i> Logout</a></li>
        </ul>
    </div>

    <!-- MAIN CONTENT -->
    <div class="main-content">
        <div class="form-container">
            <h2><?php echo htmlspecialchars($page_title); ?></h2>

            <!-- Error Messages -->
            <?php if (!empty($errors)): ?>
                <div class="alert alert-danger alert-dismissible fade show" role="alert">
                    <i class="bi bi-exclamation-circle"></i> <strong>Please fix the following errors:</strong>
                    <ul class="mb-0 mt-2">
                        <?php foreach ($errors as $error): ?>
                            <li><?php echo htmlspecialchars($error); ?></li>
                        <?php endforeach; ?>
                    </ul>
                    <button type="button" class="btn-close" data-bs-dismiss="alert"></button>
                </div>
            <?php endif; ?>

            <!-- Form -->
            <form method="POST" action="">
                <!-- Boarding House Name -->
                <div class="form-group">
                    <label class="form-label required">Boarding House Name</label>
                    <input type="text" class="form-control" name="name" 
                           value="<?php echo htmlspecialchars($form_data['name'] ?? ''); ?>" 
                           required placeholder="e.g., Sunny Boarding House">
                </div>

                <!-- Address -->
                <div class="form-group">
                    <label class="form-label required">Address</label>
                    <input type="text" class="form-control" name="address" 
                           value="<?php echo htmlspecialchars($form_data['address'] ?? ''); ?>" 
                           required placeholder="e.g., 123 Main Street">
                </div>

                <!-- City -->
                <div class="form-group">
                    <label class="form-label required">City</label>
                    <select class="form-select" name="city" required>
                        <option value="">Select City</option>
                        <option value="Tandag City" <?php echo ($form_data['city'] ?? '') === 'Tandag City' ? 'selected' : ''; ?>>Tandag City</option>
                        <option value="San Miguel" <?php echo ($form_data['city'] ?? '') === 'San Miguel' ? 'selected' : ''; ?>>San Miguel</option>
                        <option value="Other" <?php echo ($form_data['city'] ?? '') === 'Other' ? 'selected' : ''; ?>>Other</option>
                    </select>
                </div>

                <!-- Barangay -->
                <div class="form-group">
                    <label class="form-label">Barangay</label>
                    <input type="text" class="form-control" name="barangay" 
                           value="<?php echo htmlspecialchars($form_data['barangay'] ?? ''); ?>" 
                           placeholder="e.g., Poblacion">
                    <small class="form-text">Optional</small>
                </div>

                <!-- Contact Number -->
                <div class="form-group">
                    <label class="form-label required">Contact Number</label>
                    <input type="tel" class="form-control" name="contact_number" 
                           value="<?php echo htmlspecialchars($form_data['contact_number'] ?? ''); ?>" 
                           required placeholder="e.g., 09123456789">
                </div>

                <!-- Description -->
                <div class="form-group">
                    <label class="form-label">Description</label>
                    <textarea class="form-control" name="description" rows="4" 
                              placeholder="Describe your boarding house..."><?php echo htmlspecialchars($form_data['description'] ?? ''); ?></textarea>
                    <small class="form-text">Optional</small>
                </div>

                <!-- LOCATION PICKER SECTION - LEAFLET VERSION -->
                <?php include '../views/partials/location_picker.php'; ?>

                <!-- Buttons -->
                <div class="btn-group-custom">
                    <button type="submit" class="btn-submit">
                        <i class="bi bi-check-circle"></i> 
                        <?php echo isset($is_edit) && $is_edit ? 'Update Boarding House' : 'Add Boarding House'; ?>
                    </button>
                    <a href="boarding_houses.php" class="btn-cancel">
                        <i class="bi bi-x-circle"></i> Cancel
                    </a>
                </div>
            </form>
        </div>
    </div>

    <!-- SCRIPTS -->
    <script src="https://cdn.jsdelivr.net/npm/bootstrap@5.3.3/dist/js/bootstrap.bundle.min.js"></script>
    <!-- Leaflet JS (NO API KEY NEEDED!) -->
    <script src="../js/map-location-picker.js"></script>
</body>
</html>
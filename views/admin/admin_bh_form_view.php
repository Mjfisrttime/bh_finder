<!-- includes/admin_bh_form_view.php -->
<!-- USED BY BOTH add_boarding_house.php AND edit_boarding_house.php -->
<!-- LEAFLET VERSION - NO API KEY NEEDED! -->
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title><?php echo $page_title ?? 'Boarding House Form'; ?></title>
    
    <link href="https://cdn.jsdelivr.net/npm/bootstrap@5.3.0/dist/css/bootstrap.min.css" rel="stylesheet">
    <link rel="stylesheet" href="https://cdn.jsdelivr.net/npm/bootstrap-icons@1.10.0/font/bootstrap-icons.css">
    
    <style>
        :root {
            --primary: #667eea;
            --secondary: #764ba2;
        }
        
        body {
            background-color: #f8f9fa;
        }
        
        .navbar {
            background: linear-gradient(135deg, var(--primary) 0%, var(--secondary) 100%);
        }
        
        .sidebar {
            background: white;
            min-height: 100vh;
            padding: 20px;
            box-shadow: 2px 0 5px rgba(0,0,0,0.1);
        }
        
        .nav-link {
            color: #333;
            padding: 12px 15px;
            margin-bottom: 10px;
            border-radius: 5px;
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
        
        .form-container {
            background: white;
            border-radius: 10px;
            padding: 30px;
            box-shadow: 0 2px 10px rgba(0,0,0,0.1);
            max-width: 800px;
        }
        
        .form-title {
            color: var(--primary);
            font-weight: bold;
            margin-bottom: 25px;
            font-size: 1.5rem;
        }
        
        .form-group {
            margin-bottom: 20px;
        }
        
        .form-label {
            font-weight: 600;
            color: #333;
            margin-bottom: 8px;
        }
        
        .form-control, .form-select {
            border: 1px solid #ddd;
            padding: 10px 12px;
            border-radius: 5px;
            transition: all 0.3s ease;
        }
        
        .form-control:focus, .form-select:focus {
            border-color: var(--primary);
            box-shadow: 0 0 0 0.2rem rgba(102, 126, 234, 0.25);
        }
        
        .form-buttons {
            display: flex;
            gap: 10px;
            margin-top: 25px;
        }
        
        .btn-submit {
            background: linear-gradient(135deg, var(--primary) 0%, var(--secondary) 100%);
            color: white;
            border: none;
            padding: 10px 30px;
            border-radius: 5px;
            font-weight: 600;
            cursor: pointer;
            transition: all 0.3s ease;
            flex: 1;
        }
        
        .btn-submit:hover {
            transform: translateY(-2px);
            box-shadow: 0 5px 15px rgba(102, 126, 234, 0.4);
            color: white;
        }
        
        .btn-cancel {
            background-color: #6c757d;
            color: white;
            border: none;
            padding: 10px 30px;
            border-radius: 5px;
            font-weight: 600;
            cursor: pointer;
            text-decoration: none;
            transition: all 0.3s ease;
            flex: 1;
            text-align: center;
        }
        
        .btn-cancel:hover {
            background-color: #5a6268;
            color: white;
        }
        
        .error-alert {
            background-color: #f8d7da;
            border: 1px solid #f5c6cb;
            color: #721c24;
            padding: 15px;
            border-radius: 5px;
            margin-bottom: 20px;
        }
        
        .error-alert ul {
            margin: 0;
            padding-left: 20px;
        }
        
        .required {
            color: #dc3545;
        }

        /* Location Picker Styles */
        .location-picker-section {
            margin-top: 30px;
            padding: 25px;
            background: #f8f9fa;
            border-radius: 12px;
            border-left: 5px solid var(--primary);
        }

        .location-picker-section h4 {
            color: var(--primary);
            font-weight: 700;
            margin-bottom: 20px;
        }

        #location_map {
            width: 100%;
            height: 400px;
            border-radius: 8px;
            border: 2px solid #e9ecef;
            margin: 20px 0;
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
            .form-container {
                max-width: 100%;
                padding: 20px;
            }

            #location_map {
                height: 300px;
            }

            .form-buttons {
                flex-direction: column;
            }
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
            <nav class="nav flex-column">
                <a class="nav-link" href="dashboard.php">
                    <i class="bi bi-speedometer2"></i> Dashboard
                </a>
                <a class="nav-link active" href="boarding_houses.php">
                    <i class="bi bi-building"></i> Boarding Houses
                </a>
                <a class="nav-link" href="rooms.php">
                    <i class="bi bi-door-open"></i> Rooms
                </a>
            </nav>
        </div>
        
        <!-- MAIN CONTENT -->
        <div class="col-md-9 col-lg-10 main-content">
            
            <div class="form-container">
                <h2 class="form-title">
                    <?php echo ($is_edit ?? false) ? '✏️ Edit Boarding House' : '➕ Add New Boarding House'; ?>
                </h2>
                
                <!-- ERRORS -->
                <?php if (!empty($errors)): ?>
                    <div class="error-alert">
                        <strong>Please fix the following errors:</strong>
                        <ul>
                            <?php foreach ($errors as $error): ?>
                                <li><?php echo htmlspecialchars($error); ?></li>
                            <?php endforeach; ?>
                        </ul>
                    </div>
                <?php endif; ?>
                
                <!-- FORM -->
                <form method="POST" action="">
                    
                    <!-- Owner Selection -->
                    <div class="form-group">
                        <label for="owner_id" class="form-label">
                            Owner <span class="required">*</span>
                        </label>
                        <select class="form-select" id="owner_id" name="owner_id" required>
                            <option value="">-- Select Owner --</option>
                            <?php foreach ($owners as $owner): ?>
                                <option value="<?php echo $owner['id']; ?>" 
                                    <?php echo ($form_data['owner_id'] ?? '') == $owner['id'] ? 'selected' : ''; ?>>
                                    <?php echo htmlspecialchars($owner['full_name']); ?>
                                </option>
                            <?php endforeach; ?>
                        </select>
                    </div>
                    
                    <!-- Name -->
                    <div class="form-group">
                        <label for="name" class="form-label">
                            Boarding House Name <span class="required">*</span>
                        </label>
                        <input type="text" class="form-control" id="name" name="name" 
                            value="<?php echo htmlspecialchars($form_data['name'] ?? ''); ?>" required>
                    </div>
                    
                    <!-- City and Barangay -->
                    <div class="row">
                        <div class="col-md-6">
                            <div class="form-group">
                                <label for="city" class="form-label">
                                    City <span class="required">*</span>
                                </label>
                                <input type="text" class="form-control" id="city" name="city" 
                                    value="<?php echo htmlspecialchars($form_data['city'] ?? ''); ?>" required>
                            </div>
                        </div>
                        <div class="col-md-6">
                            <div class="form-group">
                                <label for="barangay" class="form-label">Barangay</label>
                                <input type="text" class="form-control" id="barangay" name="barangay" 
                                    value="<?php echo htmlspecialchars($form_data['barangay'] ?? ''); ?>">
                            </div>
                        </div>
                    </div>
                    
                    <!-- Address -->
                    <div class="form-group">
                        <label for="address" class="form-label">
                            Complete Address <span class="required">*</span>
                        </label>
                        <textarea class="form-control" id="address" name="address" rows="3" required><?php echo htmlspecialchars($form_data['address'] ?? ''); ?></textarea>
                    </div>
                    
                    <!-- Description -->
                    <div class="form-group">
                        <label for="description" class="form-label">Description</label>
                        <textarea class="form-control" id="description" name="description" rows="3"><?php echo htmlspecialchars($form_data['description'] ?? ''); ?></textarea>
                    </div>
                    
                    <!-- Contact Number -->
                    <div class="form-group">
                        <label for="contact_number" class="form-label">Contact Number</label>
                        <input type="tel" class="form-control" id="contact_number" name="contact_number"
                            value="<?php echo htmlspecialchars($form_data['contact_number'] ?? ''); ?>" 
                            placeholder="09123456789" required>
                    </div>

                    <!-- LOCATION PICKER SECTION - LEAFLET VERSION -->
                    <?php include '../views/partials/location_picker.php'; ?>
                    
                    <!-- Buttons -->
                    <div class="form-buttons">
                        <button type="submit" class="btn-submit">
                            <i class="bi bi-save"></i> 
                            <?php echo ($is_edit ?? false) ? 'Update' : 'Add'; ?> Boarding House
                        </button>
                        <a href="boarding_houses.php" class="btn-cancel">
                            <i class="bi bi-x-circle"></i> Cancel
                        </a>
                    </div>
                    
                </form>
            </div>
            
        </div>
    </div>
</div>

<script src="https://cdn.jsdelivr.net/npm/bootstrap@5.3.0/dist/js/bootstrap.bundle.min.js"></script>
</body>
</html>
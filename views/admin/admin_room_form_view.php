<!-- includes/admin_room_form_view.php -->
<!-- USED BY BOTH add_room.php AND edit_room.php -->
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title><?php echo $page_title ?? 'Room Form'; ?></title>
    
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
            max-width: 600px;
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
        
        .amenities-grid {
            display: grid;
            grid-template-columns: 1fr 1fr;
            gap: 15px;
        }
        
        .form-check {
            margin: 0;
        }
        
        .form-check-input:checked {
            background-color: var(--primary);
            border-color: var(--primary);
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
                <a class="nav-link" href="boarding_houses.php">
                    <i class="bi bi-building"></i> Boarding Houses
                </a>
                <a class="nav-link active" href="#">
                    <i class="bi bi-door-open"></i> Rooms
                </a>
            </nav>
        </div>
        
        <!-- MAIN CONTENT -->
        <div class="col-md-9 col-lg-10 main-content">
            
            <div class="form-container">
                <h2 class="form-title">
                    <?php echo ($is_edit ?? false) ? '✏️ Edit Room' : '➕ Add New Room'; ?>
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
                    
                    <!-- Room Number -->
                    <div class="form-group">
                        <label for="room_number" class="form-label">
                            Room Number <span class="required">*</span>
                        </label>
                        <input type="text" class="form-control" id="room_number" name="room_number" 
                            value="<?php echo htmlspecialchars($form_data['room_number'] ?? ''); ?>" 
                            placeholder="101, Room A, Suite 1" required>
                    </div>
                    
                    <!-- Price and Capacity -->
                    <div class="row">
                        <div class="col-md-6">
                            <div class="form-group">
                                <label for="price" class="form-label">
                                    Monthly Price (₱) <span class="required">*</span>
                                </label>
                                <input type="number" class="form-control" id="price" name="price" 
                                    value="<?php echo htmlspecialchars($form_data['price'] ?? ''); ?>" 
                                    placeholder="2500" min="0" required>
                            </div>
                        </div>
                        <div class="col-md-6">
                            <div class="form-group">
                                <label for="capacity" class="form-label">
                                    Capacity (persons) <span class="required">*</span>
                                </label>
                                <input type="number" class="form-control" id="capacity" name="capacity" 
                                    value="<?php echo htmlspecialchars($form_data['capacity'] ?? '1'); ?>" 
                                    min="1" required>
                            </div>
                        </div>
                    </div>
                    
                    <!-- Status -->
                    <div class="form-group">
                        <label for="status" class="form-label">Status <span class="required">*</span></label>
                        <select class="form-select" id="status" name="status" required>
                            <option value="available" <?php echo ($form_data['status'] ?? 'available') === 'available' ? 'selected' : ''; ?>>Available</option>
                            <option value="occupied" <?php echo ($form_data['status'] ?? '') === 'occupied' ? 'selected' : ''; ?>>Occupied</option>
                        </select>
                    </div>
                    
                    <!-- Amenities -->
                    <div class="form-group">
                        <label class="form-label">Amenities</label>
                        <div class="amenities-grid">
                            <div class="form-check">
                                <input class="form-check-input" type="checkbox" id="wifi" name="has_wifi" 
                                    <?php echo ($form_data['has_wifi'] ?? 0) ? 'checked' : ''; ?>>
                                <label class="form-check-label" for="wifi">
                                    <i class="bi bi-wifi"></i> WiFi
                                </label>
                            </div>
                            <div class="form-check">
                                <input class="form-check-input" type="checkbox" id="ac" name="has_ac" 
                                    <?php echo ($form_data['has_ac'] ?? 0) ? 'checked' : ''; ?>>
                                <label class="form-check-label" for="ac">
                                    <i class="bi bi-wind"></i> Air Conditioning
                                </label>
                            </div>
                            <div class="form-check">
                                <input class="form-check-input" type="checkbox" id="bathroom" name="has_bathroom" 
                                    <?php echo ($form_data['has_bathroom'] ?? 0) ? 'checked' : ''; ?>>
                                <label class="form-check-label" for="bathroom">
                                    <i class="bi bi-droplet"></i> Private Bathroom
                                </label>
                            </div>
                            <div class="form-check">
                                <input class="form-check-input" type="checkbox" id="kitchen" name="has_kitchen" 
                                    <?php echo ($form_data['has_kitchen'] ?? 0) ? 'checked' : ''; ?>>
                                <label class="form-check-label" for="kitchen">
                                    <i class="bi bi-cup-hot"></i> Kitchen Access
                                </label>
                            </div>
                            <div class="form-check">
                                <input class="form-check-input" type="checkbox" id="parking" name="has_parking" 
                                    <?php echo ($form_data['has_parking'] ?? 0) ? 'checked' : ''; ?>>
                                <label class="form-check-label" for="parking">
                                    <i class="bi bi-car-front"></i> Parking
                                </label>
                            </div>
                        </div>
                    </div>
                    
                    <!-- Description -->
                    <div class="form-group">
                        <label for="description" class="form-label">Description</label>
                        <textarea class="form-control" id="description" name="description" rows="3" 
                            placeholder="Room details..."><?php echo htmlspecialchars($form_data['description'] ?? ''); ?></textarea>
                    </div>
                    
                    <!-- Buttons -->
                    <div class="form-buttons">
                        <button type="submit" class="btn-submit">
                            <i class="bi bi-save"></i> 
                            <?php echo ($is_edit ?? false) ? 'Update' : 'Add'; ?> Room
                        </button>
                        <a href="rooms.php?bh_id=<?php echo $bh_id ?? ($form_data['bh_id'] ?? 0); ?>" class="btn-cancel">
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
<?php
/**
 * ==========================================================
 * BH FINDER - Owner: Room Form View (Redesigned)
 * ==========================================================
 * Modern, responsive room form with image preview
 * MVC Pattern - View
 * ----------------------------------------------------------
 * File: includes/owner_room_form_view.php
 * Version: 2.0 (Day 16 - Modern Responsive Design)
 */
?>

<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title><?php echo htmlspecialchars($page_title); ?> - BH FINDER</title>
    <link href="https://cdnjs.cloudflare.com/ajax/libs/bootstrap/5.3.3/css/bootstrap.min.css" rel="stylesheet">
    <link rel="stylesheet" href="https://cdnjs.cloudflare.com/ajax/libs/font-awesome/6.4.0/css/all.min.css">
    <style>
        :root {
            --primary: #667eea;
            --secondary: #764ba2;
            --success: #10b981;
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

        /* ===== FORM CONTAINER ===== */
        .form-container {
            background: var(--card-bg);
            backdrop-filter: blur(10px);
            padding: clamp(1.5rem, 4vw, 2.5rem);
            border-radius: clamp(12px, 2vw, 18px);
            box-shadow: 0 8px 30px rgba(0, 0, 0, 0.1);
            max-width: 800px;
            margin: 0 auto;
            border: 1px solid rgba(102, 126, 234, 0.1);
        }

        .form-container h2 {
            background: linear-gradient(135deg, var(--primary) 0%, var(--secondary) 100%);
            -webkit-background-clip: text;
            -webkit-text-fill-color: transparent;
            background-clip: text;
            font-weight: 700;
            margin-bottom: clamp(1.5rem, 3vw, 2.5rem);
            font-size: clamp(1.5rem, 5vw, 2rem);
            display: flex;
            align-items: center;
            gap: clamp(0.5rem, 1vw, 0.75rem);
        }

        .form-container h2 i {
            font-size: clamp(1.25rem, 4vw, 1.75rem);
        }

        /* ===== FORM GROUPS ===== */
        .form-group {
            margin-bottom: clamp(1.25rem, 3vw, 1.75rem);
        }

        .form-label {
            font-weight: 700;
            color: #333;
            margin-bottom: clamp(0.5rem, 1vw, 0.75rem);
            display: block;
            font-size: clamp(0.9rem, 2vw, 1rem);
        }

        .form-control, .form-select {
            border-radius: clamp(8px, 1.5vw, 12px);
            border: 2px solid #e0e6ff;
            padding: clamp(0.6rem, 1.5vw, 0.85rem) clamp(1rem, 2vw, 1.25rem);
            font-size: clamp(0.9rem, 2vw, 1rem);
            transition: all 0.3s ease;
            background: white;
            width: 100%;
        }

        .form-control:focus, .form-select:focus {
            border-color: var(--primary);
            box-shadow: 0 0 0 clamp(2px, 0.5vw, 4px) rgba(102, 126, 234, 0.15);
            background: white;
        }

        .form-text {
            color: #999;
            font-size: clamp(0.75rem, 1.5vw, 0.85rem);
            margin-top: clamp(0.4rem, 0.75vw, 0.5rem);
            display: block;
        }

        .required::after {
            content: " *";
            color: var(--danger);
            font-weight: 700;
        }

        /* ===== ALERT ===== */
        .alert {
            border-radius: clamp(10px, 2vw, 15px);
            border: 1px solid rgba(239, 68, 68, 0.15);
            padding: clamp(1rem, 2vw, 1.25rem);
            margin-bottom: clamp(1.5rem, 3vw, 2rem);
            font-size: clamp(0.85rem, 2vw, 0.95rem);
            background: rgba(239, 68, 68, 0.08);
            color: #991b1b;
        }

        .alert ul {
            margin-bottom: 0;
            margin-top: clamp(0.5rem, 1vw, 0.75rem);
        }

        /* ===== AMENITIES SECTION ===== */
        .amenities-section {
            background: linear-gradient(135deg, rgba(102, 126, 234, 0.08) 0%, rgba(118, 75, 162, 0.08) 100%);
            padding: clamp(1.25rem, 2.5vw, 1.75rem);
            border-radius: clamp(10px, 2vw, 15px);
            margin-bottom: clamp(1.25rem, 3vw, 1.75rem);
            border: 2px solid rgba(102, 126, 234, 0.15);
        }

        .amenities-section h6 {
            color: var(--primary);
            font-weight: 700;
            margin-bottom: clamp(1rem, 2vw, 1.5rem);
            font-size: clamp(1rem, 2vw, 1.1rem);
            display: flex;
            align-items: center;
            gap: clamp(0.5rem, 1vw, 0.75rem);
        }

        .amenities-grid {
            display: grid;
            grid-template-columns: repeat(auto-fit, minmax(clamp(140px, 40vw, 200px), 1fr));
            gap: clamp(1rem, 2vw, 1.5rem);
        }

        .form-check {
            display: flex;
            align-items: center;
            padding: clamp(0.75rem, 1.5vw, 1rem);
            background: white;
            border-radius: clamp(8px, 1.5vw, 12px);
            border: 1px solid rgba(102, 126, 234, 0.1);
            transition: all 0.3s ease;
        }

        .form-check:hover {
            background: rgba(102, 126, 234, 0.05);
            border-color: rgba(102, 126, 234, 0.2);
        }

        .form-check-input {
            width: clamp(18px, 4vw, 20px);
            height: clamp(18px, 4vw, 20px);
            margin-right: clamp(0.75rem, 1.5vw, 1rem);
            cursor: pointer;
            accent-color: var(--primary);
            border: 2px solid #e0e6ff;
            border-radius: 6px;
            flex-shrink: 0;
        }

        .form-check-input:checked {
            background-color: var(--primary);
            border-color: var(--primary);
        }

        .form-check-label {
            cursor: pointer;
            margin-bottom: 0;
            user-select: none;
            font-size: clamp(0.85rem, 2vw, 0.95rem);
            font-weight: 500;
        }

        /* ===== IMAGE UPLOAD ===== */
        .file-input-wrapper {
            position: relative;
        }

        .form-control[type="file"] {
            padding: clamp(0.6rem, 1.5vw, 0.85rem) clamp(1rem, 2vw, 1.25rem);
        }

        #image-preview-container {
            margin-top: clamp(1rem, 2vw, 1.5rem);
            padding: clamp(1rem, 2vw, 1.5rem);
            background: white;
            border-radius: clamp(10px, 2vw, 15px);
            border: 2px solid rgba(102, 126, 234, 0.1);
        }

        #image-preview {
            max-width: 100%;
            max-height: clamp(200px, 50vw, 400px);
            border-radius: clamp(8px, 1.5vw, 12px);
            box-shadow: 0 4px 15px rgba(0, 0, 0, 0.1);
        }

        /* ===== BUTTONS ===== */
        .btn-group-custom {
            display: grid;
            grid-template-columns: repeat(auto-fit, minmax(140px, 1fr));
            gap: clamp(1rem, 2vw, 1.5rem);
            margin-top: clamp(2rem, 4vw, 2.5rem);
        }

        .btn-submit {
            background: linear-gradient(135deg, var(--primary) 0%, var(--secondary) 100%);
            color: white;
            padding: clamp(0.75rem, 1.5vw, 1rem) clamp(1.5rem, 2.5vw, 2rem);
            border: none;
            border-radius: clamp(8px, 1.5vw, 12px);
            font-weight: 700;
            font-size: clamp(0.85rem, 2vw, 0.95rem);
            cursor: pointer;
            transition: all 0.3s ease;
            display: flex;
            align-items: center;
            justify-content: center;
            gap: clamp(0.5rem, 1vw, 0.75rem);
            box-shadow: 0 4px 15px rgba(102, 126, 234, 0.2);
        }

        .btn-submit:hover {
            transform: translateY(-3px);
            box-shadow: 0 8px 25px rgba(102, 126, 234, 0.3);
            color: white;
            text-decoration: none;
        }

        .btn-submit i {
            font-size: clamp(0.9rem, 1.5vw, 1.1rem);
        }

        .btn-cancel {
            background: #6c757d;
            color: white;
            padding: clamp(0.75rem, 1.5vw, 1rem) clamp(1.5rem, 2.5vw, 2rem);
            border: none;
            border-radius: clamp(8px, 1.5vw, 12px);
            font-weight: 700;
            font-size: clamp(0.85rem, 2vw, 0.95rem);
            cursor: pointer;
            text-decoration: none;
            transition: all 0.3s ease;
            display: flex;
            align-items: center;
            justify-content: center;
            gap: clamp(0.5rem, 1vw, 0.75rem);
            box-shadow: 0 4px 15px rgba(108, 117, 125, 0.2);
        }

        .btn-cancel:hover {
            background: #5a6268;
            transform: translateY(-3px);
            box-shadow: 0 8px 25px rgba(108, 117, 125, 0.3);
            color: white;
            text-decoration: none;
        }

        .btn-cancel i {
            font-size: clamp(0.9rem, 1.5vw, 1.1rem);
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

            .form-container {
                padding: 1.5rem;
            }

            .amenities-grid {
                grid-template-columns: 1fr;
            }

            .btn-group-custom {
                grid-template-columns: 1fr;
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

            .form-container {
                padding: 1rem;
            }

            .btn-group-custom {
                gap: 0.75rem;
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
            <li><a href="pricing_insights.php"><i class="fas fa-chart-bar"></i> Pricing</a></li>
            <li><a href="../index.php"><i class="fas fa-globe"></i> Public Site</a></li>
            <li><a href="../auth/logout.php"><i class="fas fa-sign-out-alt"></i> Logout</a></li>
        </ul>
    </div>

    <!-- MAIN CONTENT -->
    <div class="main-content">
        <div class="form-container">
            <h2>
                <i class="fas fa-door-open"></i>
                <?php echo htmlspecialchars($page_title); ?>
            </h2>

            <!-- ERROR MESSAGES -->
            <?php if (!empty($errors)): ?>
                <div class="alert alert-dismissible fade show" role="alert" id="error-alert" tabindex="-1">
                    <i class="fas fa-exclamation-circle"></i> <strong>Please fix the following errors:</strong>
                    <ul class="mb-0">
                        <?php foreach ($errors as $error): ?>
                            <li><?php echo htmlspecialchars($error); ?></li>
                        <?php endforeach; ?>
                    </ul>
                    <button type="button" class="btn-close" data-bs-dismiss="alert"></button>
                </div>
            <?php endif; ?>

            <!-- FORM -->
            <form method="POST" action="" enctype="multipart/form-data">
            <input type="hidden" name="bh_id" value="<?php echo htmlspecialchars($bhId ?? ''); ?>">
                <!-- Room Number -->
                <div class="form-group">
                    <label class="form-label required">Room Number</label>
                    <input type="text" 
                           class="form-control" 
                           name="room_number" 
                           value="<?php echo htmlspecialchars($form_data['room_number'] ?? ''); ?>" 
                           pattern="[A-Za-z0-9\s\-]+"
                           maxlength="20"
                           required 
                           placeholder="e.g., 101, A1, Suite 2-B">
                    <small class="form-text">Letters, numbers, spaces, hyphens only</small>
                </div>

                <!-- Price & Capacity Row -->
                <div class="row g-3 g-md-4">
                    <div class="col-md-6">
                        <div class="form-group">
                            <label class="form-label required">Monthly Price (₱)</label>
                            <input type="number" 
                                   class="form-control" 
                                   name="price" 
                                   value="<?php echo htmlspecialchars($form_data['price'] ?? ''); ?>" 
                                   required 
                                   min="100"
                                   max="999999"
                                   step="50"
                                   placeholder="e.g., 2500">
                            <small class="form-text">Increments of ₱50</small>
                        </div>
                    </div>
                    <div class="col-md-6">
                        <div class="form-group">
                            <label class="form-label required">Capacity (persons)</label>
                            <input type="number" 
                                   class="form-control" 
                                   name="capacity" 
                                   value="<?php echo htmlspecialchars($form_data['capacity'] ?? ''); ?>" 
                                   required 
                                   min="1"
                                   max="20"
                                   placeholder="e.g., 1, 2, 3">
                        </div>
                    </div>
                </div>

                <!-- Price Preview -->
                <div id="price-preview" class="alert alert-info d-none">
                    <strong>💡 Estimated Price Preview</strong><br>
                    Tier: <span id="pp-tier"></span><br>
                    Price: ₱<span id="pp-price"></span>/month<br>
                    Confidence: <span id="pp-confidence"></span>%
                </div>

                <!-- Status -->
                <div class="form-group">
                    <label class="form-label">Status</label>
                    <select class="form-select" name="status">
                        <option value="available" <?php echo ($form_data['status'] ?? 'available') === 'available' ? 'selected' : ''; ?>>Available</option>
                        <option value="occupied" <?php echo ($form_data['status'] ?? '') === 'occupied' ? 'selected' : ''; ?>>Occupied</option>
                    </select>
                </div>

                <!-- AMENITIES -->
                <div class="amenities-section">
                    <h6><i class="fas fa-star"></i> Room Amenities</h6>
                    <div class="amenities-grid">
                        <div class="form-check">
                            <input class="form-check-input" type="checkbox" id="has_wifi" name="has_wifi" 
                                   <?php echo ($form_data['has_wifi'] ?? 0) ? 'checked' : ''; ?>>
                            <label class="form-check-label" for="has_wifi">
                                📶 WiFi
                            </label>
                        </div>

                        <div class="form-check">
                            <input class="form-check-input" type="checkbox" id="has_ac" name="has_ac"
                                   <?php echo ($form_data['has_ac'] ?? 0) ? 'checked' : ''; ?>>
                            <label class="form-check-label" for="has_ac">
                                ❄️ AC
                            </label>
                        </div>

                        <div class="form-check">
                            <input class="form-check-input" type="checkbox" id="has_bathroom" name="has_bathroom"
                                   <?php echo ($form_data['has_bathroom'] ?? 0) ? 'checked' : ''; ?>>
                            <label class="form-check-label" for="has_bathroom">
                                🚿 Bathroom
                            </label>
                        </div>

                        <div class="form-check">
                            <input class="form-check-input" type="checkbox" id="has_kitchen" name="has_kitchen"
                                   <?php echo ($form_data['has_kitchen'] ?? 0) ? 'checked' : ''; ?>>
                            <label class="form-check-label" for="has_kitchen">
                                🍳 Kitchen
                            </label>
                        </div>

                        <div class="form-check">
                            <input class="form-check-input" type="checkbox" id="has_parking" name="has_parking"
                                   <?php echo ($form_data['has_parking'] ?? 0) ? 'checked' : ''; ?>>
                            <label class="form-check-label" for="has_parking">
                                🚗 Parking
                            </label>
                        </div>
                    </div>
                </div>

                <!-- Description -->
                <div class="form-group">
                    <label class="form-label">Description</label>
                    <textarea class="form-control" 
                              name="description" 
                              rows="3" 
                              placeholder="Describe the room..."><?php echo htmlspecialchars($form_data['description'] ?? ''); ?></textarea>
                </div>

                <!-- Photo Upload -->
                <div class="form-group">
                    <label class="form-label">Room Photo</label>
                    <div class="file-input-wrapper">
                        <input type="file" 
                               class="form-control" 
                               id="photo"
                               name="photo" 
                               accept="image/*">
                    </div>
                    <small class="form-text">Optional. Supported: JPG, PNG, GIF (max 5MB)</small>
                    
                    <!-- Image Preview -->
                    <div id="image-preview-container" style="display: none;">
                        <img id="image-preview" src="" alt="Room photo preview">
                    </div>
                </div>

                <!-- BUTTONS -->
                <div class="btn-group-custom">
                    <button type="submit" class="btn-submit">
                        <i class="fas fa-check-circle"></i> 
                        <?php echo isset($is_edit) && $is_edit ? 'Update Room' : 'Add Room'; ?>
                    </button>
                    <a href="rooms.php?bh_id=<?php echo htmlspecialchars($bhId ?? ''); ?>" class="btn-cancel">
                        <i class="fas fa-times-circle"></i> Cancel
                    </a>
                </div>
            </form>
        </div>
    </div>

    <script src="https://cdnjs.cloudflare.com/ajax/libs/bootstrap/5.3.3/js/bootstrap.bundle.min.js"></script>
    <script>
        // Auto-scroll to error alert if present
        document.addEventListener('DOMContentLoaded', function() {
            const errorAlert = document.getElementById('error-alert');
            if (errorAlert) {
                errorAlert.scrollIntoView({ behavior: 'smooth', block: 'center' });
                errorAlert.focus();
            }

            // Image preview functionality
            const photoInput = document.getElementById('photo');
            const imagePreviewContainer = document.getElementById('image-preview-container');
            const imagePreview = document.getElementById('image-preview');

            if (photoInput) {
                photoInput.addEventListener('change', function(e) {
                    const file = e.target.files[0];

                    if (file) {
                        // Validate file size (max 5MB)
                        const maxSize = 5 * 1024 * 1024;
                        if (file.size > maxSize) {
                            alert('File size exceeds 5MB. Please choose a smaller image.');
                            photoInput.value = '';
                            imagePreviewContainer.style.display = 'none';
                            return;
                        }

                        // Validate file type
                        const validTypes = ['image/jpeg', 'image/png', 'image/gif'];
                        if (!validTypes.includes(file.type)) {
                            alert('Invalid file type. Please upload JPG, PNG, or GIF.');
                            photoInput.value = '';
                            imagePreviewContainer.style.display = 'none';
                            return;
                        }

                        // Display preview
                        const reader = new FileReader();
                        reader.onload = function(event) {
                            imagePreview.src = event.target.result;
                            imagePreviewContainer.style.display = 'block';
                        };
                        reader.readAsDataURL(file);
                    } else {
                        imagePreviewContainer.style.display = 'none';
                    }
                });
            }
        });
    </script>
    <script>
// 🎯 Real-Time Price Preview System
document.addEventListener('DOMContentLoaded', function() {
    const form = document.querySelector('form');
    const previewBox = document.getElementById('price-preview');
    
    // Get bh_id from URL
    const urlParams = new URLSearchParams(window.location.search);
    const bhId = urlParams.get('bh_id');
    
    console.log('🏠 BH ID:', bhId);
    
    if (!bhId) {
        console.warn('⚠️ No bh_id found in URL!');
        return;
    }
    
    // Fields to watch for changes
    const watchFields = ['capacity', 'has_wifi', 'has_ac', 'has_bathroom', 'has_kitchen', 'has_parking'];
    
    // Attach listeners
    watchFields.forEach(name => {
        const el = form.querySelector(`[name="${name}"]`);
        if (el) {
            el.addEventListener('change', debounce(fetchPricePreview, 500));
            console.log(`✅ Watching: ${name}`);
        }
    });
    
    // Debounce function to avoid too many requests
    function debounce(func, wait) {
        let timeout;
        return function(...args) {
            clearTimeout(timeout);
            timeout = setTimeout(() => func.apply(this, args), wait);
        };
    }
    
    // Fetch price preview from server
    function fetchPricePreview() {
        console.log('🔄 Fetching price preview...');
        
        const formData = new FormData(form);
        formData.set('bh_id', bhId); // Ensure bh_id is included
        
        // Debug: Show what we're sending
        const debugData = {};
        for (let [key, value] of formData.entries()) {
            debugData[key] = value;
        }
        console.log('📤 Sending:', debugData);
        
        // Show loading state
        previewBox.classList.remove('d-none');
        previewBox.innerHTML = '<div class="text-center"><i class="fas fa-spinner fa-spin"></i> Calculating...</div>';
        
        fetch('ajax/price_preview.php', {
            method: 'POST',
            body: formData
        })
        .then(res => {
            console.log('📡 Response status:', res.status);
            if (!res.ok) throw new Error(`HTTP ${res.status}`);
            return res.json();
        })
        .then(data => {
            console.log('📥 Response:', data);
            
            if (data.success || data.price) {
                // Update preview display
                const tierIcons = {
                    'LOW': '🟢',
                    'MID': '🟡',
                    'HIGH': '🔴'
                };
                
                const modeText = {
                    'ml': '🤖 AI Model',
                    'tier_avg': '📊 Tier Average',
                    'city_avg': '🏙️ City Average',
                    'error': '⚠️ Fallback'
                };
                
                previewBox.innerHTML = `
                    <strong>💡 Estimated Price Preview</strong><br>
                    <div style="margin-top: 0.5rem;">
                        Tier: ${tierIcons[data.tier] || '⚪'} <strong>${data.tier}</strong><br>
                        Price: <strong style="font-size: 1.2em; color: #667eea;">₱${data.price.toLocaleString()}</strong>/month<br>
                        Confidence: ${data.confidence}%
                    </div>
                `;
                
                console.log('✅ Preview updated!');
            } else {
                throw new Error(data.error || 'Unknown error');
            }
        })
        .catch(err => {
            console.error('❌ Error:', err);
            previewBox.innerHTML = `
                <strong>⚠️ Could not calculate price</strong><br>
                <small>${err.message}</small>
            `;
        });
    }
    
    // Initial fetch after 1 second
    setTimeout(fetchPricePreview, 1000);
});

// Image preview (keep existing functionality)
document.addEventListener('DOMContentLoaded', function() {
    const photoInput = document.getElementById('photo');
    const imagePreviewContainer = document.getElementById('image-preview-container');
    const imagePreview = document.getElementById('image-preview');

    if (photoInput) {
        photoInput.addEventListener('change', function(e) {
            const file = e.target.files[0];

            if (file) {
                const maxSize = 5 * 1024 * 1024;
                if (file.size > maxSize) {
                    alert('File size exceeds 5MB. Please choose a smaller image.');
                    photoInput.value = '';
                    imagePreviewContainer.style.display = 'none';
                    return;
                }

                const validTypes = ['image/jpeg', 'image/png', 'image/gif'];
                if (!validTypes.includes(file.type)) {
                    alert('Invalid file type. Please upload JPG, PNG, or GIF.');
                    photoInput.value = '';
                    imagePreviewContainer.style.display = 'none';
                    return;
                }

                const reader = new FileReader();
                reader.onload = function(event) {
                    imagePreview.src = event.target.result;
                    imagePreviewContainer.style.display = 'block';
                };
                reader.readAsDataURL(file);
            } else {
                imagePreviewContainer.style.display = 'none';
            }
        });
    }
});

document.addEventListener('DOMContentLoaded', function() {
    const previewBox = document.getElementById('price-preview');

    // Prefill for edit
    const initialPrice = parseFloat('<?php echo $form_data["price"] ?? 0; ?>');
    const initialTier = '<?php echo $form_data["tier"] ?? ""; ?>';
    const initialConfidence = '<?php echo $form_data["confidence"] ?? 0; ?>';

    if (initialPrice && previewBox) {
        previewBox.classList.remove('d-none');
        document.getElementById('pp-price').textContent = initialPrice.toLocaleString();
        document.getElementById('pp-tier').textContent = initialTier || 'N/A';
        document.getElementById('pp-confidence').textContent = initialConfidence;
    }
});

document.addEventListener('DOMContentLoaded', function() {
    const form = document.querySelector('form');

    const watchFields = ['capacity', 'has_wifi', 'has_ac', 'has_bathroom', 'has_kitchen', 'has_parking', 'price'];

    watchFields.forEach(name => {
        const el = form.querySelector(`[name="${name}"]`);
        if (el) {
            el.addEventListener('change', debounce(fetchPricePreview, 500));
            el.addEventListener('input', debounce(fetchPricePreview, 500)); // for price input
        }
    });

    function debounce(func, wait) {
        let timeout;
        return function(...args) {
            clearTimeout(timeout);
            timeout = setTimeout(() => func.apply(this, args), wait);
        };
    }

    function fetchPricePreview() {
        const previewBox = document.getElementById('price-preview');
        const formData = new FormData(form);

        fetch('ajax/price_preview.php', {
            method: 'POST',
            body: formData
        })
        .then(res => res.json())
        .then(data => {
            if (data.success || data.price) {
                previewBox.classList.remove('d-none');
                document.getElementById('pp-price').textContent = data.price.toLocaleString();
                document.getElementById('pp-tier').textContent = data.tier || 'N/A';
                document.getElementById('pp-confidence').textContent = data.confidence || 0;
            }
        })
        .catch(err => console.error(err));
    }
});

    </script>

</body>
</html>
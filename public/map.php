<?php
/**
 * ==========================================================
 * BH FINDER - Full-Screen Interactive Map
 * ==========================================================
 * Day 15: Browse ALL boarding houses on map with filters
 * LEAFLET VERSION - NO API KEY NEEDED!
 * Built with Tailwind CSS + Leaflet
 * WITH AMENITIES FILTERING FIX
 * ----------------------------------------------------------
 * File: public/map.php
 */

session_start();
require_once __DIR__ . '/../config/database.php';

// Get all boarding houses with rooms
try {
    $stmt = $pdo->prepare("
        SELECT DISTINCT
            bh.id,
            bh.name AS bh_name,
            bh.address,
            bh.city,
            bh.contact_number,
            bh.latitude,
            bh.longitude,
            COUNT(r.id) as room_count,
            MIN(r.price) as min_price,
            MAX(r.price) as max_price
        FROM boarding_houses bh
        LEFT JOIN rooms r ON bh.id = r.bh_id AND r.status = 'available'
        WHERE bh.latitude IS NOT NULL AND bh.longitude IS NOT NULL
        AND bh.latitude != 0 AND bh.longitude != 0
        GROUP BY bh.id
        ORDER BY bh.city, bh.name
    ");
    $stmt->execute();
    $bhList = $stmt->fetchAll(PDO::FETCH_ASSOC);
    
} catch (PDOException $e) {
    error_log("Error: " . $e->getMessage());
    $bhList = [];
}

// Get unique cities
$cities = array_unique(array_column($bhList, 'city'));
sort($cities);

// Get price range (capped at 30,000)
$prices = array_filter(array_column($bhList, 'min_price'), fn($p) => $p > 0);
$minPrice = !empty($prices) ? min($prices) : 0;
$maxPrice = !empty($prices) ? min(max($prices), 30000) : 30000;

// ✅ Convert to JSON - INCLUDE ROOM AMENITIES
$mapDataJson = json_encode(array_map(function($bh) use ($pdo) {
    // Get amenities for this boarding house (check if ANY room has the amenity)
    $stmtAmen = $pdo->prepare("
        SELECT 
            MAX(has_wifi) as has_wifi,
            MAX(has_ac) as has_ac,
            MAX(has_bathroom) as has_bathroom,
            MAX(has_kitchen) as has_kitchen,
            MAX(has_parking) as has_parking
        FROM rooms
        WHERE bh_id = ? AND status = 'available'
    ");
    $stmtAmen->execute([$bh['id']]);
    $amenities = $stmtAmen->fetch(PDO::FETCH_ASSOC) ?: [];
    
    return [
        'id' => $bh['id'],
        'lat' => floatval($bh['latitude']),
        'lng' => floatval($bh['longitude']),
        'name' => $bh['bh_name'],
        'address' => $bh['address'],
        'city' => $bh['city'],
        'contact' => $bh['contact_number'],
        'rooms' => $bh['room_count'],
        'minPrice' => floatval($bh['min_price'] ?? 0),
        'maxPrice' => floatval($bh['max_price'] ?? 0),
        // ✅ ADD AMENITIES
        'has_wifi' => (int)($amenities['has_wifi'] ?? 0),
        'has_ac' => (int)($amenities['has_ac'] ?? 0),
        'has_bathroom' => (int)($amenities['has_bathroom'] ?? 0),
        'has_kitchen' => (int)($amenities['has_kitchen'] ?? 0),
        'has_parking' => (int)($amenities['has_parking'] ?? 0)
    ];
}, $bhList));

$isLoggedIn = isset($_SESSION['user_id']);
$userName = isset($_SESSION['full_name']) ? $_SESSION['full_name'] : '';
?>

<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Browse Map - BH FINDER</title>
    
    <!-- Tailwind CSS -->
    <script src="https://cdn.tailwindcss.com"></script>
    
    <!-- Bootstrap Icons -->
    <link rel="stylesheet" href="https://cdn.jsdelivr.net/npm/bootstrap-icons@1.11.0/font/bootstrap-icons.css">

    <!-- Leaflet CSS (NO API KEY NEEDED!) -->
    <link rel="stylesheet" href="https://cdnjs.cloudflare.com/ajax/libs/leaflet/1.9.4/leaflet.min.css" />
    
    <style>
        * {
            margin: 0;
            padding: 0;
            box-sizing: border-box;
        }

        body {
            font-family: -apple-system, BlinkMacSystemFont, 'Segoe UI', Roboto, 'Helvetica Neue', Arial, sans-serif;
            overflow: hidden;
        }

        .sidebar {
            width: 280px;
            height: 100vh;
            background: white;
            border-right: 1px solid #e5e7eb;
            overflow-y: auto;
            position: fixed;
            left: 0;
            top: 0;
            z-index: 100;
        }

        .map-container {
            margin-left: 280px;
            height: 100vh;
            width: calc(100% - 280px);
        }

        #map {
            width: 100%;
            height: 100%;
        }

        .logo {
            font-size: 1.25rem;
            font-weight: 700;
            color: #1f2937;
            padding: 1.5rem 1.25rem;
            border-bottom: 1px solid #e5e7eb;
            display: flex;
            align-items: center;
            gap: 0.5rem;
        }

        .filter-section {
            padding: 1.25rem;
            border-bottom: 1px solid #f3f4f6;
        }

        .filter-title {
            font-size: 0.75rem;
            font-weight: 600;
            color: #6b7280;
            text-transform: uppercase;
            letter-spacing: 0.05em;
            margin-bottom: 0.75rem;
        }

        .filter-badge {
            background: #dbeafe;
            color: #1e40af;
            padding: 0.25rem 0.75rem;
            border-radius: 9999px;
            font-size: 0.75rem;
            font-weight: 600;
        }

        select, input[type="range"] {
            width: 100%;
            margin-top: 0.5rem;
        }

        select {
            padding: 0.5rem 0.75rem;
            border: 1px solid #e5e7eb;
            border-radius: 0.5rem;
            font-size: 0.875rem;
            color: #374151;
            background: white;
            cursor: pointer;
        }

        select:focus {
            outline: none;
            border-color: #3b82f6;
            box-shadow: 0 0 0 3px rgba(59, 130, 246, 0.1);
        }

        .price-range {
            display: flex;
            justify-content: space-between;
            font-size: 0.75rem;
            color: #6b7280;
            margin-top: 0.5rem;
        }

        .price-display {
            background: #f3f4f6;
            padding: 0.5rem 0.75rem;
            border-radius: 0.5rem;
            font-size: 0.875rem;
            font-weight: 600;
            color: #1f2937;
            text-align: center;
            margin-bottom: 0.5rem;
        }

        input[type="range"] {
            -webkit-appearance: none;
            height: 6px;
            border-radius: 3px;
            background: #e5e7eb;
            outline: none;
        }

        input[type="range"]::-webkit-slider-thumb {
            -webkit-appearance: none;
            appearance: none;
            width: 18px;
            height: 18px;
            border-radius: 50%;
            background: #3b82f6;
            cursor: pointer;
            border: 3px solid white;
            box-shadow: 0 2px 4px rgba(0,0,0,0.2);
        }

        input[type="range"]::-moz-range-thumb {
            width: 18px;
            height: 18px;
            border-radius: 50%;
            background: #3b82f6;
            cursor: pointer;
            border: 3px solid white;
            box-shadow: 0 2px 4px rgba(0,0,0,0.2);
        }

        .radio-group, .checkbox-group {
            display: flex;
            flex-direction: column;
            gap: 0.5rem;
            margin-top: 0.5rem;
        }

        .radio-label, .checkbox-label {
            display: flex;
            align-items: center;
            gap: 0.5rem;
            font-size: 0.875rem;
            color: #374151;
            cursor: pointer;
            padding: 0.25rem 0;
        }

        input[type="radio"], input[type="checkbox"] {
            width: 16px;
            height: 16px;
            cursor: pointer;
            accent-color: #3b82f6;
        }

        .reset-btn {
            width: 100%;
            padding: 0.625rem 1rem;
            background: white;
            border: 1.5px solid #e5e7eb;
            border-radius: 0.5rem;
            font-size: 0.875rem;
            font-weight: 600;
            color: #374151;
            cursor: pointer;
            display: flex;
            align-items: center;
            justify-content: center;
            gap: 0.5rem;
            transition: all 0.2s;
        }

        .reset-btn:hover {
            background: #f9fafb;
            border-color: #3b82f6;
            color: #3b82f6;
        }

        .custom-marker {
            filter: drop-shadow(0 2px 4px rgba(0,0,0,0.2));
        }

        .leaflet-popup-content-wrapper {
            border-radius: 8px;
            background: white;
        }

        .leaflet-container {
            background: #f0f0f0;
        }

        @media (max-width: 768px) {
            .sidebar {
                width: 100%;
                height: auto;
                max-height: 50vh;
                position: fixed;
                bottom: 0;
                top: auto;
                border-right: none;
                border-top: 1px solid #e5e7eb;
                border-radius: 1rem 1rem 0 0;
                box-shadow: 0 -4px 12px rgba(0,0,0,0.1);
            }

            .map-container {
                margin-left: 0;
                width: 100%;
                height: 100vh;
            }

            .login-btn {
                top: auto;
                bottom: calc(50vh + 1rem);
            }
        }

        .sidebar::-webkit-scrollbar {
            width: 6px;
        }

        .sidebar::-webkit-scrollbar-track {
            background: #f3f4f6;
        }

        .sidebar::-webkit-scrollbar-thumb {
            background: #d1d5db;
            border-radius: 3px;
        }

        .sidebar::-webkit-scrollbar-thumb:hover {
            background: #9ca3af;
        }
    </style>
</head>
<body>

    <!-- SIDEBAR -->
    <div class="sidebar">
        <div class="logo">
            <i class="bi bi-house-heart-fill" style="color: #3b82f6;"></i>
            BH FINDER
        </div>

        <!-- Back Button -->
        <div style="padding: 1rem 1.25rem; border-bottom: 1px solid #f3f4f6;">
            <a href="../index.php" style="display: flex; align-items: center; gap: 0.5rem; color: #6b7280; text-decoration: none; font-size: 0.875rem; font-weight: 500; transition: color 0.2s;">
                <i class="bi bi-arrow-left"></i>
                <span>Back to Home</span>
            </a>
        </div>

        <!-- Filter Badge -->
        <div style="padding: 1rem 1.25rem; display: flex; justify-content: space-between; align-items: center;">
            <span style="font-size: 0.875rem; font-weight: 600; color: #1f2937;">
                <span id="resultCount"><?php echo count($bhList); ?></span> Results
            </span>
        </div>

        <!-- City Filter -->
        <div class="filter-section">
            <div class="filter-title">City <span style="color: #ef4444;">*</span></div>
            <select id="cityFilter" required>
                <option value="">-- Select a city --</option>
                <?php foreach ($cities as $city): ?>
                    <option value="<?php echo htmlspecialchars($city); ?>"><?php echo htmlspecialchars($city); ?></option>
                <?php endforeach; ?>
            </select>
            <small style="color: #999; font-size: 0.7rem; margin-top: 0.5rem; display: block;">
                (Required to view matching rooms)
            </small>
        </div>

        <!-- Price Range -->
        <div class="filter-section">
            <div class="filter-title">Price Range</div>
            <div class="price-display">
                ₱0 - ₱<span id="priceDisplay"><?php echo number_format($maxPrice); ?></span>
            </div>
            <input 
                type="range" 
                id="priceFilter" 
                min="<?php echo $minPrice; ?>" 
                max="<?php echo $maxPrice; ?>" 
                value="<?php echo $maxPrice; ?>" 
                step="100"
            >
            <div class="price-range">
                <span>₱<?php echo number_format($minPrice); ?></span>
                <span>₱<?php echo number_format($maxPrice); ?></span>
            </div>
        </div>

        <!-- Room Status -->
        <div class="filter-section">
            <div class="filter-title">Room Status</div>
            <div class="radio-group">
                <label class="radio-label">
                    <input type="radio" name="statusFilter" value="" checked>
                    <span>All Rooms</span>
                </label>
                <label class="radio-label">
                    <input type="radio" name="statusFilter" value="available">
                    <span>Available Only</span>
                </label>
            </div>
        </div>

        <!-- Amenities -->
        <div class="filter-section">
            <div class="filter-title">Amenities</div>
            <div class="checkbox-group">
                <label class="checkbox-label">
                    <input type="checkbox" class="amenityFilter" value="wifi">
                    <span><i class="bi bi-wifi"></i> WiFi</span>
                </label>
                <label class="checkbox-label">
                    <input type="checkbox" class="amenityFilter" value="ac">
                    <span><i class="bi bi-fan"></i> AC</span>
                </label>
                <label class="checkbox-label">
                    <input type="checkbox" class="amenityFilter" value="bathroom">
                    <span><i class="bi bi-droplet"></i> Bathroom</span>
                </label>
                <label class="checkbox-label">
                    <input type="checkbox" class="amenityFilter" value="kitchen">
                    <span><i class="bi bi-fire"></i> Kitchen</span>
                </label>
                <label class="checkbox-label">
                    <input type="checkbox" class="amenityFilter" value="parking">
                    <span><i class="bi bi-car-front"></i> Parking</span>
                </label>
            </div>
        </div>

        <!-- Reset Button -->
        <div class="filter-section">
            <button onclick="resetFilters()" class="reset-btn">
                <i class="bi bi-arrow-clockwise"></i>
                Reset Filters
            </button>
        </div>
    </div>

    <!-- MAP CONTAINER -->
    <div class="map-container">
        <div id="map"></div>
    </div>

    <!-- Leaflet JS (NO API KEY NEEDED!) -->
    <script src="https://cdnjs.cloudflare.com/ajax/libs/leaflet/1.9.4/leaflet.min.js"></script>

    <script>
        const bhData = <?php echo $mapDataJson; ?>;
        let map;
        let markers = [];
        let markerLayer = L.featureGroup();

        // Filter state - DEFAULT TO FIRST CITY
        let filters = {
            city: '<?php echo !empty($cities) ? htmlspecialchars($cities[0]) : ''; ?>',
            maxPrice: <?php echo $maxPrice; ?>,
            status: '',
            amenities: []
        };

        // Initialize on page load
        document.addEventListener('DOMContentLoaded', function() {
            const citySelect = document.getElementById('cityFilter');
            
            if (citySelect && filters.city) {
                citySelect.value = filters.city;
                console.log('✅ City initialized to:', filters.city);
            }
            
            initMap();
        });

        function initMap() {
            const center = bhData.length > 0 
                ? { lat: bhData[0].lat, lng: bhData[0].lng }
                : { lat: 9.2, lng: 126.2 };

            map = L.map('map').setView([center.lat, center.lng], 12);

            L.tileLayer('https://{s}.tile.openstreetmap.org/{z}/{x}/{y}.png', {
                attribution: '© OpenStreetMap contributors',
                maxZoom: 19
            }).addTo(map);

            markerLayer.addTo(map);
            displayMarkers();
        }

        function displayMarkers() {
            markerLayer.clearLayers();
            markers = [];

            let count = 0;

            bhData.forEach((bh) => {
                // Apply city filter
                if (filters.city && bh.city !== filters.city) return;
                
                // Apply price filter
                if (bh.minPrice > filters.maxPrice) return;
                
                // ✅ NEW: FILTER BY AMENITIES
                if (filters.amenities.length > 0) {
                    // Check if boarding house has ALL selected amenities
                    const hasAllAmenities = filters.amenities.every(amenity => {
                        const amenityKey = 'has_' + amenity;
                        return bh[amenityKey] === 1;
                    });
                    
                    if (!hasAllAmenities) return; // Skip if doesn't have all selected amenities
                }

                count++;

                const markerHtml = `
                    <div style="
                        background: linear-gradient(135deg, #3b82f6 0%, #1e40af 100%);
                        color: white;
                        width: 40px;
                        height: 40px;
                        border-radius: 50%;
                        display: flex;
                        align-items: center;
                        justify-content: center;
                        font-weight: 700;
                        font-size: 1rem;
                        border: 3px solid white;
                        box-shadow: 0 2px 8px rgba(0,0,0,0.2);
                    ">
                        ${count}
                    </div>
                `;

                const icon = L.divIcon({
                    html: markerHtml,
                    className: 'custom-marker',
                    iconSize: [40, 40],
                    iconAnchor: [20, 20],
                    popupAnchor: [0, -20]
                });

                const marker = L.marker([bh.lat, bh.lng], {
                    icon: icon,
                    title: bh.name
                }).bindPopup(`
                    <div style="padding: 16px; max-width: 280px; font-family: -apple-system, BlinkMacSystemFont, 'Segoe UI', Roboto, sans-serif;">
                        <h3 style="font-size: 1.125rem; font-weight: 700; margin-bottom: 12px; color: #1f2937;">${bh.name}</h3>
                        <p style="font-size: 0.875rem; margin-bottom: 8px; color: #6b7280;">
                            <i class="bi bi-geo-alt"></i> ${bh.address}, ${bh.city}
                        </p>
                        <p style="font-size: 0.875rem; margin-bottom: 8px; color: #6b7280;">
                            <i class="bi bi-door-closed"></i> ${bh.rooms} rooms available
                        </p>
                        <p style="font-size: 0.875rem; margin-bottom: 8px; color: #6b7280;">
                            <i class="bi bi-cash-coin"></i> ₱${bh.minPrice.toLocaleString()} - ₱${bh.maxPrice.toLocaleString()}/month
                        </p>
                        <p style="font-size: 0.875rem; margin-bottom: 16px; color: #6b7280;">
                            <i class="bi bi-telephone"></i> ${bh.contact}
                        </p>
                        <button onclick="contactBH('${bh.contact}')"
                            style="width:100%; padding:10px; background:#3b82f6; color:white;
                                border:none; border-radius:8px; font-weight:600; margin-bottom:8px;">
                            <i class="bi bi-whatsapp"></i> Contact via WhatsApp
                        </button>

                        <button onclick="goToSearch()"
                            style="width:100%; padding:10px; background:#10b981; color:white;
                                border:none; border-radius:8px; font-weight:600;">
                            🔍 View Matching Rooms
                        </button>
                    </div>
                `);

                markerLayer.addLayer(marker);
                markers.push(marker);
            });

            document.getElementById('resultCount').textContent = count;

            if (markers.length > 1) {
                map.fitBounds(markerLayer.getBounds().pad(0.1));
            } else if (markers.length === 1) {
                map.setView([markers[0].getLatLng().lat, markers[0].getLatLng().lng], 15);
            }

            console.log(`✅ Displaying ${count} markers`);
        }

        document.getElementById('cityFilter').addEventListener('change', function() {
            filters.city = this.value;
            console.log('📍 City filter changed to:', filters.city);
            displayMarkers();
        });

        document.getElementById('priceFilter').addEventListener('input', function() {
            filters.maxPrice = parseInt(this.value);
            document.getElementById('priceDisplay').textContent = parseInt(this.value).toLocaleString();
            displayMarkers();
        });

        document.querySelectorAll('input[name="statusFilter"]').forEach(radio => {
            radio.addEventListener('change', function() {
                filters.status = this.value;
                displayMarkers();
            });
        });

        document.querySelectorAll('.amenityFilter').forEach(checkbox => {
            checkbox.addEventListener('change', function() {
                if (this.checked) {
                    filters.amenities.push(this.value);
                } else {
                    filters.amenities = filters.amenities.filter(a => a !== this.value);
                }
                console.log('🏷️ Amenities filter:', filters.amenities);
                displayMarkers();
            });
        });

        function resetFilters() {
            const firstCity = '<?php echo !empty($cities) ? htmlspecialchars($cities[0]) : ''; ?>';
            filters = {
                city: firstCity,
                maxPrice: <?php echo $maxPrice; ?>,
                status: '',
                amenities: []
            };
            
            document.getElementById('cityFilter').value = firstCity;
            document.getElementById('priceFilter').value = <?php echo $maxPrice; ?>;
            document.getElementById('priceDisplay').textContent = '<?php echo number_format($maxPrice); ?>';
            document.querySelectorAll('.amenityFilter').forEach(c => c.checked = false);
            document.querySelector('input[name="statusFilter"][value=""]').checked = true;
            
            displayMarkers();
            console.log('✅ Filters reset');
        }

        function contactBH(phone) {
            const message = `Hi, I'm interested in your boarding house from BH FINDER!`;
            const encoded = encodeURIComponent(message);
            window.open(`https://wa.me/${phone.replace(/[^0-9]/g, '')}?text=${encoded}`, '_blank');
        }

        function goToSearch() {
            if (!filters.city || filters.city.trim() === '') {
                alert('⚠️ Please select a city first');
                return;
            }
            
            console.log('🚀 Redirecting with city:', filters.city);
            
            const params = new URLSearchParams({
                city: filters.city,
                max_budget: filters.maxPrice,
                wifi: filters.amenities.includes('wifi') ? 1 : 0,
                ac: filters.amenities.includes('ac') ? 1 : 0,
                bathroom: filters.amenities.includes('bathroom') ? 1 : 0,
                kitchen: filters.amenities.includes('kitchen') ? 1 : 0,
                parking: filters.amenities.includes('parking') ? 1 : 0
            });

            const url = '../search_results.php?' + params.toString();
            console.log('✅ Full URL:', url);
            window.location.href = url;
        }
    </script>

</body>
</html>
/**
 * ==========================================================
 * BH FINDER - Location Picker for Owners (LEAFLET VERSION)
 * ==========================================================
 * FIXED VERSION - Uses local proxy to avoid CORS errors
 * Handles Leaflet + OpenStreetMap location selection
 * Features: Autocomplete + GPS + Map Display
 * NO API KEY NEEDED - 100% FREE!
 * Save this as: js/map-location-picker.js
 * ----------------------------------------------------------
 */

let map;
let marker;
let resultsList; // Store results list reference

// Default center (Tandag, Caraga, PH)
const DEFAULT_CENTER = { lat: 8.4694, lng: 126.2383 };

/**
 * Initialize the location picker
 * Call this when page loads
 */
function initLocationPicker() {
    console.log('🚀 Initializing Location Picker (Leaflet)...');
    
    // Initialize map
    initMap();
    
    // Initialize address search
    initAddressSearch();
    
    // Initialize GPS button
    initGPSButton();
    
    // Prevent form submission if no coordinates
    setupFormValidation();
}

/**
 * Initialize Leaflet Map
 */
function initMap() {
    const mapElement = document.getElementById('location_map');
    
    if (!mapElement) {
        console.error('❌ Map element not found');
        return;
    }

    console.log('✅ Map element found');

    // Initialize Leaflet map
    map = L.map('location_map').setView([DEFAULT_CENTER.lat, DEFAULT_CENTER.lng], 15);

    // Add OpenStreetMap tiles (FREE - no API key needed!)
    L.tileLayer('https://{s}.tile.openstreetmap.org/{z}/{x}/{y}.png', {
        attribution: '© OpenStreetMap contributors',
        maxZoom: 19
    }).addTo(map);

    console.log('✅ Map initialized at', DEFAULT_CENTER);

    // Create initial marker
    marker = L.marker([DEFAULT_CENTER.lat, DEFAULT_CENTER.lng], {
        draggable: true,
        title: 'Your Boarding House Location'
    }).addTo(map);

    console.log('✅ Initial marker created');

    // Update coordinates when marker is dragged
    marker.on('dragend', function() {
        const pos = marker.getLatLng();
        const lat = pos.lat;
        const lng = pos.lng;
        
        console.log('📍 Marker dragged to:', lat, lng);
        updateCoordinates(lat, lng);
    });

    // Update marker when map is clicked
    map.on('click', function(e) {
        const lat = e.latlng.lat;
        const lng = e.latlng.lng;
        
        console.log('📍 Map clicked at:', lat, lng);
        
        marker.setLatLng([lat, lng]);
        map.panTo([lat, lng]);
        updateCoordinates(lat, lng);
    });

    console.log('✅ Map listeners attached');
}

/**
 * Update latitude and longitude in BOTH hidden and display fields
 */
function updateCoordinates(lat, lng) {
    console.log('📌 Updating coordinates:', lat, lng);
    
    // Update HIDDEN fields (these are sent to server)
    const latHidden = document.getElementById('latitude');
    const lngHidden = document.getElementById('longitude');
    
    if (latHidden) {
        latHidden.value = lat.toFixed(8);
        console.log('✅ Hidden latitude updated:', latHidden.value);
    } else {
        console.error('❌ Hidden latitude field not found');
    }
    
    if (lngHidden) {
        lngHidden.value = lng.toFixed(8);
        console.log('✅ Hidden longitude updated:', lngHidden.value);
    } else {
        console.error('❌ Hidden longitude field not found');
    }

    // Update DISPLAY fields (these show to user)
    const latDisplay = document.getElementById('latitude_display');
    const lngDisplay = document.getElementById('longitude_display');
    
    if (latDisplay) {
        latDisplay.value = lat.toFixed(8);
    }
    
    if (lngDisplay) {
        lngDisplay.value = lng.toFixed(8);
    }

    // Show status
    showStatus('✅ Location set successfully!', 'success');
}

/**
 * Initialize Address Search using LOCAL PROXY (Fixes CORS!)
 */
function initAddressSearch() {
    const input = document.getElementById('address_input');
    
    if (!input) {
        console.error('❌ Address input not found');
        return;
    }

    console.log('✅ Address input found');

    let searchTimeout;
    resultsList = document.createElement('div');
    resultsList.id = 'search_results_list';
    resultsList.style.cssText = `
        position: absolute;
        background: white;
        border: 1px solid #e9ecef;
        border-top: none;
        border-radius: 0 0 8px 8px;
        max-width: 100%;
        z-index: 1000;
        max-height: 200px;
        overflow-y: auto;
        display: none;
        width: 100%;
        box-shadow: 0 4px 6px rgba(0,0,0,0.1);
    `;
    
    // Ensure parent has position: relative
    const wrapper = input.parentElement;
    if (wrapper) {
        wrapper.style.position = 'relative';
        wrapper.appendChild(resultsList);
    }

    input.addEventListener('input', function() {
        clearTimeout(searchTimeout);
        const query = this.value.trim();

        if (query.length < 3) {
            resultsList.innerHTML = '';
            resultsList.style.display = 'none';
            return;
        }

        searchTimeout = setTimeout(() => {
            console.log('🔍 Searching for:', query);

            // Use LOCAL PROXY instead of direct API call (FIXES CORS!)
            const proxyUrl = new URL('nominatim-proxy.php', window.location.origin + window.location.pathname);
            fetch(`../nominatim-proxy.php?q=${encodeURIComponent(query)}&countrycodes=ph&limit=5`)
                .then(response => {
                    if (!response.ok) throw new Error(`HTTP error! status: ${response.status}`);
                    return response.json();
                })
                .then(results => {
                    console.log('Found', results.length, 'results');
                    resultsList.innerHTML = '';
                    if (results.length === 0) {
                        resultsList.innerHTML = '<div style="padding: 12px; color: #999; font-size: 0.9rem;">No results found</div>';
                        resultsList.style.display = 'block';
                        return;
                    }

                    results.forEach(result => {
                        const div = document.createElement('div');
                        div.className = 'search-result-item';
                        div.style.cssText = `
                            padding: 12px;
                            border-bottom: 1px solid #e9ecef;
                            cursor: pointer;
                            font-size: 0.95rem;
                            transition: background 0.2s;
                        `;
                        div.innerHTML = `<strong>${escapeHtml(result.display_name)}</strong>`;
                        
                        div.addEventListener('mouseenter', () => {
                            div.style.backgroundColor = '#f8f9fa';
                            div.style.borderLeft = '3px solid #667eea';
                            div.style.paddingLeft = '9px';
                        });
                        
                        div.addEventListener('mouseleave', () => {
                            div.style.backgroundColor = 'transparent';
                            div.style.borderLeft = 'none';
                            div.style.paddingLeft = '12px';
                        });

                        div.addEventListener('click', () => {
                            console.log('📍 Place selected:', result.display_name);
                            
                            const lat = parseFloat(result.lat);
                            const lng = parseFloat(result.lon);

                            // Update marker
                            marker.setLatLng([lat, lng]);
                            map.panTo([lat, lng]);
                            map.setZoom(17);

                            // Update address field
                            // Update address field
                            input.value = result.display_name;

                            // 🆕 NEW: Auto-fill the main Address field with FULL address
                            const mainAddressField = document.querySelector('input[name="address"]');
                            if (mainAddressField) {
                                mainAddressField.value = result.display_name;
                            }

                            // Update coordinates
                            updateCoordinates(lat, lng);

                            // Hide results
                            resultsList.style.display = 'none';

                            showStatus('✅ Location selected successfully!', 'success');
                        });

                        resultsList.appendChild(div);
                    });

                    resultsList.style.display = 'block';
                })
                .catch(error => {
                    console.error('❌ Search error:', error);
                    showStatus('⚠️ Search error. Please try again.', 'warning');
                });
        }, 500);
    });

    // Close results when clicking outside
    document.addEventListener('click', (e) => {
        // Close if clicking outside input and results list
        if (e.target !== input && !resultsList.contains(e.target)) {
            resultsList.style.display = 'none';
        }
    });

    console.log('✅ Address search initialized');
}

/**
 * Escape HTML to prevent XSS
 */
function escapeHtml(text) {
    const div = document.createElement('div');
    div.textContent = text;
    return div.innerHTML;
}

/**
 * Initialize GPS Current Location Button
 */
function initGPSButton() {
    const btn = document.getElementById('btn_current_location');
    
    if (!btn) {
        console.error('❌ GPS button not found');
        return;
    }

    console.log('✅ GPS button found');

    btn.addEventListener('click', (e) => {
        e.preventDefault();
        
        btn.disabled = true;
        btn.textContent = '📍 Getting location...';

        console.log('📍 Getting GPS location...');

        if (navigator.geolocation) {
            navigator.geolocation.getCurrentPosition(
                (position) => {
                    const lat = position.coords.latitude;
                    const lng = position.coords.longitude;

                    console.log('✅ GPS location received:', lat, lng);

                    // Update marker
                    marker.setLatLng([lat, lng]);
                    map.panTo([lat, lng]);
                    map.setZoom(17);

                    // Update coordinates
                    updateCoordinates(lat, lng);

                    showStatus('✅ Current location detected!', 'success');
                    btn.disabled = false;
                    btn.textContent = '📍 Use My Current Location';
                },
                (error) => {
                    console.error('❌ Geolocation error:', error);
                    showStatus('❌ Could not get location. Please allow access.', 'danger');
                    btn.disabled = false;
                    btn.textContent = '📍 Use My Current Location';
                }
            );
        } else {
            console.error('❌ Geolocation not supported');
            showStatus('❌ Geolocation not supported by your browser', 'danger');
            btn.disabled = false;
            btn.textContent = '📍 Use My Current Location';
        }
    });

    console.log('✅ GPS button initialized');
}

/**
 * Show status message to user
 */
function showStatus(message, type = 'info') {
    const statusDiv = document.getElementById('location_status');
    
    if (!statusDiv) {
        console.warn('⚠️ Status div not found');
        return;
    }

    const alertClass = `alert alert-${type} alert-dismissible fade show`;
    statusDiv.innerHTML = `
        <div class="${alertClass}" role="alert">
            ${message}
            <button type="button" class="btn-close" data-bs-dismiss="alert"></button>
        </div>
    `;
}

/**
 * Setup form validation - prevent submit without coordinates
 */
function setupFormValidation() {
    const form = document.querySelector('form');
    
    if (!form) {
        console.warn('⚠️ Form not found');
        return;
    }

    form.addEventListener('submit', (e) => {
        const latField = document.getElementById('latitude');
        const lngField = document.getElementById('longitude');

        console.log('🔍 Form submission - Checking coordinates...');
        console.log('Latitude field value:', latField ? latField.value : 'NOT FOUND');
        console.log('Longitude field value:', lngField ? lngField.value : 'NOT FOUND');

        // Check if coordinates are set
        if (!latField || !latField.value || !lngField || !lngField.value) {
            e.preventDefault();
            alert('❌ Please select a location on the map before submitting!');
            console.error('❌ Form submission blocked - missing coordinates');
            return false;
        }

        // Validate coordinates are numbers
        const lat = parseFloat(latField.value);
        const lng = parseFloat(lngField.value);

        if (isNaN(lat) || isNaN(lng)) {
            e.preventDefault();
            alert('❌ Invalid coordinates. Please select a location on the map.');
            console.error('❌ Form submission blocked - invalid coordinate format');
            return false;
        }

        console.log('✅ Form validation passed. Submitting with coordinates:', lat, lng);
    });

    console.log('✅ Form validation attached');
}

/**
 * Populate existing coordinates (for edit mode)
 */
function populateExistingLocation(lat, lng, address) {
    if (lat && lng) {
        const position = [parseFloat(lat), parseFloat(lng)];
        
        marker.setLatLng(position);
        map.panTo(position);
        map.setZoom(17);
        
        updateCoordinates(lat, lng);
        
        if (address) {
            const addressInput = document.getElementById('address_input');
            if (addressInput) {
                addressInput.value = address;
            }
        }

        console.log('✅ Loaded existing location:', lat, lng);
    }
}

/**
 * Initialize when page loads
 */
document.addEventListener('DOMContentLoaded', () => {
    console.log('🌍 DOM Content Loaded - Starting initialization...');
    
    // Add Leaflet CSS and JS if not already loaded
    if (!window.L) {
        console.error('❌ Leaflet library not loaded. Please add Leaflet to your HTML head:');
        console.error('<link rel="stylesheet" href="https://cdnjs.cloudflare.com/ajax/libs/leaflet/1.9.4/leaflet.min.css" />');
        console.error('<script src="https://cdnjs.cloudflare.com/ajax/libs/leaflet/1.9.4/leaflet.min.js"></script>');
        return;
    }
    
    initLocationPicker();
    
    // If editing (existing coordinates), load them
    const latField = document.getElementById('latitude');
    const lngField = document.getElementById('longitude');
    
    if (latField && lngField && latField.value && lngField.value) {
        const lat = parseFloat(latField.value);
        const lng = parseFloat(lngField.value);
        console.log('📍 Loading existing coordinates for edit:', lat, lng);
        
        // Wait for map to initialize, then load coordinates
        setTimeout(() => {
            populateExistingLocation(lat, lng, '');
        }, 1000);
    }
});
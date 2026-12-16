<?php
/**
 * ==========================================================
 * BH FINDER - Location Picker Component (LEAFLET VERSION)
 * ==========================================================
 * Include this in owner/add_boarding_house.php and edit
 * NO API KEY NEEDED - 100% FREE!
 * ----------------------------------------------------------
 */
?>

<!-- Leaflet CSS & JS (Add to your <head> if not already there) -->
<link rel="stylesheet" href="https://cdnjs.cloudflare.com/ajax/libs/leaflet/1.9.4/leaflet.min.css" />
<script src="https://cdnjs.cloudflare.com/ajax/libs/leaflet/1.9.4/leaflet.min.js"></script>

<div class="location-picker-section" style="margin-top: 30px; padding: 25px; background: #f8f9fa; border-radius: 12px; border-left: 5px solid #667eea;">
    
    <h4 style="color: #667eea; font-weight: 700; margin-bottom: 20px;">
        📍 Select Location on Map
    </h4>

    <!-- Address Input with Autocomplete -->
    <div class="form-group mb-3">
        <label for="address_input" class="form-label">📍 Address (Type to search)</label>
        <input 
            type="text" 
            id="address_input" 
            class="form-control" 
            placeholder="e.g., 123 Main St, San Miguel"
            style="padding: 12px; border: 2px solid #e9ecef; border-radius: 8px; font-size: 1rem;"
        >
        <small class="text-muted">Start typing your address - suggestions will appear</small>
    </div>

    <!-- GPS Current Location Button -->
    <div class="mb-3">
        <button 
            type="button" 
            id="btn_current_location" 
            class="btn btn-outline-primary"
            style="padding: 10px 20px; font-weight: 600;"
        >
            📍 Use My Current Location
        </button>
        <small class="text-muted d-block mt-2">Or click the button above to auto-detect your location</small>
    </div>

    <!-- Map Display -->
    <div 
        id="location_map" 
        style="width: 100%; height: 400px; border-radius: 8px; border: 2px solid #e9ecef; margin: 20px 0;"
    ></div>

    <!-- Hidden Fields for Form Submission (WILL BE FILLED BY JAVASCRIPT) -->
    <input 
        type="hidden" 
        id="latitude" 
        name="latitude"
    >
    <input 
        type="hidden" 
        id="longitude" 
        name="longitude"
    >

    <!-- Coordinates Display (Read-only, for user reference only) -->
    <div class="row mt-3">
        <div class="col-md-6">
            <div class="form-group">
                <label for="latitude_display" class="form-label">Latitude</label>
                <input 
                    type="text" 
                    id="latitude_display" 
                    class="form-control" 
                    readonly
                    placeholder="Will auto-fill"
                    style="background: #f8f9fa; cursor: not-allowed;"
                >
            </div>
        </div>
        <div class="col-md-6">
            <div class="form-group">
                <label for="longitude_display" class="form-label">Longitude</label>
                <input 
                    type="text" 
                    id="longitude_display" 
                    class="form-control" 
                    readonly
                    placeholder="Will auto-fill"
                    style="background: #f8f9fa; cursor: not-allowed;"
                >
            </div>
        </div>
    </div>

    <!-- Status Messages -->
    <div id="location_status" style="margin-top: 15px;"></div>

</div>

<style>
    /* Autocomplete Dropdown Styling */
    .pac-container {
        background-color: #fff;
        z-index: 20;
        border-radius: 8px;
        box-shadow: 0 2px 10px rgba(0,0,0,0.1);
    }

    .pac-item {
        padding: 12px;
        border-bottom: 1px solid #e9ecef;
        cursor: pointer;
        font-size: 0.95rem;
    }

    .pac-item:hover {
        background-color: #f8f9fa;
        border-left: 3px solid #667eea;
    }

    .pac-matched {
        font-weight: 600;
        color: #667eea;
    }

    /* Map Marker Styling */
    .map-marker-label {
        background-color: #667eea;
        color: white;
        padding: 8px 12px;
        border-radius: 20px;
        font-weight: 600;
        font-size: 0.9rem;
    }

    /* Location Picker Section */
    .location-picker-section {
        transition: all 0.3s ease;
    }

    .location-picker-section:hover {
        box-shadow: 0 4px 15px rgba(102, 126, 234, 0.1);
    }

    /* Leaflet specific styles */
    .leaflet-container {
        background: #f0f0f0;
        font-family: 'Segoe UI', Tahoma, Geneva, Verdana, sans-serif;
    }

    .leaflet-control-attribution {
        font-size: 0.75rem;
    }
</style>

<!-- Load the location picker JavaScript -->
<script src="../js/map-location-picker.js"></script>
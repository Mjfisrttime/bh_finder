<?php

declare(strict_types=1);

use App\Http\Controllers\Api\AdminAiController;
use App\Http\Controllers\Api\AdminBoardingHouseController;
use App\Http\Controllers\Api\AdminDashboardController;
use App\Http\Controllers\Api\AdminOwnerController;
use App\Http\Controllers\Api\AdminRoomController;
use App\Http\Controllers\Api\AuthController;
use App\Http\Controllers\Api\GeocodeController;
use App\Http\Controllers\Api\MapController;
use App\Http\Controllers\Api\OwnerBoardingHouseController;
use App\Http\Controllers\Api\OwnerDashboardController;
use App\Http\Controllers\Api\OwnerPricingController;
use App\Http\Controllers\Api\OwnerRoomController;
use App\Http\Controllers\Api\PublicController;
use Illuminate\Support\Facades\Route;

/*
|--------------------------------------------------------------------------
| Health Check (Used by Render / Cloud Load Balancers)
|--------------------------------------------------------------------------
*/
Route::get('/health', static fn () => response()->json([
    'success' => true,
    'status' => 'ok',
    'service' => 'bh-finder-api',
]));

/*
|--------------------------------------------------------------------------
| Authentication Routes
|--------------------------------------------------------------------------
*/
Route::get('/user', [AuthController::class, 'me'])->middleware('auth:sanctum');

Route::prefix('auth')->group(function (): void {
    Route::post('/register', [AuthController::class, 'register'])
        ->middleware('throttle:auth-register');
    Route::post('/login', [AuthController::class, 'login'])
        ->middleware('throttle:auth-login');

    Route::middleware('auth:sanctum')->group(function (): void {
        Route::post('/logout', [AuthController::class, 'logout']);
        Route::get('/me', [AuthController::class, 'me']);
        Route::match(['put', 'patch'], '/profile', [AuthController::class, 'updateProfile'])
            ->middleware('throttle:auth-profile');
        Route::put('/password', [AuthController::class, 'updatePassword'])
            ->middleware('throttle:auth-password');
    });
});

/*
|--------------------------------------------------------------------------
| Public Discovery, AI Search, Map & Geocoding Routes
|--------------------------------------------------------------------------
*/
Route::get('/cities', [PublicController::class, 'cities']);
Route::get('/rooms/photos/{filename}', [PublicController::class, 'roomPhoto']);
Route::match(['get', 'post'], '/rooms/search', [PublicController::class, 'search'])
    ->middleware('throttle:rooms-search');
Route::post('/rooms/{room}/click', [PublicController::class, 'logClick'])
    ->whereNumber('room')
    ->middleware('throttle:rooms-click');
Route::get('/map/boarding-houses', [MapController::class, 'boardingHouses']);
Route::get('/geocode/search', [GeocodeController::class, 'search'])
    ->middleware('throttle:geocode-search');

/*
|--------------------------------------------------------------------------
| Owner Portal Routes (Sanctum + role:owner)
|--------------------------------------------------------------------------
*/
Route::prefix('owner')
    ->middleware(['auth:sanctum', 'role:owner'])
    ->group(function (): void {
        Route::get('/dashboard', [OwnerDashboardController::class, 'index']);

        Route::get('/boarding-houses', [OwnerBoardingHouseController::class, 'index']);
        Route::post('/boarding-houses', [OwnerBoardingHouseController::class, 'store']);
        Route::get('/boarding-houses/{boardingHouse}', [OwnerBoardingHouseController::class, 'show'])
            ->whereNumber('boardingHouse');
        Route::put('/boarding-houses/{boardingHouse}', [OwnerBoardingHouseController::class, 'update'])
            ->whereNumber('boardingHouse');
        Route::delete('/boarding-houses/{boardingHouse}', [OwnerBoardingHouseController::class, 'destroy'])
            ->whereNumber('boardingHouse');

        Route::get('/boarding-houses/{boardingHouse}/rooms', [OwnerRoomController::class, 'index'])
            ->whereNumber('boardingHouse');
        Route::post('/boarding-houses/{boardingHouse}/rooms', [OwnerRoomController::class, 'store'])
            ->whereNumber('boardingHouse');

        Route::get('/rooms/{room}', [OwnerRoomController::class, 'show'])
            ->whereNumber('room');
        Route::match(['put', 'post'], '/rooms/{room}', [OwnerRoomController::class, 'update'])
            ->whereNumber('room');
        Route::delete('/rooms/{room}', [OwnerRoomController::class, 'destroy'])
            ->whereNumber('room');

        Route::post('/price-preview', [OwnerPricingController::class, 'preview']);
        Route::get('/pricing-insights', [OwnerPricingController::class, 'insights']);
    });

/*
|--------------------------------------------------------------------------
| Admin Portal Routes (Sanctum + role:admin)
|--------------------------------------------------------------------------
*/
Route::prefix('admin')
    ->middleware(['auth:sanctum', 'role:admin'])
    ->group(function (): void {
        Route::get('/dashboard', [AdminDashboardController::class, 'index']);
        Route::get('/owners', [AdminOwnerController::class, 'index']);

        Route::get('/boarding-houses', [AdminBoardingHouseController::class, 'index']);
        Route::post('/boarding-houses', [AdminBoardingHouseController::class, 'store']);
        Route::get('/boarding-houses/{boardingHouse}', [AdminBoardingHouseController::class, 'show'])
            ->whereNumber('boardingHouse');
        Route::put('/boarding-houses/{boardingHouse}', [AdminBoardingHouseController::class, 'update'])
            ->whereNumber('boardingHouse');
        Route::delete('/boarding-houses/{boardingHouse}', [AdminBoardingHouseController::class, 'destroy'])
            ->whereNumber('boardingHouse');

        Route::get('/rooms', [AdminRoomController::class, 'indexAll']);
        Route::get('/boarding-houses/{boardingHouse}/rooms', [AdminRoomController::class, 'indexByBoardingHouse'])
            ->whereNumber('boardingHouse');
        Route::post('/boarding-houses/{boardingHouse}/rooms', [AdminRoomController::class, 'store'])
            ->whereNumber('boardingHouse');

        Route::get('/rooms/{room}', [AdminRoomController::class, 'show'])
            ->whereNumber('room');
        Route::match(['put', 'post'], '/rooms/{room}', [AdminRoomController::class, 'update'])
            ->whereNumber('room');
        Route::delete('/rooms/{room}', [AdminRoomController::class, 'destroy'])
            ->whereNumber('room');

        Route::get('/ai/status', [AdminAiController::class, 'status']);
        Route::post('/ai/train', [AdminAiController::class, 'train']);
    });

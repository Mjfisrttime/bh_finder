<?php

namespace App\Providers;

use App\Models\BoardingHouse;
use App\Models\Room;
use App\Policies\BoardingHousePolicy;
use App\Policies\RoomPolicy;
use Illuminate\Cache\RateLimiting\Limit;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Gate;
use Illuminate\Support\Facades\RateLimiter;
use Illuminate\Support\ServiceProvider;

class AppServiceProvider extends ServiceProvider
{
    /**
     * Register any application services.
     */
    public function register(): void
    {
        //
    }

    /**
     * Bootstrap any application services.
     */
    public function boot(): void
    {
        Gate::policy(BoardingHouse::class, BoardingHousePolicy::class);
        Gate::policy(Room::class, RoomPolicy::class);

        RateLimiter::for('auth-register', fn (Request $request): Limit => Limit::perMinute(10)->by($request->ip()));
        RateLimiter::for('auth-login', fn (Request $request): Limit => Limit::perMinute(10)->by($request->ip()));
        RateLimiter::for('auth-profile', fn (Request $request): Limit => Limit::perMinute(20)->by(
            $request->user() ? 'user:'.$request->user()->id : 'ip:'.$request->ip()
        ));
        RateLimiter::for('auth-password', fn (Request $request): Limit => Limit::perMinute(10)->by(
            $request->user() ? 'user:'.$request->user()->id : 'ip:'.$request->ip()
        ));
        RateLimiter::for('rooms-search', fn (Request $request): Limit => Limit::perMinute(60)->by($request->ip()));
        RateLimiter::for('rooms-click', fn (Request $request): Limit => Limit::perMinute(30)->by($request->ip()));
        RateLimiter::for('geocode-search', fn (Request $request): Limit => Limit::perMinute(20)->by($request->ip()));
    }
}

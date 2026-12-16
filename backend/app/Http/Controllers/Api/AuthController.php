<?php

declare(strict_types=1);

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Requests\Auth\LoginRequest;
use App\Http\Requests\Auth\RegisterRequest;
use App\Http\Requests\Auth\UpdatePasswordRequest;
use App\Http\Requests\Auth\UpdateProfileRequest;
use App\Models\User;
use App\Support\ApiResponse;
use Illuminate\Database\UniqueConstraintViolationException;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Hash;
use Illuminate\Validation\ValidationException;
use Laravel\Sanctum\PersonalAccessToken;

class AuthController extends Controller
{
    public function register(RegisterRequest $request): JsonResponse
    {
        $validated = $request->validated();

        // Hardcode role='owner' outside $fillable to prevent privilege escalation via mass assignment.
        $user = new User([
            'email' => $validated['email'],
            'full_name' => $validated['full_name'],
            'phone' => $validated['phone'] ?? null,
            'password' => Hash::make($validated['password']),
        ]);
        $user->role = 'owner';
        $user->save();

        $token = $user->createToken('auth-token')->plainTextToken;

        return ApiResponse::created([
            'user' => ApiResponse::user($user),
            'token' => $token,
        ], 'Registration successful.');
    }

    public function login(LoginRequest $request): JsonResponse
    {
        $validated = $request->validated();

        $user = User::query()
            ->whereRaw('LOWER(email) = ?', [strtolower($validated['email'])])
            ->first();

        if ($user === null || ! Hash::check($validated['password'], $user->password)) {
            return ApiResponse::error('Invalid email or password', 401);
        }

        $token = $user->createToken('auth-token')->plainTextToken;

        return ApiResponse::success([
            'user' => ApiResponse::user($user),
            'token' => $token,
        ], 'Login successful.');
    }

    public function logout(Request $request): JsonResponse
    {
        $token = $request->user()?->currentAccessToken();
        if ($token instanceof PersonalAccessToken) {
            $token->delete();
        }

        return ApiResponse::success(null, 'Logged out successfully.');
    }

    public function me(Request $request): JsonResponse
    {
        /** @var User $user */
        $user = $request->user();

        return ApiResponse::success([
            'user' => ApiResponse::user($user),
        ], 'Authenticated user retrieved.');
    }

    public function updateProfile(UpdateProfileRequest $request): JsonResponse
    {
        /** @var User $user */
        $user = $request->user();
        $validated = $request->validated();

        $user->full_name = $validated['full_name'];
        $user->email = $validated['email'];
        if ($request->isMethod('put') || array_key_exists('phone', $validated)) {
            $user->phone = $validated['phone'] ?? null;
        }

        try {
            $user->save();
        } catch (UniqueConstraintViolationException) {
            throw ValidationException::withMessages([
                'email' => ['The email has already been taken.'],
            ]);
        }

        /** @var User $freshUser */
        $freshUser = $user->fresh() ?? $user;

        return ApiResponse::success([
            'user' => ApiResponse::user($freshUser),
        ], 'Profile updated successfully.');
    }

    public function updatePassword(UpdatePasswordRequest $request): JsonResponse
    {
        /** @var User $user */
        $user = $request->user();
        $validated = $request->validated();
        $currentToken = $user->currentAccessToken();

        DB::transaction(static function () use ($user, $validated, $currentToken): void {
            /** @var User $lockedUser */
            $lockedUser = User::query()
                ->whereKey($user->id)
                ->lockForUpdate()
                ->firstOrFail();

            if (! Hash::check($validated['current_password'], $lockedUser->password)) {
                throw ValidationException::withMessages([
                    'current_password' => ['The current password is incorrect.'],
                ]);
            }

            $lockedUser->password = Hash::make($validated['password']);
            $lockedUser->save();

            if ($currentToken instanceof PersonalAccessToken) {
                $lockedUser->tokens()->where('id', '!=', $currentToken->id)->delete();
            } else {
                $lockedUser->tokens()->delete();
            }
        });

        return ApiResponse::success(null, 'Password updated successfully.');
    }
}

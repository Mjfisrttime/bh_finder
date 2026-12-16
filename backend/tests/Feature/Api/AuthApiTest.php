<?php

declare(strict_types=1);

namespace Tests\Feature\Api;

use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Cache;
use Illuminate\Support\Facades\Hash;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class AuthApiTest extends TestCase
{
    use RefreshDatabase;

    public function test_register_creates_owner_and_ignores_injected_admin_role(): void
    {
        $response = $this->postJson('/api/auth/register', [
            'email' => 'NewOwner@Example.com',
            'full_name' => 'Maria Clara',
            'phone' => '09171234567',
            'password' => 'secret123',
            'password_confirmation' => 'secret123',
            'role' => 'admin', // Must be completely ignored!
        ]);

        $response->assertCreated()
            ->assertJsonPath('success', true)
            ->assertJsonPath('data.user.email', 'newowner@example.com')
            ->assertJsonPath('data.user.full_name', 'Maria Clara')
            ->assertJsonPath('data.user.phone', '09171234567')
            ->assertJsonPath('data.user.role', 'owner')
            ->assertJsonStructure([
                'success',
                'message',
                'data' => [
                    'user' => ['id', 'email', 'full_name', 'phone', 'role', 'created_at'],
                    'token',
                ],
            ]);

        $user = User::query()->where('email', 'newowner@example.com')->firstOrFail();
        $this->assertSame('owner', $user->role);
        $this->assertTrue(Hash::check('secret123', $user->password));

        $token = $response->json('data.token');
        $this->withToken($token)
            ->getJson('/api/auth/me')
            ->assertOk()
            ->assertJsonPath('data.user.email', 'newowner@example.com')
            ->assertJsonPath('data.user.role', 'owner');
    }

    public function test_register_validation_returns_422_envelope(): void
    {
        User::factory()->create(['email' => 'taken@example.com']);

        $response = $this->postJson('/api/auth/register', [
            'email' => 'taken@example.com',
            'full_name' => '',
            'phone' => 'abc',
            'password' => '123',
            'password_confirmation' => 'mismatch',
        ]);

        $response->assertStatus(422)
            ->assertJsonPath('success', false)
            ->assertJsonPath('message', 'Validation failed')
            ->assertJsonValidationErrors(['email', 'full_name', 'phone', 'password']);
    }

    public function test_login_succeeds_with_valid_credentials_and_legacy_bcrypt_hash(): void
    {
        // Legacy PHP password_hash('password', PASSWORD_BCRYPT) $2y$10$ hash
        $legacyHash = '$2y$10$92IXUNpkjO0rOQ5byMi.Ye4oKoEa3Ro9llC/.og/at2.uheWG/igi';

        $user = User::factory()->owner()->create([
            'email' => 'juan.delacruz@email.com',
            'full_name' => 'Juan Dela Cruz',
        ]);

        // Write raw legacy bcrypt hash directly to DB to emulate migrated row
        User::query()->where('id', $user->id)->update(['password' => $legacyHash]);

        $response = $this->postJson('/api/auth/login', [
            'email' => 'juan.delacruz@email.com',
            'password' => 'password',
        ]);

        $response->assertOk()
            ->assertJsonPath('success', true)
            ->assertJsonPath('data.user.id', $user->id)
            ->assertJsonPath('data.user.email', 'juan.delacruz@email.com')
            ->assertJsonPath('data.user.role', 'owner')
            ->assertJsonStructure(['data' => ['user', 'token']]);
    }

    public function test_login_fails_with_invalid_credentials(): void
    {
        User::factory()->owner()->create([
            'email' => 'owner@test.com',
            'password' => Hash::make('correct-password'),
        ]);

        $this->postJson('/api/auth/login', [
            'email' => 'owner@test.com',
            'password' => 'wrong-password',
        ])
            ->assertStatus(401)
            ->assertJsonPath('success', false)
            ->assertJsonPath('message', 'Invalid email or password');

        $this->postJson('/api/auth/login', [
            'email' => 'nonexistent@test.com',
            'password' => 'anything',
        ])
            ->assertStatus(401)
            ->assertJsonPath('success', false)
            ->assertJsonPath('message', 'Invalid email or password');
    }

    public function test_me_requires_authentication_and_logout_revokes_token(): void
    {
        $this->getJson('/api/auth/me')
            ->assertStatus(401)
            ->assertJsonPath('success', false);

        $user = User::factory()->owner()->create([
            'email' => 'logout.owner@test.com',
            'password' => Hash::make('secret123'),
        ]);

        $loginResponse = $this->postJson('/api/auth/login', [
            'email' => 'logout.owner@test.com',
            'password' => 'secret123',
        ]);

        $token = (string) $loginResponse->json('data.token');
        $this->assertDatabaseCount('personal_access_tokens', 1);

        $this->withToken($token)
            ->getJson('/api/auth/me')
            ->assertOk()
            ->assertJsonPath('data.user.id', $user->id);

        $this->withToken($token)
            ->postJson('/api/auth/logout')
            ->assertOk()
            ->assertJsonPath('success', true);

        $this->assertDatabaseCount('personal_access_tokens', 0);

        // Clear cached guard user so Sanctum re-validates the revoked token from DB
        $this->app['auth']->forgetGuards();

        $this->withToken($token)
            ->getJson('/api/auth/me')
            ->assertStatus(401)
            ->assertJsonPath('success', false);
    }

    public function test_password_max_72_and_transient_token_logout_guard(): void
    {
        $longPassword = str_repeat('a', 73);

        $this->postJson('/api/auth/register', [
            'email' => 'longpw@example.com',
            'full_name' => 'Long Password',
            'password' => $longPassword,
            'password_confirmation' => $longPassword,
        ])
            ->assertStatus(422)
            ->assertJsonValidationErrors(['password']);

        $this->postJson('/api/auth/login', [
            'email' => 'longpw@example.com',
            'password' => $longPassword,
        ])
            ->assertStatus(422)
            ->assertJsonValidationErrors(['password']);

        // Sanctum::actingAs attaches a TransientToken (not PersonalAccessToken); logout must succeed cleanly
        $user = User::factory()->owner()->create();
        Sanctum::actingAs($user);

        $this->postJson('/api/auth/logout')
            ->assertOk()
            ->assertJsonPath('success', true);
    }

    public function test_named_rate_limiters_isolate_rooms_search_from_auth_buckets(): void
    {
        Cache::flush();

        User::factory()->owner()->create([
            'email' => 'throttle.owner@example.com',
            'password' => Hash::make('secret123'),
        ]);

        // 12 consecutive /api/rooms/search requests must NOT exhaust auth-login or auth-register buckets
        for ($i = 0; $i < 12; $i++) {
            $this->getJson('/api/rooms/search?city=Tandag+City')
                ->assertOk();
        }

        $this->postJson('/api/auth/login', [
            'email' => 'throttle.owner@example.com',
            'password' => 'secret123',
        ])
            ->assertOk()
            ->assertJsonPath('success', true);

        $this->postJson('/api/auth/register', [
            'email' => 'fresh.owner@example.com',
            'full_name' => 'Fresh Owner',
            'phone' => '09171234567',
            'password' => 'secret123',
            'password_confirmation' => 'secret123',
        ])
            ->assertCreated()
            ->assertJsonPath('success', true);

        // Fresh bucket: 10 login attempts allowed, 11th returns 429 while /api/rooms/search still returns 200
        Cache::flush();

        for ($i = 0; $i < 10; $i++) {
            $this->postJson('/api/auth/login', [
                'email' => 'throttle.owner@example.com',
                'password' => 'wrong-password',
            ])->assertStatus(401);
        }

        $this->postJson('/api/auth/login', [
            'email' => 'throttle.owner@example.com',
            'password' => 'secret123',
        ])
            ->assertStatus(429)
            ->assertJsonPath('success', false);

        $this->getJson('/api/rooms/search?city=Tandag+City')
            ->assertOk()
            ->assertJsonPath('success', true);

        $this->postJson('/api/auth/register', [
            'email' => 'isolated.owner@example.com',
            'full_name' => 'Isolated Owner',
            'phone' => '09179876543',
            'password' => 'secret123',
            'password_confirmation' => 'secret123',
        ])
            ->assertCreated()
            ->assertJsonPath('success', true);
    }

    public function test_profile_and_password_endpoints_require_authentication(): void
    {
        $this->putJson('/api/auth/profile', [
            'full_name' => 'Guest User',
            'email' => 'guest@example.com',
        ])
            ->assertStatus(401)
            ->assertJsonPath('success', false);

        $this->patchJson('/api/auth/profile', [
            'full_name' => 'Guest User',
            'email' => 'guest@example.com',
        ])
            ->assertStatus(401)
            ->assertJsonPath('success', false);

        $this->putJson('/api/auth/password', [
            'current_password' => 'secret123',
            'password' => 'newsecret123',
            'password_confirmation' => 'newsecret123',
        ])
            ->assertStatus(401)
            ->assertJsonPath('success', false);
    }

    public function test_owner_and_admin_can_update_profile_clear_phone_and_keep_existing_email(): void
    {
        $owner = User::factory()->owner()->create([
            'full_name' => 'Original Owner',
            'email' => 'owner.profile@example.com',
            'phone' => '09171234567',
            'password' => Hash::make('ownerpass123'),
        ]);
        $originalPasswordHash = $owner->password;

        Sanctum::actingAs($owner);

        // Update name, email (with whitespace & uppercase), and phone
        $this->putJson('/api/auth/profile', [
            'full_name' => '  Updated Owner  ',
            'email' => '  Updated.Owner@Example.COM  ',
            'phone' => '  +63 917-555-1234  ',
        ])
            ->assertOk()
            ->assertJsonPath('success', true)
            ->assertJsonPath('message', 'Profile updated successfully.')
            ->assertJsonPath('data.user.id', $owner->id)
            ->assertJsonPath('data.user.full_name', 'Updated Owner')
            ->assertJsonPath('data.user.email', 'updated.owner@example.com')
            ->assertJsonPath('data.user.phone', '+63 917-555-1234')
            ->assertJsonPath('data.user.role', 'owner');

        $owner->refresh();
        $this->assertSame('Updated Owner', $owner->full_name);
        $this->assertSame('updated.owner@example.com', $owner->email);
        $this->assertSame('+63 917-555-1234', $owner->phone);
        $this->assertSame($originalPasswordHash, $owner->password);

        // Keep own existing email & clear phone to null via PATCH with empty string
        $this->patchJson('/api/auth/profile', [
            'full_name' => 'Updated Owner Again',
            'email' => 'UPDATED.OWNER@EXAMPLE.COM',
            'phone' => '   ',
        ])
            ->assertOk()
            ->assertJsonPath('success', true)
            ->assertJsonPath('data.user.full_name', 'Updated Owner Again')
            ->assertJsonPath('data.user.email', 'updated.owner@example.com')
            ->assertJsonPath('data.user.phone', null);

        $owner->refresh();
        $this->assertNull($owner->phone);

        // Admin can also update their profile and clear phone to null
        $admin = User::factory()->admin()->create([
            'full_name' => 'Original Admin',
            'email' => 'admin.profile@example.com',
            'phone' => '09181112222',
        ]);

        Sanctum::actingAs($admin);

        $this->putJson('/api/auth/profile', [
            'full_name' => 'Super Admin',
            'email' => 'admin.profile@example.com',
            'phone' => null,
        ])
            ->assertOk()
            ->assertJsonPath('success', true)
            ->assertJsonPath('data.user.id', $admin->id)
            ->assertJsonPath('data.user.full_name', 'Super Admin')
            ->assertJsonPath('data.user.email', 'admin.profile@example.com')
            ->assertJsonPath('data.user.phone', null)
            ->assertJsonPath('data.user.role', 'admin');

        $admin->refresh();
        $this->assertSame('Super Admin', $admin->full_name);
        $this->assertNull($admin->phone);
        $this->assertSame('admin', $admin->role);
    }

    public function test_profile_update_cannot_escalate_owner_role_or_overwrite_password(): void
    {
        $owner = User::factory()->owner()->create([
            'full_name' => 'Regular Owner',
            'email' => 'regular.owner@example.com',
            'password' => Hash::make('originalpass'),
        ]);

        Sanctum::actingAs($owner);

        $this->putJson('/api/auth/profile', [
            'full_name' => 'Still Owner',
            'email' => 'regular.owner@example.com',
            'phone' => '09171234567',
            'role' => 'admin',
            'password' => 'hackedpass123',
        ])
            ->assertOk()
            ->assertJsonPath('success', true)
            ->assertJsonPath('data.user.role', 'owner');

        $owner->refresh();
        $this->assertSame('owner', $owner->role);
        $this->assertTrue(Hash::check('originalpass', $owner->password));
        $this->assertFalse(Hash::check('hackedpass123', $owner->password));
    }

    public function test_profile_update_rejects_duplicate_email_case_insensitively_and_invalid_phone(): void
    {
        // Insert mixed-case email directly to test case-insensitive check on SQLite as well as MySQL
        User::factory()->owner()->create([
            'email' => 'Other@Example.com',
        ]);

        $owner = User::factory()->owner()->create([
            'email' => 'mine@example.com',
            'phone' => '09171234567',
        ]);

        Sanctum::actingAs($owner);

        $this->putJson('/api/auth/profile', [
            'full_name' => 'Owner Name',
            'email' => 'OTHER@EXAMPLE.COM',
            'phone' => '09171234567',
        ])
            ->assertStatus(422)
            ->assertJsonPath('success', false)
            ->assertJsonPath('message', 'Validation failed')
            ->assertJsonValidationErrors(['email']);

        $this->putJson('/api/auth/profile', [
            'full_name' => 'Owner Name',
            'email' => 'mine@example.com',
            'phone' => 'not-a-phone!',
        ])
            ->assertStatus(422)
            ->assertJsonPath('success', false)
            ->assertJsonPath('message', 'Validation failed')
            ->assertJsonValidationErrors(['phone']);

        $owner->refresh();
        $this->assertSame('mine@example.com', $owner->email);
        $this->assertSame('09171234567', $owner->phone);
    }

    public function test_password_update_rejects_wrong_current_password_and_reused_password(): void
    {
        $owner = User::factory()->owner()->create([
            'email' => 'pw.validation@example.com',
            'password' => Hash::make('oldpass123'),
        ]);

        Sanctum::actingAs($owner);

        // Wrong current password
        $this->putJson('/api/auth/password', [
            'current_password' => 'wrongpass123',
            'password' => 'newpass456',
            'password_confirmation' => 'newpass456',
        ])
            ->assertStatus(422)
            ->assertJsonPath('success', false)
            ->assertJsonPath('message', 'Validation failed')
            ->assertJsonValidationErrors(['current_password']);

        // Reusing the same password (new == current)
        $this->putJson('/api/auth/password', [
            'current_password' => 'oldpass123',
            'password' => 'oldpass123',
            'password_confirmation' => 'oldpass123',
        ])
            ->assertStatus(422)
            ->assertJsonPath('success', false)
            ->assertJsonPath('message', 'Validation failed')
            ->assertJsonValidationErrors(['password']);

        $owner->refresh();
        $this->assertTrue(Hash::check('oldpass123', $owner->password));
    }

    public function test_password_update_succeeds_keeps_current_token_and_revokes_other_user_tokens(): void
    {
        $owner = User::factory()->owner()->create([
            'email' => 'pw.rotate@example.com',
            'password' => Hash::make('oldpass123'),
        ]);
        $otherUser = User::factory()->owner()->create([
            'email' => 'other.user@example.com',
            'password' => Hash::make('otherpass123'),
        ]);

        $currentToken = (string) $this->postJson('/api/auth/login', [
            'email' => 'pw.rotate@example.com',
            'password' => 'oldpass123',
        ])->assertOk()->json('data.token');

        $otherSessionToken = (string) $this->postJson('/api/auth/login', [
            'email' => 'pw.rotate@example.com',
            'password' => 'oldpass123',
        ])->assertOk()->json('data.token');

        $otherUserToken = (string) $this->postJson('/api/auth/login', [
            'email' => 'other.user@example.com',
            'password' => 'otherpass123',
        ])->assertOk()->json('data.token');

        $this->assertDatabaseCount('personal_access_tokens', 3);

        // Update password using currentToken
        $this->withToken($currentToken)
            ->putJson('/api/auth/password', [
                'current_password' => 'oldpass123',
                'password' => 'newpass456',
                'password_confirmation' => 'newpass456',
            ])
            ->assertOk()
            ->assertJsonPath('success', true)
            ->assertJsonPath('message', 'Password updated successfully.')
            ->assertJsonPath('data', null);

        // Current token + other user's token remain (2 total); owner's other session token is revoked
        $this->assertDatabaseCount('personal_access_tokens', 2);

        $this->app['auth']->forgetGuards();

        // Current token still works
        $this->withToken($currentToken)
            ->getJson('/api/auth/me')
            ->assertOk()
            ->assertJsonPath('data.user.id', $owner->id);

        $this->app['auth']->forgetGuards();

        // Revoked token from owner's other session is rejected
        $this->withToken($otherSessionToken)
            ->getJson('/api/auth/me')
            ->assertStatus(401)
            ->assertJsonPath('success', false);

        $this->app['auth']->forgetGuards();

        // Another user's token is untouched
        $this->withToken($otherUserToken)
            ->getJson('/api/auth/me')
            ->assertOk()
            ->assertJsonPath('data.user.id', $otherUser->id);

        // Old password rejected on login
        $this->postJson('/api/auth/login', [
            'email' => 'pw.rotate@example.com',
            'password' => 'oldpass123',
        ])
            ->assertStatus(401)
            ->assertJsonPath('success', false);

        // New password accepted on login
        $this->postJson('/api/auth/login', [
            'email' => 'pw.rotate@example.com',
            'password' => 'newpass456',
        ])
            ->assertOk()
            ->assertJsonPath('success', true)
            ->assertJsonPath('data.user.id', $owner->id);
    }

    public function test_profile_and_password_rate_limiters_are_isolated_per_user(): void
    {
        Cache::flush();

        $userA = User::factory()->owner()->create([
            'email' => 'limit.a@example.com',
            'password' => Hash::make('secret123'),
        ]);
        $userB = User::factory()->owner()->create([
            'email' => 'limit.b@example.com',
            'password' => Hash::make('secret123'),
        ]);

        // Exhaust userA's auth-password bucket (10 requests/min)
        Sanctum::actingAs($userA);
        for ($i = 0; $i < 10; $i++) {
            $this->putJson('/api/auth/password', [
                'current_password' => 'wrongpass',
                'password' => 'newpass456',
                'password_confirmation' => 'newpass456',
            ])->assertStatus(422);
        }

        // 11th password attempt for userA returns 429
        $this->putJson('/api/auth/password', [
            'current_password' => 'wrongpass',
            'password' => 'newpass456',
            'password_confirmation' => 'newpass456',
        ])
            ->assertStatus(429)
            ->assertJsonPath('success', false);

        // userA's auth-profile bucket is isolated and still succeeds
        $this->putJson('/api/auth/profile', [
            'full_name' => 'User A Updated',
            'email' => 'limit.a@example.com',
        ])
            ->assertOk()
            ->assertJsonPath('success', true);

        // userB's auth-password bucket is isolated by user ID and still accepts requests
        Sanctum::actingAs($userB);
        $this->putJson('/api/auth/password', [
            'current_password' => 'secret123',
            'password' => 'brandnew456',
            'password_confirmation' => 'brandnew456',
        ])
            ->assertOk()
            ->assertJsonPath('success', true);
    }

    public function test_patch_profile_preserves_omitted_phone_and_enforces_name_and_digit_phone_rules(): void
    {
        $owner = User::factory()->owner()->create([
            'full_name' => 'Original Owner',
            'email' => 'patch.owner@example.com',
            'phone' => '09171234567',
        ]);

        Sanctum::actingAs($owner);

        // PATCH omitting phone preserves existing phone
        $this->patchJson('/api/auth/profile', [
            'full_name' => 'Patched Owner',
            'email' => 'patch.owner@example.com',
        ])
            ->assertOk()
            ->assertJsonPath('data.user.full_name', 'Patched Owner')
            ->assertJsonPath('data.user.phone', '09171234567');

        // 1-char full_name rejected (min:2 parity with frontend)
        $this->putJson('/api/auth/profile', [
            'full_name' => 'A',
            'email' => 'patch.owner@example.com',
        ])
            ->assertStatus(422)
            ->assertJsonValidationErrors(['full_name']);

        // Punctuation-only phone without digits rejected
        $this->putJson('/api/auth/profile', [
            'full_name' => 'Patched Owner',
            'email' => 'patch.owner@example.com',
            'phone' => '-------',
        ])
            ->assertStatus(422)
            ->assertJsonValidationErrors(['phone']);
    }
}

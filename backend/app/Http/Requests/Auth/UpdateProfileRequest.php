<?php

declare(strict_types=1);

namespace App\Http\Requests\Auth;

use App\Models\User;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;
use Illuminate\Validation\Validator;

class UpdateProfileRequest extends FormRequest
{
    public function authorize(): bool
    {
        return $this->user() !== null;
    }

    protected function prepareForValidation(): void
    {
        $updates = [];

        if (is_string($this->input('full_name'))) {
            $updates['full_name'] = trim($this->input('full_name'));
        }

        if (is_string($this->input('email'))) {
            $updates['email'] = strtolower(trim($this->input('email')));
        }

        if (is_string($this->input('phone'))) {
            $trimmedPhone = trim($this->input('phone'));
            $updates['phone'] = $trimmedPhone === '' ? null : $trimmedPhone;
        }

        if ($updates !== []) {
            $this->merge($updates);
        }
    }

    /**
     * @return array<string, mixed>
     */
    public function rules(): array
    {
        return [
            'full_name' => ['required', 'string', 'min:2', 'max:100'],
            'email' => [
                'required',
                'email',
                'max:100',
                Rule::unique('users', 'email')->ignore($this->user()?->id),
            ],
            'phone' => ['nullable', 'string', 'max:20', 'regex:/^(?=(?:.*\d){7,})[0-9+\- ()]{7,20}$/'],
        ];
    }

    /**
     * @return array<int, callable(Validator): void>
     */
    public function after(): array
    {
        return [
            function (Validator $validator): void {
                if ($validator->errors()->has('email')) {
                    return;
                }

                $email = $this->input('email');
                $userId = $this->user()?->id;

                if (! is_string($email) || $email === '' || $userId === null) {
                    return;
                }

                $exists = User::query()
                    ->whereRaw('LOWER(email) = ?', [strtolower($email)])
                    ->where('id', '!=', $userId)
                    ->exists();

                if ($exists) {
                    $validator->errors()->add('email', 'The email has already been taken.');
                }
            },
        ];
    }
}

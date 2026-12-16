<?php

declare(strict_types=1);

namespace App\Http\Requests\Auth;

use Illuminate\Foundation\Http\FormRequest;

class RegisterRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true;
    }

    protected function prepareForValidation(): void
    {
        $updates = [];

        if (is_string($this->input('email'))) {
            $updates['email'] = strtolower(trim($this->input('email')));
        }

        if (is_string($this->input('full_name'))) {
            $updates['full_name'] = trim($this->input('full_name'));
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
            'email' => ['required', 'email', 'max:100', 'unique:users,email'],
            'full_name' => ['required', 'string', 'min:2', 'max:100'],
            'phone' => ['nullable', 'string', 'max:20', 'regex:/^(?=(?:.*\d){7,})[0-9+\- ()]{7,20}$/'],
            'password' => ['required', 'string', 'min:6', 'max:72', 'confirmed'],
        ];
    }
}

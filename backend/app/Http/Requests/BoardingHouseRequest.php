<?php

declare(strict_types=1);

namespace App\Http\Requests;

use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

class BoardingHouseRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true;
    }

    protected function prepareForValidation(): void
    {
        $updates = [];

        foreach (['name', 'address', 'city', 'barangay', 'contact_number', 'description'] as $field) {
            if (is_string($this->input($field))) {
                $trimmed = trim($this->input($field));
                $updates[$field] = ($trimmed === '' && in_array($field, ['barangay', 'description'], true))
                    ? null
                    : $trimmed;
            }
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
        $rules = [
            'name' => ['required', 'string', 'max:100'],
            'address' => ['required', 'string', 'max:500'],
            'city' => ['required', 'string', 'max:100'],
            'barangay' => ['nullable', 'string', 'max:100'],
            'contact_number' => ['required', 'string', 'regex:/^(09\d{9}|\+639\d{9})$/'],
            'description' => ['nullable', 'string', 'max:2000'],
            'latitude' => ['required', 'numeric', 'between:4.5,21.5'],
            'longitude' => ['required', 'numeric', 'between:116.0,127.5'],
        ];

        if ($this->is('api/admin/*')) {
            $rules['owner_id'] = [
                'required',
                'integer',
                Rule::exists('users', 'id')->where('role', 'owner'),
            ];
        }

        return $rules;
    }
}

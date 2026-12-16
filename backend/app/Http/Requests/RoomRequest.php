<?php

declare(strict_types=1);

namespace App\Http\Requests;

use App\Support\NormalizesBooleanInput;
use Illuminate\Foundation\Http\FormRequest;

class RoomRequest extends FormRequest
{
    use NormalizesBooleanInput;

    public function authorize(): bool
    {
        return true;
    }

    protected function prepareForValidation(): void
    {
        $updates = [];

        if (is_string($this->input('room_number'))) {
            $updates['room_number'] = trim($this->input('room_number'));
        }

        if (is_string($this->input('status'))) {
            $updates['status'] = strtolower(trim($this->input('status')));
        }

        if (is_string($this->input('description'))) {
            $trimmed = trim($this->input('description'));
            $updates['description'] = $trimmed === '' ? null : $trimmed;
        }

        if ($updates !== []) {
            $this->merge($updates);
        }

        $this->normalizeBooleanFields([
            'has_wifi',
            'has_ac',
            'has_bathroom',
            'has_kitchen',
            'has_parking',
            'remove_photo',
        ]);
    }

    /**
     * @return array<string, mixed>
     */
    public function rules(): array
    {
        return [
            'room_number' => ['required', 'string', 'max:20', 'regex:/^[A-Za-z0-9\s\-]+$/'],
            'price' => ['required', 'numeric', 'min:100', 'max:999999'],
            'capacity' => ['required', 'integer', 'min:1', 'max:20'],
            'status' => ['required', 'in:available,occupied'],
            'has_wifi' => ['nullable', 'boolean'],
            'has_ac' => ['nullable', 'boolean'],
            'has_bathroom' => ['nullable', 'boolean'],
            'has_kitchen' => ['nullable', 'boolean'],
            'has_parking' => ['nullable', 'boolean'],
            'description' => ['nullable', 'string', 'max:2000'],
            'photo' => ['nullable', 'file', 'image', 'mimes:jpeg,jpg,png,gif,webp', 'dimensions:max_width=4096,max_height=4096', 'max:5120'],
            'remove_photo' => ['nullable', 'boolean'],
        ];
    }
}

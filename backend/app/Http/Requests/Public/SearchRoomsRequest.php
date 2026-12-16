<?php

declare(strict_types=1);

namespace App\Http\Requests\Public;

use App\Support\NormalizesBooleanInput;
use Illuminate\Foundation\Http\FormRequest;

class SearchRoomsRequest extends FormRequest
{
    use NormalizesBooleanInput;

    public function authorize(): bool
    {
        return true;
    }

    protected function prepareForValidation(): void
    {
        if (is_string($this->input('city'))) {
            $this->merge([
                'city' => trim($this->input('city')),
            ]);
        }

        $this->normalizeBooleanFields([
            'wifi',
            'ac',
            'bathroom',
            'kitchen',
            'parking',
            'city_only',
        ]);
    }

    /**
     * @return array<string, mixed>
     */
    public function rules(): array
    {
        return [
            'city' => ['required', 'string', 'max:100'],
            'max_budget' => ['nullable', 'integer', 'min:100', 'max:999999'],
            'wifi' => ['nullable', 'boolean'],
            'ac' => ['nullable', 'boolean'],
            'bathroom' => ['nullable', 'boolean'],
            'kitchen' => ['nullable', 'boolean'],
            'parking' => ['nullable', 'boolean'],
            'city_only' => ['nullable', 'boolean'],
            'page' => ['nullable', 'integer', 'min:1'],
            'per_page' => ['nullable', 'integer', 'min:1', 'max:50'],
        ];
    }
}

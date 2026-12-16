<?php

declare(strict_types=1);

namespace App\Http\Requests\Owner;

use App\Support\NormalizesBooleanInput;
use Illuminate\Foundation\Http\FormRequest;

class PricePreviewRequest extends FormRequest
{
    use NormalizesBooleanInput;

    public function authorize(): bool
    {
        return true;
    }

    protected function prepareForValidation(): void
    {
        $this->normalizeBooleanFields([
            'has_wifi',
            'has_ac',
            'has_bathroom',
            'has_kitchen',
            'has_parking',
        ]);
    }

    /**
     * @return array<string, mixed>
     */
    public function rules(): array
    {
        return [
            'bh_id' => ['required', 'integer', 'exists:boarding_houses,id'],
            'capacity' => ['nullable', 'integer', 'min:1', 'max:20'],
            'has_wifi' => ['nullable', 'boolean'],
            'has_ac' => ['nullable', 'boolean'],
            'has_bathroom' => ['nullable', 'boolean'],
            'has_kitchen' => ['nullable', 'boolean'],
            'has_parking' => ['nullable', 'boolean'],
        ];
    }
}

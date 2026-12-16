<?php

declare(strict_types=1);

namespace App\Http\Requests\Admin;

use App\Support\NormalizesBooleanInput;
use Illuminate\Foundation\Http\FormRequest;

class TrainModelsRequest extends FormRequest
{
    use NormalizesBooleanInput;

    public function authorize(): bool
    {
        return true;
    }

    protected function prepareForValidation(): void
    {
        if (is_string($this->input('city'))) {
            $trimmed = trim($this->input('city'));
            $this->merge([
                'city' => $trimmed === '' ? null : $trimmed,
            ]);
        }

        $this->normalizeBooleanFields(['reclassify_rooms']);
    }

    /**
     * @return array<string, mixed>
     */
    public function rules(): array
    {
        return [
            'city' => ['nullable', 'string', 'max:100'],
            'reclassify_rooms' => ['nullable', 'boolean'],
        ];
    }
}

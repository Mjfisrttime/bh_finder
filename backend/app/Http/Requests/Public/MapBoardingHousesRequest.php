<?php

declare(strict_types=1);

namespace App\Http\Requests\Public;

use App\Support\NormalizesBooleanInput;
use Illuminate\Foundation\Http\FormRequest;

class MapBoardingHousesRequest extends FormRequest
{
    use NormalizesBooleanInput;

    public function authorize(): bool
    {
        return true;
    }

    protected function prepareForValidation(): void
    {
        $updates = [];

        if (is_string($this->input('city'))) {
            $trimmedCity = trim($this->input('city'));
            $updates['city'] = ($trimmedCity === '' || strtolower($trimmedCity) === 'all') ? null : $trimmedCity;
        }

        if (is_string($this->input('status'))) {
            $trimmedStatus = strtolower(trim($this->input('status')));
            $updates['status'] = $trimmedStatus === '' ? null : $trimmedStatus;
        }

        if ($updates !== []) {
            $this->merge($updates);
        }

        $this->normalizeBooleanFields([
            'wifi',
            'ac',
            'bathroom',
            'kitchen',
            'parking',
        ]);
    }

    /**
     * @return array<string, mixed>
     */
    public function rules(): array
    {
        return [
            'city' => ['nullable', 'string', 'max:100'],
            'max_price' => ['nullable', 'numeric', 'min:0', 'max:999999'],
            'status' => ['nullable', 'in:all,available'],
            'wifi' => ['nullable', 'boolean'],
            'ac' => ['nullable', 'boolean'],
            'bathroom' => ['nullable', 'boolean'],
            'kitchen' => ['nullable', 'boolean'],
            'parking' => ['nullable', 'boolean'],
        ];
    }
}

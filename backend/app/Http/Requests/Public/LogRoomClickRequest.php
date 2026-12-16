<?php

declare(strict_types=1);

namespace App\Http\Requests\Public;

use App\Support\NormalizesBooleanInput;
use Illuminate\Foundation\Http\FormRequest;

class LogRoomClickRequest extends FormRequest
{
    use NormalizesBooleanInput;

    public function authorize(): bool
    {
        return true;
    }

    protected function prepareForValidation(): void
    {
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
            'budget' => ['nullable', 'integer', 'min:0', 'max:100000'],
            'wifi' => ['nullable', 'boolean'],
            'ac' => ['nullable', 'boolean'],
            'bathroom' => ['nullable', 'boolean'],
            'kitchen' => ['nullable', 'boolean'],
            'parking' => ['nullable', 'boolean'],
        ];
    }
}

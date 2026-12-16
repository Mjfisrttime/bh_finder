<?php

declare(strict_types=1);

namespace App\Http\Requests\Public;

use Illuminate\Foundation\Http\FormRequest;

class GeocodeSearchRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true;
    }

    protected function prepareForValidation(): void
    {
        $updates = [];

        if (is_string($this->input('q'))) {
            $collapsed = preg_replace('/\s+/u', ' ', trim($this->input('q')));
            $updates['q'] = is_string($collapsed) ? $collapsed : trim($this->input('q'));
        }

        if (is_string($this->input('countrycodes'))) {
            $trimmed = strtolower(trim($this->input('countrycodes')));
            $updates['countrycodes'] = $trimmed === '' ? null : $trimmed;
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
            'q' => ['required', 'string', 'min:3', 'max:200'],
            'countrycodes' => ['nullable', 'string', 'regex:/^[a-zA-Z]{2}(,[a-zA-Z]{2}){0,4}$/'],
            'limit' => ['nullable', 'integer', 'min:1', 'max:10'],
        ];
    }
}

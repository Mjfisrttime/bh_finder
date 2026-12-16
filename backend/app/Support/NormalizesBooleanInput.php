<?php

declare(strict_types=1);

namespace App\Support;

trait NormalizesBooleanInput
{
    /**
     * Strictly normalize valid boolean representations ('1', '0', 'true', 'false', 'yes', 'no', 'on', 'off', 1, 0, bool)
     * while leaving invalid values untouched so Laravel's `boolean` validation rejects them cleanly with 422.
     *
     * @param  list<string>  $fields
     */
    protected function normalizeBooleanFields(array $fields): void
    {
        $normalized = [];

        foreach ($fields as $field) {
            if (! $this->exists($field)) {
                continue;
            }

            $raw = $this->input($field);

            if ($raw === null || $raw === '') {
                $normalized[$field] = null;

                continue;
            }

            if (is_bool($raw)) {
                $normalized[$field] = $raw;

                continue;
            }

            if (is_int($raw) && ($raw === 0 || $raw === 1)) {
                $normalized[$field] = $raw === 1;

                continue;
            }

            if (is_string($raw)) {
                $parsed = filter_var(trim($raw), FILTER_VALIDATE_BOOLEAN, FILTER_NULL_ON_FAILURE);
                if ($parsed !== null) {
                    $normalized[$field] = $parsed;
                }
            }
        }

        if ($normalized !== []) {
            $this->merge($normalized);
        }
    }
}

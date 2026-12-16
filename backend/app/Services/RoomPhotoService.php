<?php

declare(strict_types=1);

namespace App\Services;

use App\Models\BoardingHouse;
use finfo;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\Storage;
use Illuminate\Support\Str;
use InvalidArgumentException;
use RuntimeException;

class RoomPhotoService
{
    private const DISK = 'public';

    private const DIRECTORY = 'rooms';

    /** @var array<string, string> */
    private const MIME_EXTENSION_MAP = [
        'image/jpeg' => 'jpg',
        'image/png' => 'png',
        'image/gif' => 'gif',
        'image/webp' => 'webp',
    ];

    /**
     * Store a validated room photo safely on the public disk under `rooms/`.
     */
    public function store(UploadedFile $file): string
    {
        $realPath = $file->getRealPath();
        $detectedMime = false;

        if (is_string($realPath) && $realPath !== '' && is_file($realPath)) {
            $finfo = new finfo(FILEINFO_MIME_TYPE);
            $detectedMime = $finfo->file($realPath);
        }

        $mimeType = strtolower(trim(
            is_string($detectedMime) && $detectedMime !== ''
                ? $detectedMime
                : (string) $file->getMimeType(),
        ));

        if (! isset(self::MIME_EXTENSION_MAP[$mimeType])) {
            throw new InvalidArgumentException("Unsupported room photo MIME type: {$mimeType}");
        }

        $extension = self::MIME_EXTENSION_MAP[$mimeType];
        $safeFilename = 'room_'.Str::uuid()->toString().'.'.$extension;
        $stored = Storage::disk(self::DISK)->putFileAs(self::DIRECTORY, $file, $safeFilename);

        if ($stored === false) {
            throw new RuntimeException('Failed to store room photo.');
        }

        return $safeFilename;
    }

    /**
     * Safely delete a room photo filename from the public disk, rejecting path traversal.
     */
    public function delete(?string $filename): void
    {
        if ($filename === null) {
            return;
        }

        $trimmed = trim($filename);

        if ($trimmed === '' || ! $this->isSafeFilename($trimmed)) {
            return;
        }

        $path = self::DIRECTORY.'/'.$trimmed;

        if (Storage::disk(self::DISK)->exists($path)) {
            Storage::disk(self::DISK)->delete($path);
        }
    }

    /**
     * Delete multiple room photo filenames safely.
     *
     * @param  iterable<int, ?string>  $filenames
     */
    public function deleteMany(iterable $filenames): void
    {
        foreach ($filenames as $filename) {
            $this->delete($filename);
        }
    }

    /**
     * Delete all room photos belonging to a boarding house.
     */
    public function deleteForBoardingHouse(BoardingHouse $boardingHouse): void
    {
        if ($boardingHouse->relationLoaded('rooms')) {
            $filenames = $boardingHouse->rooms
                ->pluck('photo_filename')
                ->filter(static fn ($name): bool => is_string($name) && trim($name) !== '')
                ->all();
        } else {
            $filenames = $boardingHouse->rooms()
                ->whereNotNull('photo_filename')
                ->pluck('photo_filename')
                ->all();
        }

        $this->deleteMany($filenames);
    }

    /**
     * Validate that a photo filename is safe and cannot traverse directories.
     */
    public function isSafeFilename(string $filename): bool
    {
        if (
            $filename === ''
            || str_contains($filename, '..')
            || str_contains($filename, '/')
            || str_contains($filename, '\\')
            || basename($filename) !== $filename
        ) {
            return false;
        }

        return preg_match('/^[A-Za-z0-9][A-Za-z0-9._-]*$/', $filename) === 1;
    }
}

<?php

declare(strict_types=1);

// Generates every Android launcher/splash density from the transparent
// vector-derived Impax24 mark. Run from apps/mobile:
// php tool/generate_android_brand_assets.php

$root = dirname(__DIR__);
$res = $root.'/android/app/src/main/res';
$sourcePath = $root.'/assets/brand/impax24_mark.png';
$source = imagecreatefrompng($sourcePath);

if ($source === false) {
    throw new RuntimeException('Could not decode '.$sourcePath);
}

$scales = [
    'mdpi' => 1.0,
    'hdpi' => 1.5,
    'xhdpi' => 2.0,
    'xxhdpi' => 3.0,
    'xxxhdpi' => 4.0,
];

foreach ($scales as $density => $scale) {
    $legacySize = (int) round(48 * $scale);
    $foregroundSize = (int) round(108 * $scale);
    $splashSize = (int) round(144 * $scale);

    writePng(
        $res.'/mipmap-'.$density.'/ic_launcher.png',
        composedIcon($source, $legacySize, 0.38, 0.72, false),
    );
    writePng(
        $res.'/mipmap-'.$density.'/ic_launcher_round.png',
        composedIcon($source, $legacySize, 0.48, 0.68, true),
    );
    writePng(
        $res.'/mipmap-'.$density.'/ic_launcher_foreground.png',
        composedIcon($source, $foregroundSize, 0.31, 0.57, true),
    );
    writePng(
        $res.'/drawable-'.$density.'/splash_logo.png',
        composedIcon($source, $splashSize, 0.36, 0.66, true),
    );
}

// Keep an unqualified fallback for tools/devices that do not resolve a
// density-specific drawable. It uses the same composition, never the former
// square-on-white asset.
writePng(
    $res.'/drawable/splash_logo.png',
    composedIcon($source, 144, 0.36, 0.66, true),
);

imagedestroy($source);
fwrite(STDOUT, "Generated adaptive, legacy, round, and splash Impax24 assets.\n");

function composedIcon(
    GdImage $source,
    int $size,
    float $circleRatio,
    float $markRatio,
    bool $transparentCanvas,
): GdImage {
    $output = imagecreatetruecolor($size, $size);
    imagealphablending($output, false);
    imagesavealpha($output, true);

    if ($transparentCanvas) {
        $canvas = imagecolorallocatealpha($output, 0, 0, 0, 127);
    } else {
        $canvas = imagecolorallocatealpha($output, 7, 11, 18, 0);
    }
    imagefilledrectangle($output, 0, 0, $size, $size, $canvas);

    imagealphablending($output, true);
    $inner = imagecolorallocatealpha($output, 20, 41, 52, 0);
    $diameter = (int) round($size * $circleRatio * 2);
    imagefilledellipse($output, intdiv($size, 2), intdiv($size, 2), $diameter, $diameter, $inner);

    $markSize = (int) round($size * $markRatio);
    $mark = imagecreatetruecolor($markSize, $markSize);
    imagealphablending($mark, false);
    imagesavealpha($mark, true);
    $transparent = imagecolorallocatealpha($mark, 0, 0, 0, 127);
    imagefilledrectangle($mark, 0, 0, $markSize, $markSize, $transparent);
    imagecopyresampled(
        $mark,
        $source,
        0,
        0,
        0,
        0,
        $markSize,
        $markSize,
        imagesx($source),
        imagesy($source),
    );

    imagealphablending($output, true);
    imagecopy(
        $output,
        $mark,
        intdiv($size - $markSize, 2),
        intdiv($size - $markSize, 2),
        0,
        0,
        $markSize,
        $markSize,
    );
    imagedestroy($mark);

    return $output;
}

function writePng(string $path, GdImage $image): void
{
    $directory = dirname($path);
    if (! is_dir($directory) && ! mkdir($directory, 0777, true) && ! is_dir($directory)) {
        throw new RuntimeException('Could not create '.$directory);
    }
    if (! imagepng($image, $path, 9)) {
        throw new RuntimeException('Could not write '.$path);
    }
    imagedestroy($image);
}

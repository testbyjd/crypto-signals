<?php

declare(strict_types=1);

// Renders locally bundled crypto identity assets used by CoinAvatar. The
// simplified color marks follow the CC0 source set documented in
// assets/coins/LICENSE.md. Run from apps/mobile:
//   php tool/render_coin_assets.php

const CANVAS_SIZE = 1024;
const OUTPUT_SIZE = 256;

$outputDirectory = dirname(__DIR__).'/assets/coins';
if (! is_dir($outputDirectory)) {
    mkdir($outputDirectory, 0775, true);
}

render('btc', function ($image): void {
    circleBackground($image, 0xF7931A);
    $font = '/System/Library/Fonts/Supplemental/Arial Bold.ttf';
    $text = 'B';
    $fontSize = 560;
    $box = imagettfbbox($fontSize, 0, $font, $text);
    $width = $box[2] - $box[0];
    $height = $box[1] - $box[7];
    imagettftext(
        $image,
        $fontSize,
        0,
        (int) ((CANVAS_SIZE - $width) / 2),
        (int) ((CANVAS_SIZE + $height) / 2),
        allocate($image, 0xFFFFFF),
        $font,
        $text,
    );
    imagesetthickness($image, 24);
    foreach ([430, 495] as $x) {
        imageline($image, $x, 180, $x, 290, allocate($image, 0xFFFFFF));
        imageline($image, $x, 735, $x, 845, allocate($image, 0xFFFFFF));
    }
});

render('eth', function ($image): void {
    circleBackground($image, 0x627EEA);
    polygon($image, [[.50, .11], [.27, .51], [.50, .40]], 0xFFFFFF);
    polygon($image, [[.50, .11], [.73, .51], [.50, .40]], 0xC7D2FF);
    polygon($image, [[.27, .55], [.50, .89], [.50, .61]], 0xFFFFFF);
    polygon($image, [[.73, .55], [.50, .89], [.50, .61]], 0xC7D2FF);
    polygon($image, [[.27, .51], [.50, .40], [.50, .61]], 0xDDE4FF);
    polygon($image, [[.73, .51], [.50, .40], [.50, .61]], 0xAAB8F7);
});

render('sol', function ($image): void {
    circleBackground($image, 0x101014);
    polygon($image, [[.26, .29], [.70, .29], [.77, .20], [.33, .20]], 0x14F195);
    polygon($image, [[.23, .55], [.67, .55], [.74, .46], [.30, .46]], 0x9945FF);
    polygon($image, [[.26, .80], [.70, .80], [.77, .71], [.33, .71]], 0x14F195);
});

render('link', function ($image): void {
    circleBackground($image, 0x2A5ADA);
    polygon($image, [[.50, .17], [.78, .33], [.78, .67], [.50, .83], [.22, .67], [.22, .33]], 0xFFFFFF);
    polygon($image, [[.50, .31], [.66, .40], [.66, .60], [.50, .69], [.34, .60], [.34, .40]], 0x2A5ADA);
});

render('avax', function ($image): void {
    circleBackground($image, 0xE84142);
    polygon($image, [[.47, .20], [.20, .72], [.36, .72], [.55, .36]], 0xFFFFFF);
    polygon($image, [[.59, .51], [.48, .72], [.70, .72]], 0xFFFFFF);
});

echo "Rendered BTC, ETH, SOL, LINK and AVAX local coin assets.\n";

function render(string $name, callable $draw): void
{
    global $outputDirectory;

    $image = imagecreatetruecolor(CANVAS_SIZE, CANVAS_SIZE);
    imagealphablending($image, false);
    imagesavealpha($image, true);
    imagefill($image, 0, 0, imagecolorallocatealpha($image, 0, 0, 0, 127));
    imagealphablending($image, true);
    imageantialias($image, true);
    $draw($image);

    $output = imagecreatetruecolor(OUTPUT_SIZE, OUTPUT_SIZE);
    imagealphablending($output, false);
    imagesavealpha($output, true);
    imagefill($output, 0, 0, imagecolorallocatealpha($output, 0, 0, 0, 127));
    imagealphablending($output, true);
    imagecopyresampled(
        $output,
        $image,
        0,
        0,
        0,
        0,
        OUTPUT_SIZE,
        OUTPUT_SIZE,
        CANVAS_SIZE,
        CANVAS_SIZE,
    );
    imagepng($output, $outputDirectory.'/'.$name.'.png', 9);
    imagedestroy($output);
    imagedestroy($image);
}

function circleBackground($image, int $color): void
{
    imagefilledellipse(
        $image,
        CANVAS_SIZE / 2,
        CANVAS_SIZE / 2,
        CANVAS_SIZE,
        CANVAS_SIZE,
        allocate($image, $color),
    );
}

/** @param array<int, array{0: float, 1: float}> $points */
function polygon($image, array $points, int $color): void
{
    $pixels = [];
    foreach ($points as [$x, $y]) {
        $pixels[] = (int) round($x * CANVAS_SIZE);
        $pixels[] = (int) round($y * CANVAS_SIZE);
    }
    imagefilledpolygon($image, $pixels, allocate($image, $color));
}

function allocate($image, int $color): int
{
    return imagecolorallocate(
        $image,
        ($color >> 16) & 0xFF,
        ($color >> 8) & 0xFF,
        $color & 0xFF,
    );
}

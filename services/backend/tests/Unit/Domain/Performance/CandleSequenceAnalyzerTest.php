<?php

namespace Tests\Unit\Domain\Performance;

use App\Domain\Performance\CandleSequenceAnalyzer;
use App\Domain\Shared\Enums\SignalDirection;
use PHPUnit\Framework\Attributes\DataProvider;
use Tests\TestCase;

class CandleSequenceAnalyzerTest extends TestCase
{
    public function test_long_entry_zone_overlap_detection(): void
    {
        $this->assertTrue(CandleSequenceAnalyzer::candleOverlapsEntryZone(
            '62000.00',
            '61000.00',
            '61200.00',
            '61800.00',
        ));

        $this->assertFalse(CandleSequenceAnalyzer::candleOverlapsEntryZone(
            '61100.00',
            '60000.00',
            '61200.00',
            '61800.00',
        ));
    }

    #[DataProvider('longTouchProvider')]
    public function test_long_stop_and_target_touch(
        string $high,
        string $low,
        string $stop,
        string $target,
        bool $stopTouched,
        bool $targetTouched,
    ): void {
        $this->assertSame(
            $stopTouched,
            CandleSequenceAnalyzer::isStopTouched(SignalDirection::Long, $high, $low, $stop),
        );
        $this->assertSame(
            $targetTouched,
            CandleSequenceAnalyzer::isTargetTouched(SignalDirection::Long, $high, $low, $target),
        );
    }

    public static function longTouchProvider(): array
    {
        return [
            'stop only' => ['61500.00', '59700.00', '59800.00', '63200.00', true, false],
            'target only' => ['63300.00', '61000.00', '59800.00', '63200.00', false, true],
            'both touched' => ['63300.00', '59700.00', '59800.00', '63200.00', true, true],
        ];
    }

    #[DataProvider('shortTouchProvider')]
    public function test_short_stop_and_target_touch(
        string $high,
        string $low,
        string $stop,
        string $target,
        bool $stopTouched,
        bool $targetTouched,
    ): void {
        $this->assertSame(
            $stopTouched,
            CandleSequenceAnalyzer::isStopTouched(SignalDirection::Short, $high, $low, $stop),
        );
        $this->assertSame(
            $targetTouched,
            CandleSequenceAnalyzer::isTargetTouched(SignalDirection::Short, $high, $low, $target),
        );
    }

    public static function shortTouchProvider(): array
    {
        return [
            'stop only' => ['62200.00', '61000.00', '61800.00', '60000.00', true, false],
            'target only' => ['61500.00', '59800.00', '61800.00', '60000.00', false, true],
            'both touched' => ['62200.00', '59800.00', '61800.00', '60000.00', true, true],
        ];
    }

    public function test_normalized_return_long_win(): void
    {
        $entry = CandleSequenceAnalyzer::entryMidpoint('61200.00', '61800.00');
        $result = CandleSequenceAnalyzer::normalizedReturn(
            SignalDirection::Long,
            $entry,
            '63200.00',
        );

        $this->assertSame('2.7642', $result);
    }

    public function test_normalized_return_short_win(): void
    {
        $entry = CandleSequenceAnalyzer::entryMidpoint('60000.00', '60600.00');
        $result = CandleSequenceAnalyzer::normalizedReturn(
            SignalDirection::Short,
            $entry,
            '58000.00',
        );

        $this->assertSame('3.8142', $result);
    }
}

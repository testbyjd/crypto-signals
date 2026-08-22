<?php

namespace App\Domain\Shared\Enums;

enum EventSource: string
{
    case Admin = 'admin';
    case Engine = 'engine';
    case System = 'system';
}

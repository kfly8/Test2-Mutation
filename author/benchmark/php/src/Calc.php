<?php
namespace App;
final class Calc
{
    public static function leap ($y) { return $y % 4 === 0 && $y % 100 !== 0 || $y % 400 === 0 ? 1 : 0; }
    public static function clamp ($x, $low, $high) {
    if ($x < $low) { return $low; }
    if ($x > $high) { return $high; }
    return $x;
}
    public static function triangle ($a1, $b1, $c1) {
    if ($a1 + $b1 <= $c1 || $a1 + $c1 <= $b1 || $b1 + $c1 <= $a1) { return 'none'; }
    if ($a1 === $b1 && $b1 === $c1) { return 'equilateral'; }
    if ($a1 === $b1 || $b1 === $c1 || $a1 === $c1) { return 'isosceles'; }
    return 'scalene';
}
    public static function grade ($score) {
    if ($score >= 90) { return 'A'; }
    if ($score >= 80) { return 'B'; }
    if ($score >= 70) { return 'C'; }
    return 'F';
}
    public static function search ($list, $wanted) {
    $low = 0;
    $high = count($list) - 1;
    while ($low <= $high) {
        $middle = intdiv(($low + $high), 2);
        if ($list[$middle] === $wanted) { return $middle; }
        if ($list[$middle] < $wanted) { $low = $middle + 1; } else { $high = $middle - 1; }
    }
    return -1;
}
    public static function fizz ($n) {
    if ($n % 3 === 0 && $n % 5 === 0) { return 'FizzBuzz'; }
    if ($n % 3 === 0) { return 'Fizz'; }
    if ($n % 5 === 0) { return 'Buzz'; }
    return "$n";
}
    public static function overlaps ($from1, $to1, $from2, $to2) { return $from1 <= $to2 && $from2 <= $to1 ? 1 : 0; }
    public static function compare ($left, $right) {
    $i = 0;
    while ($i < count($left) || $i < count($right)) {
        $l = $i < count($left) ? $left[$i] : 0;
        $r = $i < count($right) ? $right[$i] : 0;
        if ($l > $r) { return 1; }
        if ($l < $r) { return -1; }
        $i = $i + 1;
    }
    return 0;
}
}

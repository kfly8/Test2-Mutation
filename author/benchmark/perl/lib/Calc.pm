package Calc;
use v5.38;
sub leap ($y) { return $y % 4 == 0 && $y % 100 != 0 || $y % 400 == 0 ? 1 : 0 }
sub clamp ($x, $low, $high) {
    if ($x < $low) { return $low }
    if ($x > $high) { return $high }
    return $x;
}
sub triangle ($a1, $b1, $c1) {
    if ($a1 + $b1 <= $c1 || $a1 + $c1 <= $b1 || $b1 + $c1 <= $a1) { return 'none' }
    if ($a1 == $b1 && $b1 == $c1) { return 'equilateral' }
    if ($a1 == $b1 || $b1 == $c1 || $a1 == $c1) { return 'isosceles' }
    return 'scalene';
}
sub grade ($score) {
    if ($score >= 90) { return 'A' }
    if ($score >= 80) { return 'B' }
    if ($score >= 70) { return 'C' }
    return 'F';
}
sub search ($list, $wanted) {
    my $low = 0;
    my $high = scalar(@$list) - 1;
    while ($low <= $high) {
        my $middle = int(($low + $high) / 2);
        if ($list->[$middle] == $wanted) { return $middle }
        if ($list->[$middle] < $wanted) { $low = $middle + 1 } else { $high = $middle - 1 }
    }
    return -1;
}
sub fizz ($n) {
    if ($n % 3 == 0 && $n % 5 == 0) { return 'FizzBuzz' }
    if ($n % 3 == 0) { return 'Fizz' }
    if ($n % 5 == 0) { return 'Buzz' }
    return "$n";
}
sub overlaps ($from1, $to1, $from2, $to2) { return $from1 <= $to2 && $from2 <= $to1 ? 1 : 0 }
sub compare ($left, $right) {
    my $i = 0;
    while ($i < @$left || $i < @$right) {
        my $l = $i < @$left ? $left->[$i] : 0;
        my $r = $i < @$right ? $right->[$i] : 0;
        if ($l > $r) { return 1 }
        if ($l < $r) { return -1 }
        $i = $i + 1;
    }
    return 0;
}
1;

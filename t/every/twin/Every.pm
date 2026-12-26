package Every;
use v5.38;

# Each operator that can be changed. Its twin has the same lines, with all the parentheses.

sub numbers ($x, $y) { return join ',', (($x == $y) || 0), (($x != $y) || 0), (($x < $y) || 0), (($x <= $y) || 0), (($x > $y) || 0), (($x >= $y) || 0) }
sub strings ($x, $y) { return join ',', (($x eq $y) || 0), (($x ne $y) || 0), (($x lt $y) || 0), (($x le $y) || 0), (($x gt $y) || 0), (($x ge $y) || 0) }
sub arithmetic ($x, $y) { return (((($x + ($y * 2)) - ($x / 4)) + ($x % 3)) + ($x ** 2)) }
sub assignments ($x, $y) { my $n = $x; $n += $y; $n *= 3; $n -= 1; $n /= 2; $n **= 2; $n %= 7; return $n }
sub logic ($x, $y, $z) { return (($x && $y) && $z) ? 'all' : (($x || $y) || $z) ? 'some' : 'none' }
sub mixed ($x, $y, $z) { return ($x || ($y && $z)) . '/' . (($x && $y) || $z) . '/' . (($x // $y) // $z) }
sub words ($x, $y) { my @seen; ($x) and push @seen, 'x'; ($y) or push @seen, 'not y'; return "@seen" }
sub defaults ($x, $y) { my ($p, $q, $r) = ($x, $x, $x); $p ||= $y; $q &&= $y; $r //= $y; return join ',', map { $_ // 'undef' } $p, $q, $r }

sub branches ($x) {
    if (($x < 0)) { return 'negative' }
    elsif (($x == 0)) { return 'zero' }
    elsif ((($x > 100) && ($x < 200))) { return 'big' }
    unless (($x == 7)) { return 'other' }
    return 'seven' if ($x);
    return 'never';
}

sub loops ($n) {
    my ($sum, $i) = (0, 0);
    while (($i < $n)) { $sum += $i; $i++ }
    until (($i == 0)) { $sum += 1; $i-- }
    for (my $j = 0; ($j < $n); $j++) { $sum += 2 }
    return $sum;
}

sub negated ($x, $y) { my $n = 0; $n = 1 if ((!$x) && $y); $n += 2 if ((!$x) || (!$y)); $n += 4 unless ($x && $y); return $n }
sub whole ($x, $y) { use integer; return join ',', ($x + $y), ($x * $y), ($x / $y), ($x % $y), ($x < $y) ? 1 : 0, ($x == $y) ? 1 : 0 }
sub ends_with_a_condition ($x, $y) { ($x && $y) }
sub closures ($x) { return map { my $n = $_; sub ($m) { (($n * $m) + $x) } } 1, 2 }

1;

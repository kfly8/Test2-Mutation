# The same as ../../../javascript/calendar/src/calendar.mjs, function by function
package Calendar;
use v5.38;

sub is_leap_year ($year) {
    return $year % 4 == 0 && $year % 100 != 0 || $year % 400 == 0;
}

sub days_in_month ($year, $month) {
    if ($month == 2) {
        return is_leap_year($year) ? 29 : 28
    }
    if ($month == 4 || $month == 6 || $month == 9 || $month == 11) {
        return 30
    }
    return 31;
}

sub is_valid ($year, $month, $day) {
    return $year >= 1 && $month >= 1 && $month <= 12 && $day >= 1 && $day <= days_in_month($year, $month);
}

# Days since 0001-01-01, a Monday
sub day_number ($year, $month, $day) {
    my $before = $year - 1;
    my $number = $before * 365 + int($before / 4) - int($before / 100) + int($before / 400);
    for (my $earlier = 1; $earlier < $month; $earlier += 1) {
        $number += days_in_month($year, $earlier);
    }
    return $number + $day - 1;
}

sub from_day_number ($number) {
    my $year = int($number / 366) + 1;
    while (day_number($year + 1, 1, 1) <= $number) {
        $year += 1;
    }
    my $month = 1;
    my $rest  = $number - day_number($year, 1, 1);
    while ($rest >= days_in_month($year, $month)) {
        $rest  -= days_in_month($year, $month);
        $month += 1;
    }
    return ($year, $month, $rest + 1);
}

# 1 for Monday to 7 for Sunday
sub weekday ($year, $month, $day) {
    return day_number($year, $month, $day) % 7 + 1;
}

sub iso_week ($year, $month, $day) {
    my $thursday = day_number($year, $month, $day) - weekday($year, $month, $day) + 4;
    my ($year_of_week) = from_day_number($thursday);
    return int(($thursday - day_number($year_of_week, 1, 1)) / 7) + 1;
}

sub add_days ($year, $month, $day, $count) {
    return from_day_number(day_number($year, $month, $day) + $count);
}

# The last day of the month when it is a shorter one
sub add_months ($year, $month, $day, $count) {
    my $months    = $year * 12 + $month - 1 + $count;
    my $new_year  = int($months / 12);
    my $new_month = $months % 12 + 1;
    my $last      = days_in_month($new_year, $new_month);
    return ($new_year, $new_month, $day > $last ? $last : $day);
}

sub age ($birth_year, $birth_month, $birth_day, $year, $month, $day) {
    my $age = $year - $birth_year;
    if ($month < $birth_month || $month == $birth_month && $day < $birth_day) {
        $age -= 1;
    }
    return $age;
}

# From one day number to another, with both
sub workdays ($from, $to) {
    my $count = 0;
    for (my $number = $from; $number <= $to; $number += 1) {
        if ($number % 7 < 5) {
            $count += 1
        }
    }
    return $count;
}

# Such as the third Friday. 0 when there is none.
sub nth_weekday ($year, $month, $weekday, $nth) {
    my $first = weekday($year, $month, 1);
    my $day   = ($weekday - $first + 7) % 7 + 1 + ($nth - 1) * 7;
    return $day > days_in_month($year, $month) ? 0 : $day;
}

# How many days two periods have in common
sub overlap ($from1, $to1, $from2, $to2) {
    my $from = $from1 > $from2 ? $from1 : $from2;
    my $to   = $to1 < $to2 ? $to1 : $to2;
    return $to < $from ? 0 : $to - $from + 1;
}

sub easter ($year) {
    my $golden   = $year % 19;
    my $century  = int($year / 100);
    my $rest     = $year % 100;
    my $leaps    = int($century / 4);
    my $moon     = int(($century - int(($century + 8) / 25) + 1) / 3);
    my $epact    = (19 * $golden + $century - $leaps - $moon + 15) % 30;
    my $weekday  = (32 + 2 * ($century % 4) + 2 * int($rest / 4) - $epact - $rest % 4) % 7;
    my $late     = int(($golden + 11 * $epact + 22 * $weekday) / 451);
    my $position = $epact + $weekday - 7 * $late + 114;
    return (int($position / 31), $position % 31 + 1);
}

1;

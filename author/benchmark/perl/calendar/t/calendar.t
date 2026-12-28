# The same cases as in ../../../javascript/calendar/test/calendar.mjs
use v5.38;
use Test2::V0;
use Calendar;

subtest is_leap_year => sub {
    ok !Calendar::is_leap_year(2023);
    ok Calendar::is_leap_year(2024);
    ok !Calendar::is_leap_year(1900);
    ok Calendar::is_leap_year(2000);
    ok !Calendar::is_leap_year(2100);
    ok Calendar::is_leap_year(2400);
};

subtest days_in_month => sub {
    is Calendar::days_in_month(2023, 1), 31;
    is Calendar::days_in_month(2023, 2), 28;
    is Calendar::days_in_month(2023, 3), 31;
    is Calendar::days_in_month(2023, 4), 30;
    is Calendar::days_in_month(2023, 5), 31;
    is Calendar::days_in_month(2023, 6), 30;
    is Calendar::days_in_month(2023, 7), 31;
    is Calendar::days_in_month(2023, 8), 31;
    is Calendar::days_in_month(2023, 9), 30;
    is Calendar::days_in_month(2023, 10), 31;
    is Calendar::days_in_month(2023, 11), 30;
    is Calendar::days_in_month(2023, 12), 31;
    is Calendar::days_in_month(2024, 2), 29;
};

subtest is_valid => sub {
    ok Calendar::is_valid(1, 1, 1);
    ok !Calendar::is_valid(0, 1, 1);
    ok !Calendar::is_valid(2024, 0, 1);
    ok Calendar::is_valid(2024, 1, 1);
    ok Calendar::is_valid(2024, 12, 31);
    ok !Calendar::is_valid(2024, 13, 1);
    ok !Calendar::is_valid(2024, 2, 0);
    ok Calendar::is_valid(2024, 2, 29);
    ok !Calendar::is_valid(2023, 2, 29);
    ok !Calendar::is_valid(2024, 4, 31);
};

subtest day_number => sub {
    is Calendar::day_number(1, 1, 1), 0;
    is Calendar::day_number(1, 12, 31), 364;
    is Calendar::day_number(4, 2, 29), 1154;
    is Calendar::day_number(400, 12, 31), 146096;
    is Calendar::day_number(1600, 2, 29), 584081;
    is Calendar::day_number(1900, 3, 1), 693654;
    is Calendar::day_number(1970, 1, 1), 719162;
    is Calendar::day_number(1999, 12, 31), 730118;
    is Calendar::day_number(2000, 1, 1), 730119;
    is Calendar::day_number(2000, 2, 29), 730178;
    is Calendar::day_number(2023, 12, 31), 738884;
    is Calendar::day_number(2024, 2, 29), 738944;
    is Calendar::day_number(2024, 12, 30), 739249;
    is Calendar::day_number(2026, 12, 27), 739976;
    is Calendar::day_number(2100, 2, 28), 766702;
};

subtest from_day_number => sub {
    is [ Calendar::from_day_number(0) ], [ 1, 1, 1 ];
    is [ Calendar::from_day_number(364) ], [ 1, 12, 31 ];
    is [ Calendar::from_day_number(1154) ], [ 4, 2, 29 ];
    is [ Calendar::from_day_number(146096) ], [ 400, 12, 31 ];
    is [ Calendar::from_day_number(584081) ], [ 1600, 2, 29 ];
    is [ Calendar::from_day_number(693654) ], [ 1900, 3, 1 ];
    is [ Calendar::from_day_number(719162) ], [ 1970, 1, 1 ];
    is [ Calendar::from_day_number(730118) ], [ 1999, 12, 31 ];
    is [ Calendar::from_day_number(730119) ], [ 2000, 1, 1 ];
    is [ Calendar::from_day_number(730178) ], [ 2000, 2, 29 ];
    is [ Calendar::from_day_number(738884) ], [ 2023, 12, 31 ];
    is [ Calendar::from_day_number(738944) ], [ 2024, 2, 29 ];
    is [ Calendar::from_day_number(739249) ], [ 2024, 12, 30 ];
    is [ Calendar::from_day_number(739976) ], [ 2026, 12, 27 ];
    is [ Calendar::from_day_number(766702) ], [ 2100, 2, 28 ];
};

subtest weekday => sub {
    is Calendar::weekday(1, 1, 1), 1;
    is Calendar::weekday(1, 12, 31), 1;
    is Calendar::weekday(4, 2, 29), 7;
    is Calendar::weekday(400, 12, 31), 7;
    is Calendar::weekday(1600, 2, 29), 2;
    is Calendar::weekday(1900, 3, 1), 4;
    is Calendar::weekday(1970, 1, 1), 4;
    is Calendar::weekday(1999, 12, 31), 5;
    is Calendar::weekday(2000, 1, 1), 6;
    is Calendar::weekday(2000, 2, 29), 2;
    is Calendar::weekday(2023, 12, 31), 7;
    is Calendar::weekday(2024, 2, 29), 4;
    is Calendar::weekday(2024, 12, 30), 1;
    is Calendar::weekday(2026, 12, 27), 7;
    is Calendar::weekday(2100, 2, 28), 7;
};

subtest iso_week => sub {
    is Calendar::iso_week(1, 1, 1), 1;
    is Calendar::iso_week(1, 12, 31), 1;
    is Calendar::iso_week(4, 2, 29), 9;
    is Calendar::iso_week(400, 12, 31), 52;
    is Calendar::iso_week(1600, 2, 29), 9;
    is Calendar::iso_week(1900, 3, 1), 9;
    is Calendar::iso_week(1970, 1, 1), 1;
    is Calendar::iso_week(1999, 12, 31), 52;
    is Calendar::iso_week(2000, 1, 1), 52;
    is Calendar::iso_week(2000, 2, 29), 9;
    is Calendar::iso_week(2023, 12, 31), 52;
    is Calendar::iso_week(2024, 2, 29), 9;
    is Calendar::iso_week(2024, 12, 30), 1;
    is Calendar::iso_week(2026, 12, 27), 52;
    is Calendar::iso_week(2100, 2, 28), 8;
    is Calendar::iso_week(2021, 1, 3), 53;
    is Calendar::iso_week(2021, 1, 4), 1;
    is Calendar::iso_week(2027, 1, 1), 53;
};

subtest add_days => sub {
    is [ Calendar::add_days(2024, 2, 28, 1) ], [ 2024, 2, 29 ];
    is [ Calendar::add_days(2024, 2, 28, 2) ], [ 2024, 3, 1 ];
    is [ Calendar::add_days(2024, 12, 31, 1) ], [ 2025, 1, 1 ];
    is [ Calendar::add_days(2024, 1, 1, -1) ], [ 2023, 12, 31 ];
    is [ Calendar::add_days(2000, 1, 1, 10000) ], [ 2027, 5, 19 ];
};

subtest add_months => sub {
    is [ Calendar::add_months(2024, 1, 31, 1) ], [ 2024, 2, 29 ];
    is [ Calendar::add_months(2023, 1, 31, 1) ], [ 2023, 2, 28 ];
    is [ Calendar::add_months(2024, 11, 15, 2) ], [ 2025, 1, 15 ];
    is [ Calendar::add_months(2024, 1, 31, -1) ], [ 2023, 12, 31 ];
    is [ Calendar::add_months(2024, 3, 30, 12) ], [ 2025, 3, 30 ];
    is [ Calendar::add_months(2024, 12, 1, 0) ], [ 2024, 12, 1 ];
};

subtest age => sub {
    is Calendar::age(2000, 6, 15, 2024, 6, 14), 23;
    is Calendar::age(2000, 6, 15, 2024, 6, 15), 24;
    is Calendar::age(2000, 6, 15, 2024, 6, 16), 24;
    is Calendar::age(2000, 6, 15, 2024, 5, 20), 23;
    is Calendar::age(2000, 6, 15, 2024, 7, 1), 24;
};

subtest workdays => sub {
    is Calendar::workdays(0, 0), 1;
    is Calendar::workdays(0, 6), 5;
    is Calendar::workdays(4, 5), 1;
    is Calendar::workdays(5, 6), 0;
    is Calendar::workdays(3, 30), 20;
    is Calendar::workdays(10, 9), 0;
    is Calendar::workdays(738885, 739250), 262;
};

subtest nth_weekday => sub {
    is Calendar::nth_weekday(2024, 11, 4, 4), 28;
    is Calendar::nth_weekday(2024, 5, 1, 1), 6;
    is Calendar::nth_weekday(2024, 3, 5, 5), 29;
    is Calendar::nth_weekday(2024, 2, 5, 5), 0;
    is Calendar::nth_weekday(2024, 9, 1, 1), 2;
    is Calendar::nth_weekday(2024, 9, 7, 1), 1;
    is Calendar::nth_weekday(2024, 9, 7, 5), 29;
};

subtest overlap => sub {
    is Calendar::overlap(1, 5, 3, 8), 3;
    is Calendar::overlap(3, 8, 1, 5), 3;
    is Calendar::overlap(1, 5, 5, 8), 1;
    is Calendar::overlap(1, 5, 6, 8), 0;
    is Calendar::overlap(1, 9, 3, 4), 2;
    is Calendar::overlap(3, 4, 1, 9), 2;
    is Calendar::overlap(1, 1, 9, 9), 0;
};

subtest easter => sub {
    is [ Calendar::easter(1818) ], [ 3, 22 ];
    is [ Calendar::easter(1943) ], [ 4, 25 ];
    is [ Calendar::easter(1954) ], [ 4, 18 ];
    is [ Calendar::easter(1961) ], [ 4, 2 ];
    is [ Calendar::easter(1981) ], [ 4, 19 ];
    is [ Calendar::easter(2000) ], [ 4, 23 ];
    is [ Calendar::easter(2024) ], [ 3, 31 ];
    is [ Calendar::easter(2025) ], [ 4, 20 ];
    is [ Calendar::easter(2026) ], [ 4, 5 ];
    is [ Calendar::easter(2038) ], [ 4, 25 ];
};

subtest 'there and back' => sub {
    for (my $number = 0; $number < 800000; $number += 9973) {
        is Calendar::day_number(Calendar::from_day_number($number)), $number;
    }
};

done_testing;

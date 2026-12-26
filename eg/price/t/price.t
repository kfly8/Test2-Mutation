use v5.38;
use Test2::V0;
use Price;

is Price::discounted(1000, 1, 0), 900,  'a member';
is Price::discounted(9000, 0, 1), 8100, 'a big order with a coupon';
is Price::discounted(1000, 0, 0), 1000, 'anybody else';

done_testing;

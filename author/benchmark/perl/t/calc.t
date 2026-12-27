use v5.38;
use Test2::V0;
use Calc;
subtest leap => sub {
    is Calc::leap(2000), 1;
    is Calc::leap(1900), 0;
    is Calc::leap(2024), 1;
    is Calc::leap(2023), 0;
};
subtest clamp => sub {
    is Calc::clamp(5, 1, 10), 5;
    is Calc::clamp(0, 1, 10), 1;
    is Calc::clamp(11, 1, 10), 10;
    is Calc::clamp(1, 1, 10), 1;
};
subtest triangle => sub {
    is Calc::triangle(3, 3, 3), 'equilateral';
    is Calc::triangle(3, 3, 2), 'isosceles';
    is Calc::triangle(2, 3, 3), 'isosceles';
    is Calc::triangle(3, 4, 5), 'scalene';
    is Calc::triangle(1, 2, 3), 'none';
    is Calc::triangle(0, 1, 1), 'none';
};
subtest grade => sub {
    is Calc::grade(95), 'A';
    is Calc::grade(90), 'A';
    is Calc::grade(85), 'B';
    is Calc::grade(70), 'C';
    is Calc::grade(10), 'F';
};
subtest search => sub {
    is Calc::search([1, 3, 5, 7, 9], 7), 3;
    is Calc::search([1, 3, 5, 7, 9], 1), 0;
    is Calc::search([1, 3, 5, 7, 9], 4), -1;
    is Calc::search([], 4), -1;
};
subtest fizz => sub {
    is Calc::fizz(15), 'FizzBuzz';
    is Calc::fizz(9), 'Fizz';
    is Calc::fizz(10), 'Buzz';
    is Calc::fizz(7), '7';
};
subtest overlaps => sub {
    is Calc::overlaps(1, 5, 4, 9), 1;
    is Calc::overlaps(1, 5, 6, 9), 0;
    is Calc::overlaps(6, 9, 1, 5), 0;
    is Calc::overlaps(1, 9, 3, 4), 1;
};
subtest compare => sub {
    is Calc::compare([1, 2, 3], [1, 2, 3]), 0;
    is Calc::compare([1, 2, 4], [1, 2, 3]), 1;
    is Calc::compare([1, 2, 3], [1, 3, 0]), -1;
    is Calc::compare([1, 2], [1, 2, 1]), -1;
};
done_testing;

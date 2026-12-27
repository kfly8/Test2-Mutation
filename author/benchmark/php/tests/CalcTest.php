<?php
use PHPUnit\Framework\TestCase;
use App\Calc;
final class CalcTest extends TestCase
{
    public function testLeap(): void
    {
        $this->assertSame(1, Calc::leap(2000));
        $this->assertSame(0, Calc::leap(1900));
        $this->assertSame(1, Calc::leap(2024));
        $this->assertSame(0, Calc::leap(2023));
    }
    public function testClamp(): void
    {
        $this->assertSame(5, Calc::clamp(5, 1, 10));
        $this->assertSame(1, Calc::clamp(0, 1, 10));
        $this->assertSame(10, Calc::clamp(11, 1, 10));
        $this->assertSame(1, Calc::clamp(1, 1, 10));
    }
    public function testTriangle(): void
    {
        $this->assertSame('equilateral', Calc::triangle(3, 3, 3));
        $this->assertSame('isosceles', Calc::triangle(3, 3, 2));
        $this->assertSame('isosceles', Calc::triangle(2, 3, 3));
        $this->assertSame('scalene', Calc::triangle(3, 4, 5));
        $this->assertSame('none', Calc::triangle(1, 2, 3));
        $this->assertSame('none', Calc::triangle(0, 1, 1));
    }
    public function testGrade(): void
    {
        $this->assertSame('A', Calc::grade(95));
        $this->assertSame('A', Calc::grade(90));
        $this->assertSame('B', Calc::grade(85));
        $this->assertSame('C', Calc::grade(70));
        $this->assertSame('F', Calc::grade(10));
    }
    public function testSearch(): void
    {
        $this->assertSame(3, Calc::search([1, 3, 5, 7, 9], 7));
        $this->assertSame(0, Calc::search([1, 3, 5, 7, 9], 1));
        $this->assertSame(-1, Calc::search([1, 3, 5, 7, 9], 4));
        $this->assertSame(-1, Calc::search([], 4));
    }
    public function testFizz(): void
    {
        $this->assertSame('FizzBuzz', Calc::fizz(15));
        $this->assertSame('Fizz', Calc::fizz(9));
        $this->assertSame('Buzz', Calc::fizz(10));
        $this->assertSame('7', Calc::fizz(7));
    }
    public function testOverlaps(): void
    {
        $this->assertSame(1, Calc::overlaps(1, 5, 4, 9));
        $this->assertSame(0, Calc::overlaps(1, 5, 6, 9));
        $this->assertSame(0, Calc::overlaps(6, 9, 1, 5));
        $this->assertSame(1, Calc::overlaps(1, 9, 3, 4));
    }
    public function testCompare(): void
    {
        $this->assertSame(0, Calc::compare([1, 2, 3], [1, 2, 3]));
        $this->assertSame(1, Calc::compare([1, 2, 4], [1, 2, 3]));
        $this->assertSame(-1, Calc::compare([1, 2, 3], [1, 3, 0]));
        $this->assertSame(-1, Calc::compare([1, 2], [1, 2, 1]));
    }
}

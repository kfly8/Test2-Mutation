import assert from 'node:assert';
import * as calc from '../src/calc.mjs';
it('leap', () => {
  assert.strictEqual(calc.leap(2000), 1);
  assert.strictEqual(calc.leap(1900), 0);
  assert.strictEqual(calc.leap(2024), 1);
  assert.strictEqual(calc.leap(2023), 0);
});
it('clamp', () => {
  assert.strictEqual(calc.clamp(5, 1, 10), 5);
  assert.strictEqual(calc.clamp(0, 1, 10), 1);
  assert.strictEqual(calc.clamp(11, 1, 10), 10);
  assert.strictEqual(calc.clamp(1, 1, 10), 1);
});
it('triangle', () => {
  assert.strictEqual(calc.triangle(3, 3, 3), 'equilateral');
  assert.strictEqual(calc.triangle(3, 3, 2), 'isosceles');
  assert.strictEqual(calc.triangle(2, 3, 3), 'isosceles');
  assert.strictEqual(calc.triangle(3, 4, 5), 'scalene');
  assert.strictEqual(calc.triangle(1, 2, 3), 'none');
  assert.strictEqual(calc.triangle(0, 1, 1), 'none');
});
it('grade', () => {
  assert.strictEqual(calc.grade(95), 'A');
  assert.strictEqual(calc.grade(90), 'A');
  assert.strictEqual(calc.grade(85), 'B');
  assert.strictEqual(calc.grade(70), 'C');
  assert.strictEqual(calc.grade(10), 'F');
});
it('search', () => {
  assert.strictEqual(calc.search([1, 3, 5, 7, 9], 7), 3);
  assert.strictEqual(calc.search([1, 3, 5, 7, 9], 1), 0);
  assert.strictEqual(calc.search([1, 3, 5, 7, 9], 4), -1);
  assert.strictEqual(calc.search([], 4), -1);
});
it('fizz', () => {
  assert.strictEqual(calc.fizz(15), 'FizzBuzz');
  assert.strictEqual(calc.fizz(9), 'Fizz');
  assert.strictEqual(calc.fizz(10), 'Buzz');
  assert.strictEqual(calc.fizz(7), '7');
});
it('overlaps', () => {
  assert.strictEqual(calc.overlaps(1, 5, 4, 9), 1);
  assert.strictEqual(calc.overlaps(1, 5, 6, 9), 0);
  assert.strictEqual(calc.overlaps(6, 9, 1, 5), 0);
  assert.strictEqual(calc.overlaps(1, 9, 3, 4), 1);
});
it('compare', () => {
  assert.strictEqual(calc.compare([1, 2, 3], [1, 2, 3]), 0);
  assert.strictEqual(calc.compare([1, 2, 4], [1, 2, 3]), 1);
  assert.strictEqual(calc.compare([1, 2, 3], [1, 3, 0]), -1);
  assert.strictEqual(calc.compare([1, 2], [1, 2, 1]), -1);
});

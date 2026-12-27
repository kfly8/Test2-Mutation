// The same cases as in ../../../perl/calendar/t/calendar.t
import assert from 'node:assert';
import * as calendar from '../src/calendar.mjs';

it('isLeapYear', () => {
  assert.ok(!calendar.isLeapYear(2023));
  assert.ok(calendar.isLeapYear(2024));
  assert.ok(!calendar.isLeapYear(1900));
  assert.ok(calendar.isLeapYear(2000));
  assert.ok(!calendar.isLeapYear(2100));
  assert.ok(calendar.isLeapYear(2400));
});

it('daysInMonth', () => {
  assert.strictEqual(calendar.daysInMonth(2023, 1), 31);
  assert.strictEqual(calendar.daysInMonth(2023, 2), 28);
  assert.strictEqual(calendar.daysInMonth(2023, 3), 31);
  assert.strictEqual(calendar.daysInMonth(2023, 4), 30);
  assert.strictEqual(calendar.daysInMonth(2023, 5), 31);
  assert.strictEqual(calendar.daysInMonth(2023, 6), 30);
  assert.strictEqual(calendar.daysInMonth(2023, 7), 31);
  assert.strictEqual(calendar.daysInMonth(2023, 8), 31);
  assert.strictEqual(calendar.daysInMonth(2023, 9), 30);
  assert.strictEqual(calendar.daysInMonth(2023, 10), 31);
  assert.strictEqual(calendar.daysInMonth(2023, 11), 30);
  assert.strictEqual(calendar.daysInMonth(2023, 12), 31);
  assert.strictEqual(calendar.daysInMonth(2024, 2), 29);
});

it('isValid', () => {
  assert.ok(calendar.isValid(1, 1, 1));
  assert.ok(!calendar.isValid(0, 1, 1));
  assert.ok(!calendar.isValid(2024, 0, 1));
  assert.ok(calendar.isValid(2024, 1, 1));
  assert.ok(calendar.isValid(2024, 12, 31));
  assert.ok(!calendar.isValid(2024, 13, 1));
  assert.ok(!calendar.isValid(2024, 2, 0));
  assert.ok(calendar.isValid(2024, 2, 29));
  assert.ok(!calendar.isValid(2023, 2, 29));
  assert.ok(!calendar.isValid(2024, 4, 31));
});

it('dayNumber', () => {
  assert.strictEqual(calendar.dayNumber(1, 1, 1), 0);
  assert.strictEqual(calendar.dayNumber(1, 12, 31), 364);
  assert.strictEqual(calendar.dayNumber(4, 2, 29), 1154);
  assert.strictEqual(calendar.dayNumber(400, 12, 31), 146096);
  assert.strictEqual(calendar.dayNumber(1600, 2, 29), 584081);
  assert.strictEqual(calendar.dayNumber(1900, 3, 1), 693654);
  assert.strictEqual(calendar.dayNumber(1970, 1, 1), 719162);
  assert.strictEqual(calendar.dayNumber(1999, 12, 31), 730118);
  assert.strictEqual(calendar.dayNumber(2000, 1, 1), 730119);
  assert.strictEqual(calendar.dayNumber(2000, 2, 29), 730178);
  assert.strictEqual(calendar.dayNumber(2023, 12, 31), 738884);
  assert.strictEqual(calendar.dayNumber(2024, 2, 29), 738944);
  assert.strictEqual(calendar.dayNumber(2024, 12, 30), 739249);
  assert.strictEqual(calendar.dayNumber(2026, 12, 27), 739976);
  assert.strictEqual(calendar.dayNumber(2100, 2, 28), 766702);
});

it('fromDayNumber', () => {
  assert.deepStrictEqual(calendar.fromDayNumber(0), [1, 1, 1]);
  assert.deepStrictEqual(calendar.fromDayNumber(364), [1, 12, 31]);
  assert.deepStrictEqual(calendar.fromDayNumber(1154), [4, 2, 29]);
  assert.deepStrictEqual(calendar.fromDayNumber(146096), [400, 12, 31]);
  assert.deepStrictEqual(calendar.fromDayNumber(584081), [1600, 2, 29]);
  assert.deepStrictEqual(calendar.fromDayNumber(693654), [1900, 3, 1]);
  assert.deepStrictEqual(calendar.fromDayNumber(719162), [1970, 1, 1]);
  assert.deepStrictEqual(calendar.fromDayNumber(730118), [1999, 12, 31]);
  assert.deepStrictEqual(calendar.fromDayNumber(730119), [2000, 1, 1]);
  assert.deepStrictEqual(calendar.fromDayNumber(730178), [2000, 2, 29]);
  assert.deepStrictEqual(calendar.fromDayNumber(738884), [2023, 12, 31]);
  assert.deepStrictEqual(calendar.fromDayNumber(738944), [2024, 2, 29]);
  assert.deepStrictEqual(calendar.fromDayNumber(739249), [2024, 12, 30]);
  assert.deepStrictEqual(calendar.fromDayNumber(739976), [2026, 12, 27]);
  assert.deepStrictEqual(calendar.fromDayNumber(766702), [2100, 2, 28]);
});

it('weekday', () => {
  assert.strictEqual(calendar.weekday(1, 1, 1), 1);
  assert.strictEqual(calendar.weekday(1, 12, 31), 1);
  assert.strictEqual(calendar.weekday(4, 2, 29), 7);
  assert.strictEqual(calendar.weekday(400, 12, 31), 7);
  assert.strictEqual(calendar.weekday(1600, 2, 29), 2);
  assert.strictEqual(calendar.weekday(1900, 3, 1), 4);
  assert.strictEqual(calendar.weekday(1970, 1, 1), 4);
  assert.strictEqual(calendar.weekday(1999, 12, 31), 5);
  assert.strictEqual(calendar.weekday(2000, 1, 1), 6);
  assert.strictEqual(calendar.weekday(2000, 2, 29), 2);
  assert.strictEqual(calendar.weekday(2023, 12, 31), 7);
  assert.strictEqual(calendar.weekday(2024, 2, 29), 4);
  assert.strictEqual(calendar.weekday(2024, 12, 30), 1);
  assert.strictEqual(calendar.weekday(2026, 12, 27), 7);
  assert.strictEqual(calendar.weekday(2100, 2, 28), 7);
});

it('isoWeek', () => {
  assert.strictEqual(calendar.isoWeek(1, 1, 1), 1);
  assert.strictEqual(calendar.isoWeek(1, 12, 31), 1);
  assert.strictEqual(calendar.isoWeek(4, 2, 29), 9);
  assert.strictEqual(calendar.isoWeek(400, 12, 31), 52);
  assert.strictEqual(calendar.isoWeek(1600, 2, 29), 9);
  assert.strictEqual(calendar.isoWeek(1900, 3, 1), 9);
  assert.strictEqual(calendar.isoWeek(1970, 1, 1), 1);
  assert.strictEqual(calendar.isoWeek(1999, 12, 31), 52);
  assert.strictEqual(calendar.isoWeek(2000, 1, 1), 52);
  assert.strictEqual(calendar.isoWeek(2000, 2, 29), 9);
  assert.strictEqual(calendar.isoWeek(2023, 12, 31), 52);
  assert.strictEqual(calendar.isoWeek(2024, 2, 29), 9);
  assert.strictEqual(calendar.isoWeek(2024, 12, 30), 1);
  assert.strictEqual(calendar.isoWeek(2026, 12, 27), 52);
  assert.strictEqual(calendar.isoWeek(2100, 2, 28), 8);
  assert.strictEqual(calendar.isoWeek(2021, 1, 3), 53);
  assert.strictEqual(calendar.isoWeek(2021, 1, 4), 1);
  assert.strictEqual(calendar.isoWeek(2027, 1, 1), 53);
});

it('addDays', () => {
  assert.deepStrictEqual(calendar.addDays(2024, 2, 28, 1), [2024, 2, 29]);
  assert.deepStrictEqual(calendar.addDays(2024, 2, 28, 2), [2024, 3, 1]);
  assert.deepStrictEqual(calendar.addDays(2024, 12, 31, 1), [2025, 1, 1]);
  assert.deepStrictEqual(calendar.addDays(2024, 1, 1, -1), [2023, 12, 31]);
  assert.deepStrictEqual(calendar.addDays(2000, 1, 1, 10000), [2027, 5, 19]);
});

it('addMonths', () => {
  assert.deepStrictEqual(calendar.addMonths(2024, 1, 31, 1), [2024, 2, 29]);
  assert.deepStrictEqual(calendar.addMonths(2023, 1, 31, 1), [2023, 2, 28]);
  assert.deepStrictEqual(calendar.addMonths(2024, 11, 15, 2), [2025, 1, 15]);
  assert.deepStrictEqual(calendar.addMonths(2024, 1, 31, -1), [2023, 12, 31]);
  assert.deepStrictEqual(calendar.addMonths(2024, 3, 30, 12), [2025, 3, 30]);
  assert.deepStrictEqual(calendar.addMonths(2024, 12, 1, 0), [2024, 12, 1]);
});

it('age', () => {
  assert.strictEqual(calendar.age(2000, 6, 15, 2024, 6, 14), 23);
  assert.strictEqual(calendar.age(2000, 6, 15, 2024, 6, 15), 24);
  assert.strictEqual(calendar.age(2000, 6, 15, 2024, 6, 16), 24);
  assert.strictEqual(calendar.age(2000, 6, 15, 2024, 5, 20), 23);
  assert.strictEqual(calendar.age(2000, 6, 15, 2024, 7, 1), 24);
});

it('workdays', () => {
  assert.strictEqual(calendar.workdays(0, 0), 1);
  assert.strictEqual(calendar.workdays(0, 6), 5);
  assert.strictEqual(calendar.workdays(4, 5), 1);
  assert.strictEqual(calendar.workdays(5, 6), 0);
  assert.strictEqual(calendar.workdays(3, 30), 20);
  assert.strictEqual(calendar.workdays(10, 9), 0);
  assert.strictEqual(calendar.workdays(738885, 739250), 262);
});

it('nthWeekday', () => {
  assert.strictEqual(calendar.nthWeekday(2024, 11, 4, 4), 28);
  assert.strictEqual(calendar.nthWeekday(2024, 5, 1, 1), 6);
  assert.strictEqual(calendar.nthWeekday(2024, 3, 5, 5), 29);
  assert.strictEqual(calendar.nthWeekday(2024, 2, 5, 5), 0);
  assert.strictEqual(calendar.nthWeekday(2024, 9, 1, 1), 2);
  assert.strictEqual(calendar.nthWeekday(2024, 9, 7, 1), 1);
  assert.strictEqual(calendar.nthWeekday(2024, 9, 7, 5), 29);
});

it('overlap', () => {
  assert.strictEqual(calendar.overlap(1, 5, 3, 8), 3);
  assert.strictEqual(calendar.overlap(3, 8, 1, 5), 3);
  assert.strictEqual(calendar.overlap(1, 5, 5, 8), 1);
  assert.strictEqual(calendar.overlap(1, 5, 6, 8), 0);
  assert.strictEqual(calendar.overlap(1, 9, 3, 4), 2);
  assert.strictEqual(calendar.overlap(3, 4, 1, 9), 2);
  assert.strictEqual(calendar.overlap(1, 1, 9, 9), 0);
});

it('easter', () => {
  assert.deepStrictEqual(calendar.easter(1818), [3, 22]);
  assert.deepStrictEqual(calendar.easter(1943), [4, 25]);
  assert.deepStrictEqual(calendar.easter(1954), [4, 18]);
  assert.deepStrictEqual(calendar.easter(1961), [4, 2]);
  assert.deepStrictEqual(calendar.easter(1981), [4, 19]);
  assert.deepStrictEqual(calendar.easter(2000), [4, 23]);
  assert.deepStrictEqual(calendar.easter(2024), [3, 31]);
  assert.deepStrictEqual(calendar.easter(2025), [4, 20]);
  assert.deepStrictEqual(calendar.easter(2026), [4, 5]);
  assert.deepStrictEqual(calendar.easter(2038), [4, 25]);
});

it('there and back', () => {
  for (let number = 0; number < 800000; number += 9973) {
    assert.strictEqual(calendar.dayNumber(...calendar.fromDayNumber(number)), number);
  }
});

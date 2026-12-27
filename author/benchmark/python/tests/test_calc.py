from calc import core


def test_leap():
    assert core.leap(2000) == 1
    assert core.leap(1900) == 0
    assert core.leap(2024) == 1
    assert core.leap(2023) == 0


def test_clamp():
    assert core.clamp(5, 1, 10) == 5
    assert core.clamp(0, 1, 10) == 1
    assert core.clamp(11, 1, 10) == 10
    assert core.clamp(1, 1, 10) == 1


def test_triangle():
    assert core.triangle(3, 3, 3) == 'equilateral'
    assert core.triangle(3, 3, 2) == 'isosceles'
    assert core.triangle(2, 3, 3) == 'isosceles'
    assert core.triangle(3, 4, 5) == 'scalene'
    assert core.triangle(1, 2, 3) == 'none'
    assert core.triangle(0, 1, 1) == 'none'


def test_grade():
    assert core.grade(95) == 'A'
    assert core.grade(90) == 'A'
    assert core.grade(85) == 'B'
    assert core.grade(70) == 'C'
    assert core.grade(10) == 'F'


def test_search():
    assert core.search([1, 3, 5, 7, 9], 7) == 3
    assert core.search([1, 3, 5, 7, 9], 1) == 0
    assert core.search([1, 3, 5, 7, 9], 4) == -1
    assert core.search([], 4) == -1


def test_fizz():
    assert core.fizz(15) == 'FizzBuzz'
    assert core.fizz(9) == 'Fizz'
    assert core.fizz(10) == 'Buzz'
    assert core.fizz(7) == '7'


def test_overlaps():
    assert core.overlaps(1, 5, 4, 9) == 1
    assert core.overlaps(1, 5, 6, 9) == 0
    assert core.overlaps(6, 9, 1, 5) == 0
    assert core.overlaps(1, 9, 3, 4) == 1


def test_compare():
    assert core.compare([1, 2, 3], [1, 2, 3]) == 0
    assert core.compare([1, 2, 4], [1, 2, 3]) == 1
    assert core.compare([1, 2, 3], [1, 3, 0]) == -1
    assert core.compare([1, 2], [1, 2, 1]) == -1

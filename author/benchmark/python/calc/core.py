def leap(y):
    return 1 if y % 4 == 0 and y % 100 != 0 or y % 400 == 0 else 0


def clamp(x, low, high):
    if x < low:
        return low
    if x > high:
        return high
    return x


def triangle(a, b, c):
    if a + b <= c or a + c <= b or b + c <= a:
        return 'none'
    if a == b and b == c:
        return 'equilateral'
    if a == b or b == c or a == c:
        return 'isosceles'
    return 'scalene'


def grade(score):
    if score >= 90:
        return 'A'
    if score >= 80:
        return 'B'
    if score >= 70:
        return 'C'
    return 'F'


def fizz(n):
    if n % 3 == 0 and n % 5 == 0:
        return 'FizzBuzz'
    if n % 3 == 0:
        return 'Fizz'
    if n % 5 == 0:
        return 'Buzz'
    return str(n)


def overlaps(from1, to1, from2, to2):
    return 1 if from1 <= to2 and from2 <= to1 else 0

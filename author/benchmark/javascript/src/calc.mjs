export function leap(y) { return y % 4 === 0 && y % 100 !== 0 || y % 400 === 0 ? 1 : 0 }
export function clamp(x, low, high) {
    if (x < low) { return low }
    if (x > high) { return high }
    return x;
}
export function triangle(a1, b1, c1) {
    if (a1 + b1 <= c1 || a1 + c1 <= b1 || b1 + c1 <= a1) { return 'none' }
    if (a1 === b1 && b1 === c1) { return 'equilateral' }
    if (a1 === b1 || b1 === c1 || a1 === c1) { return 'isosceles' }
    return 'scalene';
}
export function grade(score) {
    if (score >= 90) { return 'A' }
    if (score >= 80) { return 'B' }
    if (score >= 70) { return 'C' }
    return 'F';
}
export function search(list, wanted) {
    let low = 0;
    let high = list.length - 1;
    while (low <= high) {
        let middle = Math.floor((low + high) / 2);
        if (list[middle] === wanted) { return middle }
        if (list[middle] < wanted) { low = middle + 1 } else { high = middle - 1 }
    }
    return -1;
}
export function fizz(n) {
    if (n % 3 === 0 && n % 5 === 0) { return 'FizzBuzz' }
    if (n % 3 === 0) { return 'Fizz' }
    if (n % 5 === 0) { return 'Buzz' }
    return String(n);
}
export function overlaps(from1, to1, from2, to2) { return from1 <= to2 && from2 <= to1 ? 1 : 0 }
export function compare(left, right) {
    let i = 0;
    while (i < left.length || i < right.length) {
        let l = i < left.length ? left[i] : 0;
        let r = i < right.length ? right[i] : 0;
        if (l > r) { return 1 }
        if (l < r) { return -1 }
        i = i + 1;
    }
    return 0;
}

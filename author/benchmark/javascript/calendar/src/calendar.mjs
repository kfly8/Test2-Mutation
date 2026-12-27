// The same as ../../../perl/calendar/lib/Calendar.pm, function by function
const int = Math.trunc;

export function isLeapYear(year) {
  return year % 4 === 0 && year % 100 !== 0 || year % 400 === 0;
}

export function daysInMonth(year, month) {
  if (month === 2) { return isLeapYear(year) ? 29 : 28; }
  if (month === 4 || month === 6 || month === 9 || month === 11) { return 30; }
  return 31;
}

export function isValid(year, month, day) {
  return year >= 1 && month >= 1 && month <= 12 && day >= 1 && day <= daysInMonth(year, month);
}

// Days since 0001-01-01, a Monday
export function dayNumber(year, month, day) {
  const before = year - 1;
  let number = before * 365 + int(before / 4) - int(before / 100) + int(before / 400);
  for (let earlier = 1; earlier < month; earlier += 1) {
    number += daysInMonth(year, earlier);
  }
  return number + day - 1;
}

export function fromDayNumber(number) {
  let year = int(number / 366) + 1;
  while (dayNumber(year + 1, 1, 1) <= number) {
    year += 1;
  }
  let month = 1;
  let rest = number - dayNumber(year, 1, 1);
  while (rest >= daysInMonth(year, month)) {
    rest -= daysInMonth(year, month);
    month += 1;
  }
  return [year, month, rest + 1];
}

// 1 for Monday to 7 for Sunday
export function weekday(year, month, day) {
  return dayNumber(year, month, day) % 7 + 1;
}

export function isoWeek(year, month, day) {
  const thursday = dayNumber(year, month, day) - weekday(year, month, day) + 4;
  const [yearOfWeek] = fromDayNumber(thursday);
  return int((thursday - dayNumber(yearOfWeek, 1, 1)) / 7) + 1;
}

export function addDays(year, month, day, count) {
  return fromDayNumber(dayNumber(year, month, day) + count);
}

// The last day of the month when it is a shorter one
export function addMonths(year, month, day, count) {
  const months = year * 12 + month - 1 + count;
  const newYear = int(months / 12);
  const newMonth = months % 12 + 1;
  const last = daysInMonth(newYear, newMonth);
  return [newYear, newMonth, day > last ? last : day];
}

export function age(birthYear, birthMonth, birthDay, year, month, day) {
  let age = year - birthYear;
  if (month < birthMonth || month === birthMonth && day < birthDay) {
    age -= 1;
  }
  return age;
}

// From one day number to another, with both
export function workdays(from, to) {
  let count = 0;
  for (let number = from; number <= to; number += 1) {
    if (number % 7 < 5) { count += 1; }
  }
  return count;
}

// Such as the third Friday. 0 when there is none.
export function nthWeekday(year, month, wanted, nth) {
  const first = weekday(year, month, 1);
  const day = (wanted - first + 7) % 7 + 1 + (nth - 1) * 7;
  return day > daysInMonth(year, month) ? 0 : day;
}

// How many days two periods have in common
export function overlap(from1, to1, from2, to2) {
  const from = from1 > from2 ? from1 : from2;
  const to = to1 < to2 ? to1 : to2;
  return to < from ? 0 : to - from + 1;
}

export function easter(year) {
  const golden = year % 19;
  const century = int(year / 100);
  const rest = year % 100;
  const leaps = int(century / 4);
  const moon = int((century - int((century + 8) / 25) + 1) / 3);
  const epact = (19 * golden + century - leaps - moon + 15) % 30;
  const weekday = (32 + 2 * (century % 4) + 2 * int(rest / 4) - epact - rest % 4) % 7;
  const late = int((golden + 11 * epact + 22 * weekday) / 451);
  const position = epact + weekday - 7 * late + 114;
  return [int(position / 31), position % 31 + 1];
}

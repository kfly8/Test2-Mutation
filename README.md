# How fast is Test2::Mutation?

GitHub Actions writes this page after each change of [Test2::Mutation](https://github.com/kfly8/Test2-Mutation). The newest results are of [`ab881db`](https://github.com/kfly8/Test2-Mutation/commit/ab881dbd569b59b8f76bbd98ea104a1201328a60)
on 2026-12-31, on a machine with this processor: AMD EPYC 9V45 96-Core Processor.

## Well-known distributions from CPAN

![The time for the tests alone, and with all mutants, by distribution](speed.svg)

With their own tests. "Tests alone" is one run of `prove -lr t`.

| Distribution | Noticed | Tests alone | `-j 1` | `-j 4` |
| --- | ---: | ---: | ---: | ---: |
| Try-Tiny-0.32 | 15 of 15 | 0.40 s | 0.51 s | 0.25 s |
| HTTP-Date-6.08 | 77 of 95 | 0.25 s | 0.70 s | 0.50 s |
| URI-5.40 | 794 of 920 | 1.94 s | 13 s | 5.34 s |
| Moo-2.005005 | 343 of 434 | 2.29 s | 19 s | 8.81 s |

## The same logic in Perl and JavaScript

[StrykerJS](https://stryker-mutator.io/) is a widely used tool for JavaScript. Like Test2::Mutation, it keeps the tests loaded, runs only the
ones that reach a mutant, and counts to find loops that never end. So both should need about the same time for the same work.

This is a small library for dates, written twice, function by function, and with the same tests:
[Calendar.pm](https://github.com/kfly8/Test2-Mutation/blob/main/author/benchmark/perl/calendar/lib/Calendar.pm) and
[calendar.mjs](https://github.com/kfly8/Test2-Mutation/blob/main/author/benchmark/javascript/calendar/src/calendar.mjs).

|  | Test2::Mutation 0.0.5 | StrykerJS 10.2.0 | Devel::Mutator 0.03 | App::Test::Generator 0.57 |
| --- | ---: | ---: | ---: | ---: |
| Mutants | 157 | 143 | 104 | 90 |
| Noticed | 150 (96%) | 137 (96%) | 101 (97%) | 86 (96%) |
| Tests alone | 0.06 s | 0.28 s | 0.06 s | 0.06 s |
| One at a time | 0.76 s | 1.35 s | 12 s | 13 s |
| 4 at a time | 0.78 s | 1.60 s | - | - |
| Waiting | - | - | 50 s | 110 s |

Test2::Mutation and StrykerJS change the same operators in the same way: arithmetic, comparisons, `&&`, `||` and assignments.
Test2::Mutation also changes the conditions of `if`, `?:` and loops. StrykerJS has more kinds of changes, which are turned off here.

[Devel::Mutator](https://metacpan.org/pod/Devel::Mutator) and [App::Test::Generator](https://metacpan.org/pod/App::Test::Generator) run all tests again for each mutant, one after the other. They have other kinds of
changes, and fewer mutants. When one never ends, they wait for 10 seconds, as set here. "Waiting" is the sum of these, and not a part of
the time above.

## With other tools for Perl

[Devel::Mutator](https://metacpan.org/pod/Devel::Mutator) and [App::Test::Generator](https://metacpan.org/pod/App::Test::Generator) write each change to the file, and run all tests again. So each mutant takes about as long as the tests, or longer.
Test2::Mutation starts the tests once, and forks where a change first makes a difference. Only the rest of the test runs again.

| Distribution | Tool | Noticed | Time | Waiting |
| --- | --- | ---: | ---: | ---: |
| Try-Tiny-0.32 | Test2::Mutation 0.0.5 | 15 of 15 | 0.51 s | - |
|  | Devel::Mutator 0.03 | 4 of 11 | 4.65 s | - |
|  | App::Test::Generator 0.57 | 10 of 15 | 7.42 s | - |
| HTTP-Date-6.08 | Test2::Mutation 0.0.5 | 77 of 95 | 0.70 s | - |
|  | Devel::Mutator 0.03 | 47 of 50 | 13 s | 10 s |
|  | App::Test::Generator 0.57 | 41 of 53 | 18 s | 20 s |

All do one mutant after the other here. They do not change the same things, so the numbers of mutants tell nothing about how good
a tool is. "Waiting" is for mutants that never end, 10 seconds for each, and not a part of the time in this table.

## Tools of other languages

This is not about which tool is the best. It tells how much time a tool needs in addition to the tests, which take almost
none here: six functions without a loop, in 25 lines, and the same tests for them in each language. Every tool has its own
ideas of what to change, so the last column has the time for one mutant, one after the other.

| Tool | Version | Language | Noticed | Tests alone | One at a time | 4 at a time | For each mutant |
| --- | --- | --- | ---: | ---: | ---: | ---: | ---: |
| Test2::Mutation | 0.0.5 | Perl | 57 of 64 | 0.05 s | 0.25 s | 0.24 s | 4 ms |
| StrykerJS | 10.2.0 | JavaScript | 113 of 123 | 0.26 s | 1.09 s | 1.33 s | 9 ms |
| mutmut | 3.10.0 | Python | 83 of 92 | 0.37 s | 3.60 s | 2.15 s | 39 ms |
| Devel::Mutator | 0.03 | Perl | 33 of 34 | 0.05 s | 3.32 s | - | 98 ms |
| App::Test::Generator | 0.57 | Perl | 80 of 87 | 0.05 s | 10 s | - | 117 ms |
| Infection | 0.35.16 | PHP | 110 of 118 | 0.13 s | 14 s | 5.56 s | 120 ms |
| cosmic-ray | 8.9.0 | Python | 261 of 308 | 0.32 s | 88 s | - | 284 ms |

"-" is for the tools that cannot do this on their own.

A mutant of a loop may never end. Test2::Mutation and StrykerJS count how often the code runs, and stop it soon. The others
wait for some seconds, which can be nearly all of their time, but depends on their settings. This is why there are no loops.

## Earlier results

Of Test2::Mutation, with `-j 1` / `-j 4`. The machines are not always the same, so small differences mean nothing.

| Date | Commit | Processor | The small library | Try-Tiny-0.32 | HTTP-Date-6.08 | URI-5.40 | Moo-2.005005 |
| --- | --- | --- | ---: | ---: | ---: | ---: | ---: |
| 2026-12-31 | [`ab881db`](https://github.com/kfly8/Test2-Mutation/commit/ab881dbd569b59b8f76bbd98ea104a1201328a60) | AMD EPYC 9V45 96-Core Processor | 0.25 s / 0.24 s | 0.51 s / 0.25 s | 0.70 s / 0.50 s | 13 s / 5.34 s | 19 s / 8.81 s |
| 2026-12-31 | [`2ef3d79`](https://github.com/kfly8/Test2-Mutation/commit/2ef3d79c1a0875ac920c9f30837502d162df6d24) | AMD EPYC 7763 64-Core Processor | 0.36 s / 0.36 s | 0.90 s / 0.47 s | 1.24 s / 0.88 s | 20 s / 9.62 s | 31 s / 17 s |
| 2026-12-28 | [`15bf0a3`](https://github.com/kfly8/Test2-Mutation/commit/15bf0a3e5a2a66e3fd0167f01c87daf858a089a1) | AMD EPYC 9V74 80-Core Processor | 0.30 s / 0.30 s | 0.70 s / 0.34 s | 0.97 s / 0.67 s | 16 s / 6.96 s | 24 s / 12 s |
| 2026-12-28 | [`8831f95`](https://github.com/kfly8/Test2-Mutation/commit/8831f950d6262df98a6603b14726549cfcd25cf5) | AMD EPYC 7763 64-Core Processor | 0.36 s / 0.36 s | 0.88 s / 0.45 s | 1.22 s / 0.86 s | 19 s / 9.43 s | 29 s / 16 s |
| 2026-12-28 | [`be70975`](https://github.com/kfly8/Test2-Mutation/commit/be7097512eaa96c5500280fb9c4488a4f99c1497) | AMD EPYC 9V45 96-Core Processor | 0.24 s / 0.24 s | 0.56 s / 0.29 s | 0.80 s / 0.56 s | 14 s / 6.24 s | 22 s / 10 s |
| 2026-12-28 | [`7c62e50`](https://github.com/kfly8/Test2-Mutation/commit/7c62e50cb9f1be23b214ef1720778e9319ba795d) | INTEL(R) XEON(R) PLATINUM 8573C | 0.30 s / 0.31 s | 0.75 s / 0.38 s | 1.01 s / 0.71 s | 16 s / 7.48 s | 26 s / 13 s |
| 2026-12-28 | [`6058120`](https://github.com/kfly8/Test2-Mutation/commit/6058120a9c3c3767d5027d23efb0348051d33572) | AMD EPYC 7763 64-Core Processor | 0.37 s / 0.37 s | 0.88 s / 0.45 s | 1.22 s / 0.87 s | 19 s / 9.53 s | 29 s / 15 s |
| 2026-12-28 | [`b7af722`](https://github.com/kfly8/Test2-Mutation/commit/b7af72243dcb4ede20a3ad67d8c92edf8e74a30d) | Intel(R) Xeon(R) 6973P-C | 0.25 s / 0.25 s | 0.57 s / 0.27 s | 0.80 s / 0.59 s | 14 s / 5.52 s | 21 s / 9.29 s |
| 2026-12-28 | [`dea7a86`](https://github.com/kfly8/Test2-Mutation/commit/dea7a868be37a721e4a247e797de2ec2ea6548d4) | AMD EPYC 9V45 96-Core Processor | 0.24 s / 0.24 s | 0.51 s / 0.25 s | 0.73 s / 0.52 s | 12 s / 5.22 s | 18 s / 8.49 s |
| 2026-12-28 | [`1d285aa`](https://github.com/kfly8/Test2-Mutation/commit/1d285aad5c5359f38cbfedf339e8a585d06c610e) | Intel(R) Xeon(R) Platinum 8370C CPU @ 2.80GHz | 0.32 s / 0.33 s | 0.78 s / 0.40 s | 1.16 s / 0.80 s | 19 s / 8.51 s | 28 s / 14 s |
| 2026-12-28 | [`96c05da`](https://github.com/kfly8/Test2-Mutation/commit/96c05da3e5620084c8fda965b43c0f2728977574) | Intel(R) Xeon(R) 6975P-C | 0.24 s / 0.25 s | 0.54 s / 0.26 s | 0.76 s / 0.52 s | 13 s / 4.93 s | 19 s / 8.64 s |
| 2026-12-28 | [`de4e0a3`](https://github.com/kfly8/Test2-Mutation/commit/de4e0a35030d7b80625b6d43b7652849d04126ee) | AMD EPYC 7763 64-Core Processor | 0.38 s / 0.38 s | 0.88 s / 0.46 s | 1.23 s / 0.88 s | 20 s / 9.46 s | 29 s / 16 s |
| 2026-12-27 | [`93e4eec`](https://github.com/kfly8/Test2-Mutation/commit/93e4eec1246d8e24b8587af60276ea78a862b6ca) | AMD EPYC 9V74 80-Core Processor | 0.30 s / 0.31 s | 0.69 s / 0.33 s | 0.95 s / 0.67 s | 16 s / 6.87 s | 24 s / 11 s |
| 2026-12-27 | [`4091ca1`](https://github.com/kfly8/Test2-Mutation/commit/4091ca166d35f98fea4f8d78505c90a419d4c0f4) | AMD EPYC 9V74 80-Core Processor | 0.31 s / 0.31 s | 0.69 s / 0.35 s | 0.98 s / 0.68 s | 17 s / 7.08 s | 24 s / 11 s |
| 2026-12-27 | [`914ede8`](https://github.com/kfly8/Test2-Mutation/commit/914ede8ed1f97315febd719fe16d2a48c05aafc6) | Intel(R) Xeon(R) 6973P-C | 0.26 s / 0.26 s | 0.54 s / 0.26 s | 0.77 s / 0.54 s | 13 s / 5.28 s | 20 s / 8.97 s |
| 2026-12-27 | [`81d40fb`](https://github.com/kfly8/Test2-Mutation/commit/81d40fb5d1bcf277848dc28fe9ab36aa503c54aa) | AMD EPYC 7763 64-Core Processor | 0.35 s / 0.35 s | 0.85 s / 0.43 s | 1.19 s / 0.84 s | 18 s / 8.78 s | 26 s / 14 s |
| 2026-12-27 | [`2ff0484`](https://github.com/kfly8/Test2-Mutation/commit/2ff04846584fa6e5eed98ae682e4143f575e9b70) | AMD EPYC 9V74 80-Core Processor | 0.29 s / 0.29 s | 0.66 s / 0.33 s | 0.93 s / 0.65 s | 16 s / 6.46 s | 21 s / 9.93 s |
| 2026-12-27 | [`f5c422f`](https://github.com/kfly8/Test2-Mutation/commit/f5c422f4a9269b0cfef007f5b0bc23435bcd61ad) | AMD EPYC 9V74 80-Core Processor | 0.29 s / 0.29 s | 0.71 s / 0.34 s | 0.94 s / 0.66 s | 16 s / 6.54 s | 22 s / 10 s |
| 2026-12-27 | [`398960c`](https://github.com/kfly8/Test2-Mutation/commit/398960c78aee29dcb0b8430eb0f742809aaf105f) | AMD EPYC 9V74 80-Core Processor | 0.29 s / 0.29 s | 0.67 s / 0.34 s | 0.93 s / 0.67 s | 16 s / 6.71 s | 22 s / 11 s |
| 2026-12-27 | [`17de6d9`](https://github.com/kfly8/Test2-Mutation/commit/17de6d9de421f2a956b463760bd8d6f223cb6f3b) | AMD EPYC 9V45 96-Core Processor | 0.23 s / 0.23 s | 0.56 s / 0.27 s | 0.77 s / 0.56 s | 13 s / 5.46 s | 19 s / 9.43 s |

## How it is measured

[measure.pl](https://github.com/kfly8/Test2-Mutation/blob/main/author/benchmark/measure.pl) runs each command in a new container without a network, and nothing else
at the same time. The times are of the whole command, from its start to its end, without the start of the container. They
are the median of 5 runs for the tests alone and the small libraries with Test2::Mutation and StrykerJS, and of 3 runs for
the distributions from CPAN with Test2::Mutation. The others run once, as they take long. To try it with Docker:

```
perl author/benchmark/measure.pl > results.jsonl
perl author/benchmark/page.pl results.jsonl
```

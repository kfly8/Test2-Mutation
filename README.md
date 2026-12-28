# How fast is Test2::Mutation?

GitHub Actions writes this page after each change of [Test2::Mutation](https://github.com/kfly8/Test2-Mutation). The newest results are of [`dea7a86`](https://github.com/kfly8/Test2-Mutation/commit/dea7a868be37a721e4a247e797de2ec2ea6548d4)
on 2026-12-28, on a machine with this processor: AMD EPYC 9V45 96-Core Processor.

## Well-known distributions from CPAN

![The time for the tests alone, and with all mutants, by distribution](speed.svg)

With their own tests. "Tests alone" is one run of `prove -lr t`.

| Distribution | Noticed | Tests alone | `-j 1` | `-j 4` |
| --- | ---: | ---: | ---: | ---: |
| Try-Tiny-0.32 | 15 of 15 | 0.40 s | 0.51 s | 0.25 s |
| HTTP-Date-6.08 | 77 of 95 | 0.25 s | 0.73 s | 0.52 s |
| URI-5.40 | 794 of 920 | 1.98 s | 12 s | 5.22 s |
| Moo-2.005005 | 343 of 434 | 2.38 s | 18 s | 8.49 s |

## The same logic in Perl and JavaScript

[StrykerJS](https://stryker-mutator.io/) is a widely used tool for JavaScript. Like Test2::Mutation, it keeps the tests loaded, runs only the
ones that reach a mutant, and counts to find loops that never end. So both should need about the same time for the same work.

This is a small library for dates, written twice, function by function, and with the same tests:
[Calendar.pm](https://github.com/kfly8/Test2-Mutation/blob/main/author/benchmark/perl/calendar/lib/Calendar.pm) and
[calendar.mjs](https://github.com/kfly8/Test2-Mutation/blob/main/author/benchmark/javascript/calendar/src/calendar.mjs).

|  | Test2::Mutation 0.0.2 | StrykerJS 10.2.0 | Devel::Mutator 0.03 | App::Test::Generator 0.57 |
| --- | ---: | ---: | ---: | ---: |
| Mutants | 157 | 143 | 104 | 90 |
| Noticed | 150 (96%) | 137 (96%) | 101 (97%) | 86 (96%) |
| Tests alone | 0.06 s | 0.25 s | 0.06 s | 0.06 s |
| One at a time | 0.74 s | 1.21 s | 12 s | 14 s |
| 4 at a time | 0.73 s | 1.44 s | - | - |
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
| Try-Tiny-0.32 | Test2::Mutation 0.0.2 | 15 of 15 | 0.51 s | - |
|  | Devel::Mutator 0.03 | 4 of 11 | 4.64 s | - |
|  | App::Test::Generator 0.57 | 10 of 15 | 7.92 s | - |
| HTTP-Date-6.08 | Test2::Mutation 0.0.2 | 77 of 95 | 0.73 s | - |
|  | Devel::Mutator 0.03 | 47 of 50 | 13 s | 10 s |
|  | App::Test::Generator 0.57 | 41 of 53 | 17 s | 20 s |

All do one mutant after the other here. They do not change the same things, so the numbers of mutants tell nothing about how good
a tool is. "Waiting" is for mutants that never end, 10 seconds for each, and not a part of the time in this table.

## Tools of other languages

This is not about which tool is the best. It tells how much time a tool needs in addition to the tests, which take almost
none here: six functions without a loop, in 25 lines, and the same tests for them in each language. Every tool has its own
ideas of what to change, so the last column has the time for one mutant, one after the other.

| Tool | Version | Language | Noticed | Tests alone | One at a time | 4 at a time | For each mutant |
| --- | --- | --- | ---: | ---: | ---: | ---: | ---: |
| Test2::Mutation | 0.0.2 | Perl | 57 of 64 | 0.05 s | 0.24 s | 0.24 s | 4 ms |
| StrykerJS | 10.2.0 | JavaScript | 113 of 123 | 0.25 s | 1.07 s | 1.24 s | 9 ms |
| mutmut | 3.10.0 | Python | 83 of 92 | 0.30 s | 3.35 s | 1.90 s | 36 ms |
| Devel::Mutator | 0.03 | Perl | 33 of 34 | 0.05 s | 3.17 s | - | 93 ms |
| Infection | 0.35.16 | PHP | 110 of 118 | 0.12 s | 13 s | 5.36 s | 112 ms |
| App::Test::Generator | 0.57 | Perl | 80 of 87 | 0.05 s | 9.93 s | - | 114 ms |
| cosmic-ray | 8.9.0 | Python | 261 of 308 | 0.30 s | 76 s | - | 248 ms |

"-" is for the tools that cannot do this on their own.

A mutant of a loop may never end. Test2::Mutation and StrykerJS count how often the code runs, and stop it soon. The others
wait for some seconds, which can be nearly all of their time, but depends on their settings. This is why there are no loops.

## Earlier results

Of Test2::Mutation, with `-j 1` / `-j 4`. The machines are not always the same, so small differences mean nothing.

| Date | Commit | Processor | The small library | Try-Tiny-0.32 | HTTP-Date-6.08 | URI-5.40 | Moo-2.005005 |
| --- | --- | --- | ---: | ---: | ---: | ---: | ---: |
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
| 2026-12-27 | [`e1f51f2`](https://github.com/kfly8/Test2-Mutation/commit/e1f51f23c9cafde41aad1755f6628199313c2dc9) | INTEL(R) XEON(R) PLATINUM 8573C | 0.27 s / 0.28 s | 0.69 s / 0.36 s | 0.97 s / 0.68 s | 16 s / 6.72 s | 23 s / 11 s |
| 2026-12-27 | [`5745496`](https://github.com/kfly8/Test2-Mutation/commit/5745496db79de5a326eae923b02ff2c95fcefce8) | AMD EPYC 9V45 96-Core Processor | 0.22 s / 0.22 s | 0.49 s / 0.24 s | 0.69 s / 0.49 s | 11 s / 4.72 s | 16 s / 7.87 s |
| 2026-12-27 | [`1d293fd`](https://github.com/kfly8/Test2-Mutation/commit/1d293fd18e9a4b9a0ec5298c584bf066cdced7db) | Intel(R) Xeon(R) 6975P-C | 0.22 s / 0.22 s | 0.52 s / 0.25 s | 0.75 s / 0.53 s | 12 s / 4.73 s | 18 s / 8.15 s |
| 2026-12-27 | [`d05856a`](https://github.com/kfly8/Test2-Mutation/commit/d05856a684b78672a6631cdcf37ed95dd39d8388) | AMD EPYC 9V74 80-Core Processor | 0.27 s / 0.27 s | 0.67 s / 0.32 s | 0.94 s / 0.66 s | 16 s / 6.51 s | 22 s / 10 s |
| 2026-12-27 | [`87ca93b`](https://github.com/kfly8/Test2-Mutation/commit/87ca93b38fc0b5531efa7a7bf9f86dd4c83f8044) | INTEL(R) XEON(R) PLATINUM 8573C | 0.26 s / 0.26 s | 0.65 s / 0.32 s | 0.91 s / 0.64 s | 15 s / 6.56 s | 24 s / 11 s |
| 2026-12-27 | [`68e281e`](https://github.com/kfly8/Test2-Mutation/commit/68e281ecb83090f22c9429c627b87ed9b3a12372) | AMD EPYC 7763 64-Core Processor | 0.32 s / 0.32 s | 0.84 s / 0.44 s | 1.19 s / 0.85 s | 18 s / 8.74 s | 27 s / 14 s |
| 2026-12-27 | [`1a5fd12`](https://github.com/kfly8/Test2-Mutation/commit/1a5fd12ce4480074cd80e07ca5aa04852e05e76c) | Intel(R) Xeon(R) Platinum 8370C CPU @ 2.80GHz | 0.26 s / 0.26 s | 0.73 s / 0.37 s | 1.00 s / 0.72 s | 16 s / 7.47 s | 26 s / 13 s |
| 2026-12-27 | [`0ba6ccb`](https://github.com/kfly8/Test2-Mutation/commit/0ba6ccb5ccd254c69c25bf922b852f70ba764899) | AMD EPYC 9V74 80-Core Processor | 0.30 s / 0.30 s | 0.67 s / 0.33 s | 0.96 s / 0.66 s | 15 s / 6.77 s | 23 s / 11 s |

## How it is measured

[measure.pl](https://github.com/kfly8/Test2-Mutation/blob/main/author/benchmark/measure.pl) runs each command in a new container without a network, and nothing else
at the same time. The times are of the whole command, from its start to its end, without the start of the container. They
are the median of 5 runs for the tests alone and the small libraries with Test2::Mutation and StrykerJS, and of 3 runs for
the distributions from CPAN with Test2::Mutation. The others run once, as they take long. To try it with Docker:

```
perl author/benchmark/measure.pl > results.jsonl
perl author/benchmark/page.pl results.jsonl
```

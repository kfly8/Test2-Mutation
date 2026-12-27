# How fast is Test2::Mutation?

GitHub Actions writes this page after each change of [Test2::Mutation](https://github.com/kfly8/Test2-Mutation). The newest results are of [`acea36f`](https://github.com/kfly8/Test2-Mutation/commit/acea36fd2b0f73b611bb90950bb84585dcf035d0)
on 2026-12-27, on a machine with this processor: Intel(R) Xeon(R) 6975P-C.

## The same small library in four languages

![The time for one mutant, by tool](speed.svg)

Eight functions, such as a binary search, and the same tests for them, with a tool for each language. Every tool has its
own ideas of what to change, so the last column is the one to compare: the time for one mutant, one after the other.

| Tool | Version | Language | Noticed | Tests alone | One at a time | 4 at a time | For each mutant |
| --- | --- | --- | ---: | ---: | ---: | ---: | ---: |
| Test2::Mutation | 0.0.1 | Perl | 82 of 96 | 0.04 s | 0.61 s | 0.62 s | 6 ms |
| StrykerJS | 10.2.0 | JavaScript | 156 of 174 | 0.26 s | 1.17 s | 1.35 s | 7 ms |
| Infection | 0.35.16 | PHP | 159 of 178 | 0.11 s | 65 s | 20 s | 366 ms |
| cosmic-ray | 8.9.0 | Python | 404 of 480 | 0.36 s | 176 s | - | 367 ms |
| mutmut | 3.10.0 | Python | 117 of 136 | 0.36 s | 51 s | 18 s | 374 ms |
| Devel::Mutator | 0.03 | Perl | 48 of 50 | 0.04 s | 64 s | - | 1279 ms |

"-" is for the tools that cannot do this on their own. The tests take almost no time here, so this is mostly about what a
tool needs in addition to them.

## Distributions from CPAN

With their own tests, by Test2::Mutation.

| Distribution | Noticed | Tests alone | `-j 1` | `-j 4` |
| --- | ---: | ---: | ---: | ---: |
| kura-v0.101.0 | 25 of 29 | 0.95 s | 1.29 s | 0.56 s |
| Sub-Meta-v0.151.0 | 406 of 468 | 3.25 s | 14 s | 5.52 s |
| Variable-Declaration-v0.61.0 | 42 of 42 | 4.16 s | 18 s | 8.33 s |

## Earlier results

Of Test2::Mutation, with `-j 1` / `-j 4`. The machines are not always the same, so small differences mean nothing.

| Date | Commit | Processor | The small library | kura-v0.101.0 | Sub-Meta-v0.151.0 | Variable-Declaration-v0.61.0 |
| --- | --- | --- | ---: | ---: | ---: | ---: |
| 2026-12-27 | [`acea36f`](https://github.com/kfly8/Test2-Mutation/commit/acea36fd2b0f73b611bb90950bb84585dcf035d0) | Intel(R) Xeon(R) 6975P-C | 0.61 s / 0.62 s | 1.29 s / 0.56 s | 14 s / 5.52 s | 18 s / 8.33 s |
| 2026-12-27 | [`1d6d33c`](https://github.com/kfly8/Test2-Mutation/commit/1d6d33ca052cf523cfa1fd887a1c9ffccd23b4f0) | Intel(R) Xeon(R) 6975P-C | 0.62 s / 0.62 s | 1.23 s / 0.53 s | 14 s / 5.58 s | 18 s / 8.78 s |
| 2026-12-27 | [`c59c105`](https://github.com/kfly8/Test2-Mutation/commit/c59c105d2cf58196ff0125fbb06538953f16a28f) | AMD EPYC 9V45 96-Core Processor | 0.66 s / 0.67 s | 1.14 s / 0.51 s | 12 s / 5.07 s | 14 s / 7.67 s |

## How it is measured

[measure.pl](https://github.com/kfly8/Test2-Mutation/blob/main/author/benchmark/measure.pl) runs each command in a new container without a network, and nothing else
at the same time. The times are of the whole command, from its start to its end, without the start of the container. They
are the median of 5 runs for the tests alone and the small library with Test2::Mutation and StrykerJS, and of 3 runs for
the distributions from CPAN. The others run once, as they take long. To try it with Docker:

```
perl author/benchmark/measure.pl > results.jsonl
perl author/benchmark/page.pl results.jsonl
```

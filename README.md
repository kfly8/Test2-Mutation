# How fast is Test2::Mutation?

GitHub Actions writes this page after each change of [Test2::Mutation](https://github.com/kfly8/Test2-Mutation). The newest results are of [`1a5fd12`](https://github.com/kfly8/Test2-Mutation/commit/1a5fd12ce4480074cd80e07ca5aa04852e05e76c)
on 2026-12-27, on a machine with this processor: Intel(R) Xeon(R) Platinum 8370C CPU @ 2.80GHz.

## Well-known distributions from CPAN

![The time for the tests alone, and with all mutants, by distribution](speed.svg)

With their own tests. "Tests alone" is one run of `prove -lr t`.

| Distribution | Noticed | Tests alone | `-j 1` | `-j 4` |
| --- | ---: | ---: | ---: | ---: |
| Try-Tiny-0.32 | 15 of 15 | 0.61 s | 0.73 s | 0.37 s |
| HTTP-Date-6.08 | 77 of 95 | 0.38 s | 1.00 s | 0.72 s |
| URI-5.40 | 792 of 920 | 2.95 s | 16 s | 7.47 s |
| Moo-2.005005 | 343 of 434 | 3.59 s | 26 s | 13 s |

## Tools of other languages

This is not about which tool is the best. It tells how much time a tool needs in addition to the tests, which take almost
none here: six functions without a loop, in 25 lines, and the same tests for them in each language. Every tool has its own
ideas of what to change, so the last column has the time for one mutant, one after the other.

| Tool | Version | Language | Noticed | Tests alone | One at a time | 4 at a time | For each mutant |
| --- | --- | --- | ---: | ---: | ---: | ---: | ---: |
| Test2::Mutation | 0.0.1 | Perl | 57 of 64 | 0.06 s | 0.26 s | 0.26 s | 4 ms |
| StrykerJS | 10.2.0 | JavaScript | 113 of 123 | 0.35 s | 1.58 s | 1.83 s | 13 ms |
| mutmut | 3.10.0 | Python | 83 of 92 | 0.45 s | 5.03 s | 2.94 s | 55 ms |
| Devel::Mutator | 0.03 | Perl | 33 of 34 | 0.06 s | 4.22 s | - | 124 ms |
| Infection | 0.35.16 | PHP | 110 of 118 | 0.15 s | 17 s | 7.59 s | 146 ms |
| cosmic-ray | 8.9.0 | Python | 261 of 308 | 0.45 s | 119 s | - | 385 ms |

"-" is for the tools that cannot do this on their own.

A mutant of a loop may never end. Test2::Mutation and StrykerJS count how often the code runs, and stop it soon. The others
wait for some seconds, which can be nearly all of their time, but depends on their settings. This is why there are no loops.

## Earlier results

Of Test2::Mutation, with `-j 1` / `-j 4`. The machines are not always the same, so small differences mean nothing.

| Date | Commit | Processor | The small library | Try-Tiny-0.32 | HTTP-Date-6.08 | URI-5.40 | Moo-2.005005 |
| --- | --- | --- | ---: | ---: | ---: | ---: | ---: |
| 2026-12-27 | [`1a5fd12`](https://github.com/kfly8/Test2-Mutation/commit/1a5fd12ce4480074cd80e07ca5aa04852e05e76c) | Intel(R) Xeon(R) Platinum 8370C CPU @ 2.80GHz | 0.26 s / 0.26 s | 0.73 s / 0.37 s | 1.00 s / 0.72 s | 16 s / 7.47 s | 26 s / 13 s |
| 2026-12-27 | [`0ba6ccb`](https://github.com/kfly8/Test2-Mutation/commit/0ba6ccb5ccd254c69c25bf922b852f70ba764899) | AMD EPYC 9V74 80-Core Processor | 0.30 s / 0.30 s | 0.67 s / 0.33 s | 0.96 s / 0.66 s | 15 s / 6.77 s | 23 s / 11 s |

## How it is measured

[measure.pl](https://github.com/kfly8/Test2-Mutation/blob/main/author/benchmark/measure.pl) runs each command in a new container without a network, and nothing else
at the same time. The times are of the whole command, from its start to its end, without the start of the container. They
are the median of 5 runs for the tests alone and the small library with Test2::Mutation and StrykerJS, and of 3 runs for
the distributions from CPAN. The others run once, as they take long. To try it with Docker:

```
perl author/benchmark/measure.pl > results.jsonl
perl author/benchmark/page.pl results.jsonl
```

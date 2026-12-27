# How fast is Test2::Mutation?

GitHub Actions writes this page after each change of [Test2::Mutation](https://github.com/kfly8/Test2-Mutation). The newest results are of [`1d293fd`](https://github.com/kfly8/Test2-Mutation/commit/1d293fd18e9a4b9a0ec5298c584bf066cdced7db)
on 2026-12-27, on a machine with this processor: Intel(R) Xeon(R) 6975P-C.

## Well-known distributions from CPAN

![The time for the tests alone, and with all mutants, by distribution](speed.svg)

With their own tests. "Tests alone" is one run of `prove -lr t`.

| Distribution | Noticed | Tests alone | `-j 1` | `-j 4` |
| --- | ---: | ---: | ---: | ---: |
| Try-Tiny-0.32 | 15 of 15 | 0.43 s | 0.52 s | 0.25 s |
| HTTP-Date-6.08 | 77 of 95 | 0.28 s | 0.75 s | 0.53 s |
| URI-5.40 | 792 of 920 | 2.08 s | 12 s | 4.73 s |
| Moo-2.005005 | 343 of 434 | 2.50 s | 18 s | 8.15 s |

## With Devel::Mutator

[Devel::Mutator](https://metacpan.org/pod/Devel::Mutator) writes each change to the file, and runs all tests again. So it takes about as long as the tests for each mutant.
Test2::Mutation starts the tests once, and forks where a change first makes a difference. Only the rest of the test runs again.

| Distribution | Tests alone | Test2::Mutation 0.0.1 | Mutants | Devel::Mutator 0.03 | Mutants | Waiting |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Try-Tiny-0.32 | 0.43 s | 0.52 s | 15 | 5.07 s | 11 | - |
| HTTP-Date-6.08 | 0.28 s | 0.75 s | 95 | 14 s | 50 | 10 s |

Both do one mutant after the other here. They do not change the same things: Devel::Mutator also changes the code outside of
subs, and has fewer changes for an operator. "Waiting" is for mutants that never end, 10 seconds for each. It is not a part of the
time of Devel::Mutator in this table.

## Tools of other languages

This is not about which tool is the best. It tells how much time a tool needs in addition to the tests, which take almost
none here: six functions without a loop, in 25 lines, and the same tests for them in each language. Every tool has its own
ideas of what to change, so the last column has the time for one mutant, one after the other.

| Tool | Version | Language | Noticed | Tests alone | One at a time | 4 at a time | For each mutant |
| --- | --- | --- | ---: | ---: | ---: | ---: | ---: |
| Test2::Mutation | 0.0.1 | Perl | 57 of 64 | 0.04 s | 0.22 s | 0.22 s | 3 ms |
| StrykerJS | 10.2.0 | JavaScript | 113 of 123 | 0.25 s | 1.14 s | 1.32 s | 9 ms |
| mutmut | 3.10.0 | Python | 83 of 92 | 0.35 s | 3.44 s | 1.95 s | 37 ms |
| Devel::Mutator | 0.03 | Perl | 33 of 34 | 0.04 s | 3.08 s | - | 90 ms |
| Infection | 0.35.16 | PHP | 110 of 118 | 0.11 s | 13 s | 5.12 s | 107 ms |
| cosmic-ray | 8.9.0 | Python | 261 of 308 | 0.35 s | 92 s | - | 299 ms |

"-" is for the tools that cannot do this on their own.

A mutant of a loop may never end. Test2::Mutation and StrykerJS count how often the code runs, and stop it soon. The others
wait for some seconds, which can be nearly all of their time, but depends on their settings. This is why there are no loops.

## Earlier results

Of Test2::Mutation, with `-j 1` / `-j 4`. The machines are not always the same, so small differences mean nothing.

| Date | Commit | Processor | The small library | Try-Tiny-0.32 | HTTP-Date-6.08 | URI-5.40 | Moo-2.005005 |
| --- | --- | --- | ---: | ---: | ---: | ---: | ---: |
| 2026-12-27 | [`1d293fd`](https://github.com/kfly8/Test2-Mutation/commit/1d293fd18e9a4b9a0ec5298c584bf066cdced7db) | Intel(R) Xeon(R) 6975P-C | 0.22 s / 0.22 s | 0.52 s / 0.25 s | 0.75 s / 0.53 s | 12 s / 4.73 s | 18 s / 8.15 s |
| 2026-12-27 | [`d05856a`](https://github.com/kfly8/Test2-Mutation/commit/d05856a684b78672a6631cdcf37ed95dd39d8388) | AMD EPYC 9V74 80-Core Processor | 0.27 s / 0.27 s | 0.67 s / 0.32 s | 0.94 s / 0.66 s | 16 s / 6.51 s | 22 s / 10 s |
| 2026-12-27 | [`87ca93b`](https://github.com/kfly8/Test2-Mutation/commit/87ca93b38fc0b5531efa7a7bf9f86dd4c83f8044) | INTEL(R) XEON(R) PLATINUM 8573C | 0.26 s / 0.26 s | 0.65 s / 0.32 s | 0.91 s / 0.64 s | 15 s / 6.56 s | 24 s / 11 s |
| 2026-12-27 | [`68e281e`](https://github.com/kfly8/Test2-Mutation/commit/68e281ecb83090f22c9429c627b87ed9b3a12372) | AMD EPYC 7763 64-Core Processor | 0.32 s / 0.32 s | 0.84 s / 0.44 s | 1.19 s / 0.85 s | 18 s / 8.74 s | 27 s / 14 s |
| 2026-12-27 | [`1a5fd12`](https://github.com/kfly8/Test2-Mutation/commit/1a5fd12ce4480074cd80e07ca5aa04852e05e76c) | Intel(R) Xeon(R) Platinum 8370C CPU @ 2.80GHz | 0.26 s / 0.26 s | 0.73 s / 0.37 s | 1.00 s / 0.72 s | 16 s / 7.47 s | 26 s / 13 s |
| 2026-12-27 | [`0ba6ccb`](https://github.com/kfly8/Test2-Mutation/commit/0ba6ccb5ccd254c69c25bf922b852f70ba764899) | AMD EPYC 9V74 80-Core Processor | 0.30 s / 0.30 s | 0.67 s / 0.33 s | 0.96 s / 0.66 s | 15 s / 6.77 s | 23 s / 11 s |

## How it is measured

[measure.pl](https://github.com/kfly8/Test2-Mutation/blob/main/author/benchmark/measure.pl) runs each command in a new container without a network, and nothing else
at the same time. The times are of the whole command, from its start to its end, without the start of the container. They
are the median of 5 runs for the tests alone and the small library with Test2::Mutation and StrykerJS, and of 3 runs for
the distributions from CPAN with Test2::Mutation. The others run once, as they take long. To try it with Docker:

```
perl author/benchmark/measure.pl > results.jsonl
perl author/benchmark/page.pl results.jsonl
```

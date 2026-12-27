# How fast is Test2::Mutation?

GitHub Actions writes this page after each change of [Test2::Mutation](https://github.com/kfly8/Test2-Mutation). The newest results are of [`c59c105`](https://github.com/kfly8/Test2-Mutation/commit/c59c105d2cf58196ff0125fbb06538953f16a28f)
on 2026-12-27, on a machine with this processor: AMD EPYC 9V45 96-Core Processor.

## The same small library in four languages

Eight functions, such as a binary search, and the same tests for them, with a tool for each language. Every tool has its
own ideas of what to change, so the last column is the one to compare: the time for one mutant, one after the other.

| Tool | Version | Language | Noticed | Tests alone | One at a time | 4 at a time | For each mutant |
| --- | --- | --- | ---: | ---: | ---: | ---: | ---: |
| StrykerJS | 10.2.0 | JavaScript | 156 of 174 | 0.24 s | 1.03 s | 1.18 s | 6 ms |
| Test2::Mutation | 0.0.1 | Perl | 82 of 96 | 0.04 s | 0.66 s | 0.67 s | 7 ms |
| cosmic-ray | 8.9.0 | Python | 404 of 480 | 0.29 s | 149 s | - | 311 ms |
| Infection | 0.35.16 | PHP | 159 of 178 | 0.11 s | 64 s | 20 s | 362 ms |
| mutmut | 3.10.0 | Python | 117 of 136 | 0.29 s | 50 s | 17 s | 370 ms |
| Devel::Mutator | 0.03 | Perl | 48 of 50 | 0.04 s | 64 s | - | 1271 ms |

"-" is for the tools that cannot do this on their own. The tests take almost no time here, so this is mostly about what a
tool needs in addition to them.

## Distributions from CPAN

With their own tests, by Test2::Mutation.

| Distribution | Noticed | Tests alone | `-j 1` | `-j 4` |
| --- | ---: | ---: | ---: | ---: |
| kura-v0.101.0 | 25 of 29 | 0.83 s | 1.14 s | 0.51 s |
| Sub-Meta-v0.151.0 | 406 of 468 | 2.80 s | 12 s | 5.07 s |
| Variable-Declaration-v0.61.0 | 42 of 42 | 3.48 s | 14 s | 7.67 s |

## Earlier results

Of Test2::Mutation, with `-j 1` / `-j 4`. The machines are not always the same, so small differences mean nothing.

| Date | Commit | Processor | The small library | kura-v0.101.0 | Sub-Meta-v0.151.0 | Variable-Declaration-v0.61.0 |
| --- | --- | --- | ---: | ---: | ---: | ---: |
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

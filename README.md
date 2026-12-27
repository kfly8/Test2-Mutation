[![Actions Status](https://github.com/kfly8/Test2-Mutation/actions/workflows/test.yml/badge.svg?branch=main)](https://github.com/kfly8/Test2-Mutation/actions?workflow=test) [![MetaCPAN Release](https://badge.fury.io/pl/Test2-Mutation.svg)](https://metacpan.org/release/Test2-Mutation)
# NAME

Test2::Mutation - Find what the tests do not notice

# SYNOPSIS

With this `lib/Price.pm`:

```perl
sub discounted ($price, $member, $coupon) {
    # Members, and big orders with a coupon
    if ($member || $coupon && $price >= 5000) { return $price * 0.9 }
    return $price;
}
```

and this `t/price.t`, which runs all the lines:

```
is Price::discounted(1000, 1, 0), 900,  'a member';
is Price::discounted(9000, 0, 1), 8100, 'a big order with a coupon';
is Price::discounted(1000, 0, 0), 1000, 'anybody else';
```

the command `test2-mutation` prints:

```
lib/Price.pm:6:27: && -> ||  survived
        if ($member || $coupon && $price >= 5000) { return $price * 0.9 }
                               ^^

lib/Price.pm:6:37: >= -> >  survived
        if ($member || $coupon && $price >= 5000) { return $price * 0.9 }
                                         ^^

6 mutants: 4 killed, 2 survived. The tests notice 67%.
```

Nobody would know if a coupon alone gave the discount, as no test has a small order with one. And no
test has an order of exactly 5000.

# USAGE

In the directory of a distribution, this changes the modules in `lib` one operator at a time, and runs the tests in `t`:

```
test2-mutation
```

More often it is only about a part of them:

```
test2-mutation lib/Price.pm                  # this module, with all tests
test2-mutation -t t/price.t lib/Price.pm     # this module, with one of the tests
```

For a branch or a pull request, only the lines of a diff:

```
git diff --merge-base main | test2-mutation --in-diff -
```

These go with any of them:

```
test2-mutation -j 4     # up to four processes at the same time
test2-mutation -b       # the modules in blib, for XS, after ./Build or make
test2-mutation -v       # also shows what the tests have noticed
```

It prints each change that no test has noticed. There are three things to do about one: write a test that fails with it,
remove code that does not matter, or leave it when both versions do the same.

The exit status is 0 when the tests notice everything, 1 when they do not or no test loads one of the modules, and 2 when a
test could not be used, so it also works in CI. [test2-mutation](https://metacpan.org/pod/test2-mutation) has all the options.

# DESCRIPTION

Coverage tells which code the tests run, not whether they check what it does. Mutation testing changes
the code a little, and runs the tests again. When none fails, either a test is missing, or the code
does not matter.

This is known to be slow, as each change needs another run of the tests. Here it takes seconds, since
nothing is compiled twice and only the end of a test runs again: see ["HOW IT WORKS"](#how-it-works) and ["HOW LONG IT TAKES"](#how-long-it-takes).

The files are never written to. The places come from [B::SourceMap](https://metacpan.org/pod/B%3A%3ASourceMap).

**This is an experiment.** What it prints and its interface will change.

# STATUSES

- killed

    A test has failed, which is good.

- timeout

    The mutant does not end, which a test would not miss either.

- survived

    The changed code has run, and no test has failed.

- not tried

    This code only runs in a process that the test has started, or while there is one. A failure would not be
    seen in the first case, and the mutant could not wait for that process in the second.

- not reached

    No test runs this code itself. A program that a test starts, such as another `perl`, is not looked at.

# WHAT IS CHANGED

```
==  !=  eq  ne                 the opposite
<   <=  >   >=                 with or without the equality, and the other direction
lt  le  gt  ge                 the same
+   -   *   /   %   **         another one, also in += and the like
&&  ||  and  or  &&=  ||=      the other one
//  //=                        ||  ||=
if  unless  elsif  ? :         the opposite condition
while  until  for (;;)         never run
```

An operator keeps its operands. In `$x && $y && $z`, the first `&&` becomes `($x || $y) && $z`. To
try it by hand, write the parentheses.

# HOW IT WORKS

- 1. Each test file runs once without a change. Perl compiles the code as usual, and [B::SourceMap](https://metacpan.org/pod/B%3A%3ASourceMap) tells
where each operator of the source is among the ops. This run records which operators the test reaches, how often,
in which subtests, and whether a change would make a difference there.
- 2. When there is something to try, a quick test goes on again from the first of these operators, and a slow one
starts again after all the others. This is the process that the mutants come from.
- 3. When the test reaches an operator for which a change would make a difference, the process
forks. As long as `>` and `>=` give the same, there is nothing to try.
- 4. The child goes on with the other operator, from there to its first failure, or to the end of the
last subtest that reaches it. The parent waits, and goes on without the change.

`docs/design.md` tells more.

# HOW LONG IT TAKES

It depends on the tests. These are some well-known distributions with their own tests:

<div>
    <p><a href="https://github.com/kfly8/Test2-Mutation/tree/benchmark"><img src="https://raw.githubusercontent.com/kfly8/Test2-Mutation/benchmark/speed.svg" alt="The time for the tests alone, and with all mutants, by distribution" width="760"></a></p>
</div>

GitHub Actions measures this after each change. The numbers, and how they are measured, are on
[https://github.com/kfly8/Test2-Mutation/tree/benchmark](https://github.com/kfly8/Test2-Mutation/tree/benchmark).

A mutant does not take long because the tests do not start again for it. [Devel::Mutator](https://metacpan.org/pod/Devel%3A%3AMutator) shows the difference. It writes each change
to the file, and runs all tests again, so that each mutant takes as long as the tests, or longer. Here a mutant only
runs what is left of a test:

```
                   Tests alone   Test2::Mutation v0.0.1   Devel::Mutator 0.03
Try::Tiny 0.32     0.7 s         0.9 s, 15 mutants        8.5 s, 11 mutants
HTTP::Date 6.08    0.5 s         1.3 s, 95 mutants        23 s, 50 mutants
```

Both do one mutant after the other here, on a machine of GitHub Actions in December 2026. They do not change the same things:
Devel::Mutator also changes the code outside of subs. One of its mutants of HTTP::Date never ends, and the 10 seconds that it waits
for this one are not in the table.

A module with thousands of lines can take minutes. For a pull request, `--in-diff` only changes the lines of a diff:

```
git diff --merge-base main | test2-mutation --in-diff -
```

# LIMITATIONS

- A mutant starts in the middle of a test. What it does to files, databases or servers is seen by the
rest of the test. When this makes the test itself fail, the test is reported and not used. What it reads from a pipe or a socket is gone, and the test may wait for it forever.
- With `-j` several tests run at the same time, also with their mutants, and a slow one even several times. When
they use the same file or port, a mutant may look like one that a test has noticed.
- The tests have to use [Test2::V0](https://metacpan.org/pod/Test2%3A%3AV0), [Test::More](https://metacpan.org/pod/Test%3A%3AMore) or anything else made with [Test2::API](https://metacpan.org/pod/Test2%3A%3AAPI).
- What a subtest leaves behind, such as a changed global variable, may make a later subtest fail that
does not run the changed code itself. This is only noticed with `exact`, which lets each mutant run to the end of the
test file. An operator that is also reached outside of the subtests always runs to the end.
- Only the code inside of subs is changed, and not `BEGIN` blocks.
- What [B::SourceMap](https://metacpan.org/pod/B%3A%3ASourceMap) does not find is not changed, such as `!`, `++` and the code in a string `eval`.
- Some mutants do the same as the original, for all that can be given to them. No test can kill
these.
- It needs `fork`, and does not work on Windows. Tests that start threads have not been tried.

# INTERFACE

The command [test2-mutation](https://metacpan.org/pod/test2-mutation) is the one to use. It is made with:

```perl
my $result = Test2::Mutation->new(
    files   => ['lib/Price.pm'],    # all of lib by default
    tests   => ['t/price.t'],       # all of t by default
    include => ['lib'],
    timeout => 5,
    exact   => 0,
    jobs    => 1,
    in_diff => $diff,               # the content of a unified diff, to change only its lines
)->run;

$result->{mutants};    # [{ path, line, column, text, replacement, status, test }, ...]
$result->{broken};     # [{ test, reason, output }, ...], the tests that cannot be used
$result->{unused};     # ['lib/Other.pm', ...], the files that no test loads
```

# SEE ALSO

[Test2::Tools::FastCheck](https://metacpan.org/pod/Test2%3A%3ATools%3A%3AFastCheck) finds inputs that break the code. This finds code that no input of the tests
would break.

[Devel::Mutator](https://metacpan.org/pod/Devel%3A%3AMutator) and [App::Test::Generator](https://metacpan.org/pod/App%3A%3ATest%3A%3AGenerator) also change Perl code. Both write the changes to the files.

# LICENSE

Copyright (C) kobaken.

This library is free software; you can redistribute it and/or modify
it under the same terms as Perl itself.

# AUTHOR

kobaken <kentafly88@gmail.com>

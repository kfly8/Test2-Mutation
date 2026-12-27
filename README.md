[![Actions Status](https://github.com/kfly8/Test2-Mutation/actions/workflows/test.yml/badge.svg?branch=main)](https://github.com/kfly8/Test2-Mutation/actions?workflow=test) [![MetaCPAN Release](https://badge.fury.io/pl/Test2-Mutation.svg)](https://metacpan.org/release/Test2-Mutation)
# NAME

Test2::Mutation - Find what the tests do not notice

# SYNOPSIS

In the directory of a distribution:

```
# Change the modules in lib, one operator at a time, and run the tests in t
test2-mutation

# Only this module, with all tests or with one of them
test2-mutation lib/Price.pm
test2-mutation -t t/price.t lib/Price.pm

# Only the lines that a branch has changed
git diff --merge-base main | test2-mutation --in-diff -

# Up to four processes at the same time
test2-mutation -j 4

# The modules in blib, for XS, after ./Build or make
test2-mutation -b

# Also show what the tests have noticed
test2-mutation -v
```

[test2-mutation](https://metacpan.org/pod/test2-mutation) has all the options.

# DESCRIPTION

Coverage tells which code the tests run, not whether they check what it does. Mutation testing changes
the code a little, and runs the tests again. When none fails, either a test is missing, or the code
does not matter. The tests can use [Test::More](https://metacpan.org/pod/Test%3A%3AMore) or [Test2::V0](https://metacpan.org/pod/Test2%3A%3AV0).

This is known to be slow, as each change needs another run of the tests. Here it takes seconds, since
nothing is compiled twice and only the end of a test runs again: see ["HOW IT WORKS"](#how-it-works) and ["HOW LONG IT TAKES"](#how-long-it-takes).

It prints each change that no test has noticed:

```
lib/Price.pm:6:27: && -> ||  survived
        if ($member || $coupon && $price >= 5000) { return $price * 0.9 }
                               ^^

lib/Price.pm:6:37: >= -> >  survived
        if ($member || $coupon && $price >= 5000) { return $price * 0.9 }
                                         ^^

6 mutants: 4 killed, 2 survived. The tests notice 67%.
```

Here no test has a small order with a coupon, or an order of exactly 5000. There are three things to do about such a change:
write a test that fails with it, remove code that does not matter, or leave it when both versions do the same.

The exit status is 0 when the tests notice everything, 1 when they do not or no test loads one of the modules, and 2 when a
test could not be used, so it also works in CI.

The files are never written to. The places come from [B::SourceMap](https://metacpan.org/pod/B%3A%3ASourceMap).

**Mutants really run.** With another condition around it, code that removes files or calls a server does so where the tests
never let it. When a module does such things, run this where it does no harm, such as in a container. A mutant can also
use a lot of memory before it is stopped.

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

A mutant does not take long because the tests do not start again for it. [StrykerJS](https://stryker-mutator.io/), a widely
used tool for JavaScript, also keeps the tests loaded, and runs only the ones that reach a mutant. [Devel::Mutator](https://metacpan.org/pod/Devel%3A%3AMutator) and
[App::Test::Generator](https://metacpan.org/pod/App%3A%3ATest%3A%3AGenerator) write each change to the file, and start all tests again. This is the same small library for dates in
Perl and in JavaScript, with the same tests:

```
                             Tests alone   Mutants   Noticed   Time
Test2::Mutation v0.0.1       0.08 s        157       96%       1.0 s
StrykerJS 10.2.0             0.32 s        143       96%       1.7 s
Devel::Mutator 0.03          0.08 s        104       97%       16 s
App::Test::Generator 0.57    0.08 s        90        96%       20 s
```

All do one mutant after the other here, on a machine of GitHub Actions in December 2026. The first two have the same
143 mutants, and Test2::Mutation has 14 more, for conditions. StrykerJS has more kinds of changes, which are
turned off for this. Some mutants never end: 5 of Devel::Mutator, and 11 of App::Test::Generator. Both wait for 10 seconds
then, as set here, and this time is not in the table.

A module with thousands of lines can take minutes. For a pull request, `--in-diff` only changes the lines of a diff.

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

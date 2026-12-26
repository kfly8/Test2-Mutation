# Design

## The question

Mutation testing is known to be slow: with 100 mutants, the tests run 100 times. Most of this time is
spent on the same things again and again: starting perl, compiling the modules, and running the part of the
test before the change matters.

So a mutant here is not a file. It is a process, forked from the test at the last moment.

## A run

`Test2::Mutation` runs each test file with `-MTest2::Mutation::Worker`, without any change first. A test that
fails is left out. This run records for each operator:

- whether a change would make a difference. When there is nothing left to try, the test does not run again.
- how often it is reached. A mutant that gets there 100 times as often, and 100000 times more, is taken for a loop
  that never ends. StrykerJS counts, too.
- the last subtest that reaches it, among the ones of the test file itself. A mutant that gets from there to the next
  test has survived: the rest would do the same as without the change. This is what other tools do, too, when they only
  run the test cases that cover a line. It is wrong when a subtest leaves something behind that another one looks at,
  so there is `--exact`.

The time it takes tells how long a mutant may compute. The quickest tests go first, as a mutant that one of them
notices is not tried again.

Then the tests run again, with mutants:

1. The `require__before` hook of Perl 5.38 notices when the test loads one of the files. Meanwhile
   `B::SourceMap` records the operators, and `PL_peepp` shows each sub that is compiled.
2. Each op that can be changed becomes a point: its `op_ppaddr` is `pp_point`, which does what the op
   does. Once the file is loaded, the points and the operators are put together by the address of the op, and
   `Test2::Mutation::Mutators` tells what to try.
3. When `pp_point` runs, it looks whether a change makes a difference with these operands. If so it
   forks. The child changes `op_type` and `op_ppaddr`, and goes on. The parent waits, and writes the
   result to a file.
4. When there is nothing left to try, `op_ppaddr` is the one of the op again. The rest of the test runs at
   full speed.

## In a mutant

- The first failure ends it, through a listener on the hubs of Test2.
- Test2 compares `$$` with the process in which a subtest or the test itself has started, and gives up when it is
  another one. So the code of Test2 sees the number of the parent there, and does all that it does at the end. Any
  other code sees the real one: it may send a signal to it, or remove a temporary file only in the process that has
  made it.
- With `Test2::IPC`, the events go through a directory. The mutant gets a copy, or it would remove the files that
  the parent is waiting for.
- When the test ends, the plan has to be complete. An `exit 0` in the middle is a failure.
- It tells its parent through a pipe that the test has passed. An exit status is not enough: after an `exec` it
  is the one of another program.
- `_exit` ends it, without the destructors: the parent still uses what they would remove.

## Traps

- In `$x && $y || $z` the optimizer lets a false `$x` jump over the `||`. This is only right as long as
  nobody changes the `||`. The points get their `op_next` back after the optimizer.
- The child shares the position of the open files, and may read them. The parent puts it back.
- Everything has to be flushed before a fork, or the child writes it again.
- `$SIG{CHLD}` of the test would see the end of the children. It is the default one meanwhile.
- A mutant is not the parent of the processes that the test has started before, so its `waitpid` would fail. As
  long as there are any, nothing is tried.
- A mutant may leave processes behind. It has a process group of its own, which is killed at the end.
- A comparison that is done twice gives its warnings twice, and calls the overloaded operators twice. So only
  defined numbers and strings are compared to know whether a change matters. For the others it forks at once.
- Perl reuses the addresses of the ops that it frees. The last op at an address is the one that counts.
- A loop that never ends may not get to the changed operator again. It uses the CPU, so `ITIMER_VIRTUAL` stops it:
  the clock of `alarm` belongs to the test. For one that waits, the parent has a clock too.

## How it is checked

- `t/02_like_the_source.t` writes each mutant of a module to a file, runs the test with it, and expects the
  same status.
- `t/03_random.t` makes expressions at random, and computes for each mutant whether the test can notice.
- `t/04_situations.t` has what may go wrong with processes, files, signals and modules loaded late.
- `t/06_less_work.t` has what is left out to be quick, and what `--exact` finds then.
- `author/compare.pl` does the same as the first one for any distribution.

## Not done yet

- Several test files at the same time.
- A comment to leave out a mutant that does the same as the original.
- Reports for other tools, such as the format of
  [mutation-testing-elements](https://github.com/stryker-mutator/mutation-testing-elements).
- More changes: `!`, `++`, constants, calls of functions. `B::SourceMap` has to find them first.

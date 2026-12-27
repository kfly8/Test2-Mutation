package Test2::Mutation;
use v5.38;

use File::Find ();
use File::Spec ();
use File::Temp ();
use List::Util qw(min);
use Test2::Mutation::Diff qw(read_diff);
use Test2::Mutation::Marks;
use Test2::Mutation::Pool;
use Test2::Mutation::Report qw(STATUSES rank_of read_report);

our $VERSION = "v0.0.1";

# How long a mutant takes at most, in seconds of the CPU, to be tried before the other tests are known
use constant QUICK => 0.1;

# With several jobs, how long all of them take at most, when each needs the rest of the test. More are better shared.
use constant MOST => 3;

# Another process is worth it when its mutants need this many times as long as the whole test, which it runs as well
use constant ENOUGH => 8;

sub new ($class, %options) {
    my $self = bless {
        include => $options{include} // ['lib'],
        files   => [map { File::Spec->abs2rel($_) } ($options{files} // [_find('lib', qr/\.pm\z/)])->@*],
        tests   => $options{tests}   // [_find('t', qr/\.t\z/)],
        timeout => $options{timeout} // 5,
        exact   => $options{exact},
        jobs    => $options{jobs}    // 1,
        # For the tests of this module: the seconds after which a test may be stuck
        patience => $options{patience} // 30,
    }, $class;
    die "No module to change\n" if !$self->{files}->@*;
    die "No test to run\n"      if !$self->{tests}->@*;
    die "$self->{jobs}: not a number of jobs\n" if $self->{jobs} !~ /\A[1-9][0-9]*\z/;
    $self->_check_paths;
    $self->_look_only_at(read_diff($options{in_diff})) if defined $options{in_diff};
    return $self;
}

sub _check_paths ($self) {
    for my $path ($self->{files}->@*, $self->{tests}->@*) { die "$path: no such file\n" if !-f $path }
    # They would end a value for the processes that run the tests
    for my $path ($self->{files}->@*) { die "$path: a name with a tab or a line end cannot be used\n" if $path =~ /[\t\n]/ }
}

# The files may be left without any
sub _look_only_at ($self, $changed) {
    my %is_file = map { $_ => 1 } $self->{files}->@*;
    my %lines;
    for my $change (@$changed) {
        my ($path) = grep { $is_file{$_} } map { File::Spec->abs2rel($_) } $change->{paths}->@* or next;
        my @source = map { s/\r?\n\z//r } split /(?<=\n)/, _read_file($path);
        for my $number (sort { $a <=> $b } keys $change->{lines}->%*) {
            my $line = $source[ $number - 1 ];
            die "$path:$number: the diff has another line here, so it is not about this version\n"
                if !defined $line || $line ne $change->{lines}{$number} =~ s/\r\z//r;
            $lines{$path}{$number} = 1;
        }
    }
    $self->{lines} = { map { $_ => [sort { $a <=> $b } keys $lines{$_}->%*] } keys %lines };
    $self->{files} = [grep { $lines{$_} } $self->{files}->@*];
    return;
}

sub _find ($directory, $pattern) {
    my @found;
    File::Find::find({ no_chdir => 1, wanted => sub { push @found, $_ if /$pattern/ && -f } }, $directory) if -d $directory;
    return sort @found;
}

# What "require" is given for a file: Price.pm for lib/Price.pm
sub _name_of ($self, $path) {
    for my $directory (sort { length $b <=> length $a } $self->{include}->@*, 'lib') {
        my $prefix = File::Spec->abs2rel($directory) . '/';
        $prefix = '' if $prefix eq './';
        return substr $path, length $prefix if index($path, $prefix) == 0;
    }
    die "$path: not in " . join(', ', $self->{include}->@*) . "\n";
}

# Returns { mutants => [{ path, line, column, text, replacement, status, test }], broken => [{ test, reason, output }], unused => [path] }
sub run ($self) {
    return { mutants => [], broken => [], unused => [] } if !$self->{files}->@*;
    local ($,, $\, $/) = (undef, undef, "\n");    # for all the files in between, also with perl -l
    my $directory = File::Temp->newdir;
    my %name_of   = map { $_ => $self->_name_of($_) } $self->{files}->@*;
    my @files     = map { ['file', $name_of{$_}, $_] } sort keys %name_of;
    push @files, map { ['lines', $_, $self->{lines}{$_}->@*] } sort keys $self->{lines}->%* if $self->{lines};
    my @limits    = (['timeout', $self->{timeout}], ['patience', $self->{patience}]);
    my $pool      = Test2::Mutation::Pool->new($self->%{qw(jobs include patience)}, directory => $directory);
    my (%mutants, @results, @broken, %is_loaded);

    # With the lines of the configuration, and what to do with the result
    my $watched = sub ($test, $configuration, $done) {
        return {
            test          => $test,
            configuration => sub ($report) { (['report', $report], @files, @$configuration) },
            done          => sub ($run) {
                my $result = read_report($run->{report});
                $is_loaded{$_} = 1 for $result->{loaded}->@*;
                # Only when the process that waits for it was killed. To send it to -1 would mean all processes.
                kill KILL => -$result->{recorder} if ($result->{recorder} // 0) > 1 && !$result->{outcome};
                $done->($result, $run);
            },
        };
    };
    my $known = sub { grep { $mutants{$_}{status} =~ /\A(?:killed|timeout)\z/ } sort keys %mutants };
    my $add   = sub ($test, $result) {
        push @results, [$test, $result];
        for my $id (keys $result->{mutants}->%*) {
            my $mutant = $mutants{$id} //= { $result->{mutants}{$id}->%* };
            my $status = $result->{status}{$id} // next;    # another process has it
            $mutant->@{qw(status test)} = ($status, $test) if rank_of($status) > rank_of($mutant->{status});
        }
    };
    # Nothing of it counts any more
    my $drop = sub ($test) {
        my @left = grep { $_->[0] ne $test } splice @results;
        %mutants = ();
        $add->(@$_) for @left;
    };
    my $give_up = sub ($test, $reason, $output) {
        push @broken, my $broken = { test => $test, reason => $reason, output => $output };
        return $broken;
    };
    # Often as a mutant has changed what the test needs, such as a file
    my $is_failing = 'it fails when Test2::Mutation watches it';

    # A quick test gets its mutants at once. A slow one is only recorded: this tells which mutations make a
    # difference there, and how long is too long.
    my (%recorded, %times);
    my $look_at = sub ($test, $outcome, $result, $run) {
        if ($run->{status}) {
            my $broken = $give_up->($test, $is_failing, _read_file($run->{output}));
            $pool->add_next(sub { return { test => $test, done => sub ($run) {
                $broken->@{qw(reason output)} = ('it fails without any mutation', _read_file($run->{output})) if $run->{status};
            } } });
        }
        elsif ($result->{error})    { $give_up->($test, $result->{error}, _read_file($run->{output})) }
        elsif ($outcome eq 'tried') { $add->($test, $result) }
        else                        { ($recorded{$test}, $times{$test}) = ($result, [$run->@{qw(cpu elapsed)}]) }
    };
    for my $test ($self->{tests}->@*) {
        $pool->add(sub {
            my @configuration = (@limits, $self->{exact} ? ['record'] : ['split', QUICK, $self->{jobs} > 1 ? MOST : ()], map { ['known', $_] } $known->());
            return $watched->($test, \@configuration, sub ($result, $run) {
                # Without a recorder there was no mutant to start
                my $outcome = $result->{outcome} // ($result->{recorder} ? 'failed' : $self->{exact} ? 'recorded' : 'tried');
                $outcome = 'failed' if $result->{recorder} && $outcome eq 'tried' && ($run->{status} || $result->{error});
                $run->{status} = 0 if $outcome eq 'later';    # it was left in the middle
                return $look_at->($test, $outcome, $result, $run) if $outcome ne 'failed';
                # The test may not like to go on in another process
                $pool->add_next(sub { return $watched->($test, [['record']], sub (@values) { $look_at->($test, 'recorded', @values) }) });
            });
        });
    }
    $pool->run;

    # The slow ones start again. The quickest go first, as a mutant that one of them notices is not tried again. When
    # there is enough to do, several processes run the same test, and each mutant is for the first one that gets to it.
    my @ids   = sort keys %{ { map { $_->{mutants}->%* } values %recorded } };
    my $marks = @ids && Test2::Mutation::Marks->new("$directory/marks", [sort keys %recorded], \@ids);
    my (%tried, %has_run, %is_alone);
    my %left = map { $_ => {} } keys %recorded;    # to another process, or as it was known before
    my $forgotten = 0;
    my $plan;
    $plan = sub ($test) {
        my $recorded = $recorded{$test};
        my %is_done  = map { $_ => 1 } $known->(), keys $tried{$test}->%*;
        my @to_try   = grep { !$is_done{$_} } keys %{ $has_run{$test} ? $left{$test} : $recorded->{differs} };
        if (!@to_try) { $add->($test, $recorded) if !$has_run{$test}; return }

        my ($seconds)     = $times{$test}->@*;
        my $rest          = $recorded->{rest} // $seconds;
        my $shares        = $is_alone{$test} || !$seconds ? 1 : min($self->{jobs}, 1 + int(@to_try * $rest / $seconds / ENOUGH));
        my $running       = $shares;
        my $seen          = $self->{exact} ? {} : $recorded->{seen};
        my @configuration = (
            @limits,
            ['times', $times{$test}->@*],
            (map { ['seen', $_, $seen->{$_}->@*] } sort keys %$seen),
            $marks->configuration($test),
        );
        my (@results, @failure);
        my $use_results = sub {
            $drop->($test) if !$has_run{$test}++;    # it may have counted without a run, when all was known
            for my $result (@results) {
                $add->($test, $result);
                $tried{$test}{$_} = 1 for keys $result->{tried}->%*;
                $left{$test}{$_}  = 1 for keys $result->{left}->%*;
            }
        };
        my $done = sub ($result, $run) {
            push @results, $result;
            @failure = ($run->{status} ? $is_failing : $result->{error}, _read_file($run->{output})) if $run->{status} || $result->{error};
            return if --$running;
            return $use_results->() if !@failure;
            $marks->forget($test);
            $forgotten++;
            # It may not like to run several times at once
            if ($shares > 1) { $is_alone{$test} = 1; $pool->add_next(sub { $plan->($test) }) }
            else             { $drop->($test); $give_up->($test, @failure); delete $recorded{$test} }
        };
        $marks->free($test, keys $tried{$test}->%*);
        my $start = sub {
            my @known = $known->();
            $left{$test}{$_} = 1 for grep { $recorded->{differs}{$_} } @known;
            return $watched->($test, [@configuration, map { ['known', $_] } @known], $done);
        };
        $pool->add_next($start) for 1 .. $shares;
        return;
    };
    # Once more when a run was of no use, as the other tests may have left a mutant to it
    for (my $count = -1; $count < $forgotten;) {
        $count = $forgotten;
        for my $test (sort { $times{$a}[0] <=> $times{$b}[0] || $a cmp $b } keys %recorded) { $pool->add(sub { $plan->($test) }) }
        $pool->run;
    }
    undef $plan;    # it refers to itself

    my @sorted = sort { $a->{path} cmp $b->{path} || $a->{line} <=> $b->{line} || $a->{column} <=> $b->{column} || $a->{order} <=> $b->{order} } values %mutants;
    @broken = sort { $a->{test} cmp $b->{test} } @broken;
    return { mutants => \@sorted, broken => \@broken, unused => [grep { !$is_loaded{$_} } $self->{files}->@*] };
}

sub _read_file ($path) {
    open my $in, '<', $path or return '';
    local $/;
    return <$in> // '';
}

sub format_mutant ($class, $mutant, $source_line) {
    my $before = substr $source_line, 0, $mutant->{column};
    my $marker = ($before =~ s/[^\t]/ /gr) . '^' x length $mutant->{text};
    chomp $source_line;
    return sprintf "%s:%d:%d: %s -> %s  %s\n    %s\n    %s\n",
        $mutant->@{qw(path line column text replacement status)}, $source_line, $marker;
}

sub format_summary ($class, $mutants) {
    my %count;
    $count{ $_->{status} }++ for @$mutants;
    my $noticed = ($count{killed} // 0) + ($count{timeout} // 0);
    return sprintf "%d mutants: %s. The tests notice %s.\n", scalar @$mutants,
        join(', ', map { "$count{$_} $_" } grep { $count{$_} } STATUSES) || 'none',
        @$mutants ? sprintf('%.0f%%', 100 * $noticed / @$mutants) : 'nothing';
}

1;
__END__

=encoding utf-8

=head1 NAME

Test2::Mutation - Find what the tests do not notice

=head1 SYNOPSIS

In the directory of a distribution:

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

L<test2-mutation> has all the options.

=head1 DESCRIPTION

Coverage tells which code the tests run, not whether they check what it does. Mutation testing changes
the code a little, and runs the tests again. When none fails, either a test is missing, or the code
does not matter. The tests can use L<Test::More> or L<Test2::V0>.

This is known to be slow, as each change needs another run of the tests. Here it takes seconds, since
nothing is compiled twice and only the end of a test runs again: see L</HOW IT WORKS> and L</HOW LONG IT TAKES>.

It prints each change that no test has noticed:

    lib/Price.pm:6:27: && -> ||  survived
            if ($member || $coupon && $price >= 5000) { return $price * 0.9 }
                                   ^^

    lib/Price.pm:6:37: >= -> >  survived
            if ($member || $coupon && $price >= 5000) { return $price * 0.9 }
                                             ^^

    6 mutants: 4 killed, 2 survived. The tests notice 67%.

Here no test has a small order with a coupon, or an order of exactly 5000. There are three things to do about such a change:
write a test that fails with it, remove code that does not matter, or leave it when both versions do the same.

The exit status is 0 when the tests notice everything, 1 when they do not or no test loads one of the modules, and 2 when a
test could not be used, so it also works in CI.

The files are never written to. The places come from L<B::SourceMap>.

B<Mutants really run.> With another condition around it, code that removes files or calls a server does so where the tests
never let it. When a module does such things, run this where it does no harm, such as in a container. A mutant can also
use a lot of memory before it is stopped.

B<This is an experiment.> What it prints and its interface will change.

=head1 STATUSES

=over 4

=item killed

A test has failed, which is good.

=item timeout

The mutant does not end, which a test would not miss either.

=item survived

The changed code has run, and no test has failed.

=item not tried

This code only runs in a process that the test has started, or while there is one. A failure would not be
seen in the first case, and the mutant could not wait for that process in the second.

=item not reached

No test runs this code itself. A program that a test starts, such as another C<perl>, is not looked at.

=back

=head1 WHAT IS CHANGED

    ==  !=  eq  ne                 the opposite
    <   <=  >   >=                 with or without the equality, and the other direction
    lt  le  gt  ge                 the same
    +   -   *   /   %   **         another one, also in += and the like
    &&  ||  and  or  &&=  ||=      the other one
    //  //=                        ||  ||=
    if  unless  elsif  ? :         the opposite condition
    while  until  for (;;)         never run

An operator keeps its operands. In C<$x && $y && $z>, the first C<&&> becomes C<($x || $y) && $z>. To
try it by hand, write the parentheses.

=head1 HOW IT WORKS

=over 4

=item 1. Each test file runs once without a change. Perl compiles the code as usual, and L<B::SourceMap> tells
where each operator of the source is among the ops. This run records which operators the test reaches, how often,
in which subtests, and whether a change would make a difference there.

=item 2. When there is something to try, a quick test goes on again from the first of these operators, and a slow one
starts again after all the others. This is the process that the mutants come from.

=item 3. When the test reaches an operator for which a change would make a difference, the process
forks. As long as C<< > >> and C<< >= >> give the same, there is nothing to try.

=item 4. The child goes on with the other operator, from there to its first failure, or to the end of the
last subtest that reaches it. The parent waits, and goes on without the change.

=back

F<docs/design.md> tells more.

=head1 HOW LONG IT TAKES

It depends on the tests. These are some well-known distributions with their own tests:

=for html <p><a href="https://github.com/kfly8/Test2-Mutation/tree/benchmark"><img src="https://raw.githubusercontent.com/kfly8/Test2-Mutation/benchmark/speed.svg" alt="The time for the tests alone, and with all mutants, by distribution" width="760"></a></p>

GitHub Actions measures this after each change. The numbers, and how they are measured, are on
L<https://github.com/kfly8/Test2-Mutation/tree/benchmark>.

A mutant does not take long because the tests do not start again for it. L<StrykerJS|https://stryker-mutator.io/>, a widely
used tool for JavaScript, also keeps the tests loaded, and runs only the ones that reach a mutant. L<Devel::Mutator> and
L<App::Test::Generator> write each change to the file, and start all tests again. This is the same small library for dates in
Perl and in JavaScript, with the same tests:

                                 Tests alone   Mutants   Noticed   Time
    Test2::Mutation v0.0.1       0.08 s        157       96%       1.0 s
    StrykerJS 10.2.0             0.32 s        143       96%       1.7 s
    Devel::Mutator 0.03          0.08 s        104       97%       16 s
    App::Test::Generator 0.57    0.08 s        90        96%       20 s

All do one mutant after the other here, on a machine of GitHub Actions in December 2026. The first two have the same
143 mutants, and Test2::Mutation has 14 more, for conditions. StrykerJS has more kinds of changes, which are
turned off for this. Some mutants never end: 5 of Devel::Mutator, and 11 of App::Test::Generator. Both wait for 10 seconds
then, as set here, and this time is not in the table.

A module with thousands of lines can take minutes. For a pull request, C<--in-diff> only changes the lines of a diff.

=head1 LIMITATIONS

=over 4

=item * A mutant starts in the middle of a test. What it does to files, databases or servers is seen by the
rest of the test. When this makes the test itself fail, the test is reported and not used. What it reads from a pipe or a socket is gone, and the test may wait for it forever.

=item * With C<-j> several tests run at the same time, also with their mutants, and a slow one even several times. When
they use the same file or port, a mutant may look like one that a test has noticed.

=item * The tests have to use L<Test2::V0>, L<Test::More> or anything else made with L<Test2::API>.

=item * What a subtest leaves behind, such as a changed global variable, may make a later subtest fail that
does not run the changed code itself. This is only noticed with C<exact>, which lets each mutant run to the end of the
test file. An operator that is also reached outside of the subtests always runs to the end.

=item * Only the code inside of subs is changed, and not C<BEGIN> blocks.

=item * What L<B::SourceMap> does not find is not changed, such as C<!>, C<++> and the code in a string C<eval>.

=item * Some mutants do the same as the original, for all that can be given to them. No test can kill
these.

=item * It needs C<fork>, and does not work on Windows. Tests that start threads have not been tried.

=back

=head1 INTERFACE

The command L<test2-mutation> is the one to use. It is made with:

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

=head1 SEE ALSO

L<Test2::Tools::FastCheck> finds inputs that break the code. This finds code that no input of the tests
would break.

L<Devel::Mutator> and L<App::Test::Generator> also change Perl code. Both write the changes to the files.

=head1 LICENSE

Copyright (C) kobaken.

This library is free software; you can redistribute it and/or modify
it under the same terms as Perl itself.

=head1 AUTHOR

kobaken E<lt>kentafly88@gmail.comE<gt>

=cut

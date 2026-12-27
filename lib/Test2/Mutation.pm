package Test2::Mutation;
use v5.38;

use File::Basename ();
use File::Find ();
use File::Path ();
use File::Spec ();
use File::Temp ();
use POSIX ();
use Time::HiRes ();
use Test2::Mutation::Report qw(STATUSES rank_of read_report);

our $VERSION = "v0.0.1";

# How long a mutant takes at most, in seconds of the CPU, to be tried before the other tests are known
use constant QUICK => 0.1;

sub new ($class, %options) {
    my $self = bless {
        include => $options{include} // ['lib'],
        files   => [map { File::Spec->abs2rel($_) } ($options{files} // [_find('lib', qr/\.pm\z/)])->@*],
        tests   => $options{tests}   // [_find('t', qr/\.t\z/)],
        timeout => $options{timeout} // 5,
        exact   => $options{exact},
        # For the tests of this module: the seconds after which a test may be stuck
        patience => $options{patience} // 30,
    }, $class;
    die "No module to change\n" if !$self->{files}->@*;
    die "No test to run\n"      if !$self->{tests}->@*;
    for my $path ($self->{files}->@*, $self->{tests}->@*) { die "$path: no such file\n" if !-f $path }
    return $self;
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
    my $directory = File::Temp->newdir;
    my %name_of   = map { $_ => $self->_name_of($_) } $self->{files}->@*;
    my @files     = map { ['file', $name_of{$_}, $_] } sort keys %name_of;
    my $output    = "$directory/output";
    my (%mutants, @broken, %is_loaded);

    my $run = sub ($test, @configuration) {
        my ($configuration, $report) = map { "$directory/$_" } qw(configuration report);
        unlink $report;
        _write_file($configuration, map { join("\t", @$_) . "\n" } ['report', $report], @files, @configuration);
        my ($status, @times) = $self->_run_test($test, $output, "-MTest2::Mutation::Worker=$configuration", $report);
        my $result = read_report($report);
        $is_loaded{$_} = 1 for $result->{loaded}->@*;
        # Only when the process that waits for it was killed
        kill KILL => -$result->{recorder} if $result->{recorder} && !$result->{outcome};
        return $result, $status, \@times;
    };
    my $known = sub { grep { $mutants{$_}{status} =~ /\A(?:killed|timeout)\z/ } sort keys %mutants };
    my $add   = sub ($test, $result) {
        for my $id (keys $result->{mutants}->%*) {
            my $mutant = $mutants{$id} //= $result->{mutants}{$id};
            my $status = $result->{status}{$id};
            $mutant->@{qw(status test)} = ($status, $test) if rank_of($status) > rank_of($mutant->{status});
        }
    };
    my $give_up = sub ($test, $reason) {
        push @broken, my $broken = { test => $test, reason => $reason, output => _read_file($output) };
        return $broken;
    };
    # Often as a mutant has changed what the test needs, such as a file
    my $is_failing = 'it fails when Test2::Mutation watches it';

    # A quick test gets its mutants at once. A slow one is only recorded: this tells which mutations make a
    # difference there, and how long is too long.
    my (%recorded, %times);
    my @limits = (['timeout', $self->{timeout}], ['patience', $self->{patience}]);
    for my $test ($self->{tests}->@*) {
        my ($result, $status, $times) = $run->(
            $test,
            @limits,
            $self->{exact} ? ['record'] : ['split', QUICK],
            (map { ['known', $_] } $known->()),
        );
        # Without a recorder there was no mutant to start
        my $outcome = $result->{outcome} // ($result->{recorder} ? 'failed' : $self->{exact} ? 'recorded' : 'tried');
        $outcome = 'failed' if $result->{recorder} && $outcome eq 'tried' && ($status || $result->{error});
        if ($outcome eq 'failed') {
            # The test may not like to go on in another process
            ($result, $status, $times) = $run->($test, ['record']);
            $outcome = 'recorded';
        }
        elsif ($outcome eq 'later') { $status = 0 }    # it was left in the middle

        if ($status) {
            my $broken = $give_up->($test, $is_failing);
            $broken->@{qw(reason output)} = ('it fails without any mutation', _read_file($output)) if ($self->_run_test($test, $output))[0];
        }
        elsif ($result->{error})    { $give_up->($test, $result->{error}) }
        elsif ($outcome eq 'tried') { $add->($test, $result) }
        else {
            $recorded{$test} = $result;
            # Without the time up to the first mutant, if that is known
            $times{$test} = [$result->{rest} // $times->[0], $times->[1]];
        }
    }

    # The quickest go first, as a mutant that one of them notices is not tried again
    for my $test (sort { $times{$a}[0] <=> $times{$b}[0] || $a cmp $b } keys %recorded) {
        my $result   = $recorded{$test};
        my @known    = $known->();
        my %is_known = map { $_ => 1 } @known;
        if (grep { !$is_known{$_} } keys $result->{differs}->%*) {
            my $seen = $self->{exact} ? {} : $result->{seen};
            ($result, my $status) = $run->(
                $test,
                @limits,
                ['times', $times{$test}->@*, $self->{exact} ? () : $result->{visits}->@*],
                (map { ['known', $_] } @known),
                (map { ['seen', $_, $seen->{$_}->@*] } sort keys %$seen),
            );
            if ($status || $result->{error}) { $give_up->($test, $status ? $is_failing : $result->{error}); next }
        }
        $add->($test, $result);
    }

    my @sorted = sort { $a->{path} cmp $b->{path} || $a->{line} <=> $b->{line} || $a->{column} <=> $b->{column} || $a->{order} <=> $b->{order} } values %mutants;
    @broken = sort { $a->{test} cmp $b->{test} } @broken;
    return { mutants => \@sorted, broken => \@broken, unused => [grep { !$is_loaded{$_} } $self->{files}->@*] };
}

# Returns the exit status, the seconds of the CPU, and the ones of the clock
sub _run_test ($self, $test, $output, $option = undef, $report = undef) {
    my @options = $option // ();
    open my $in, '<', $test or die "$test: $!";
    my $first = <$in> // '';
    push @options, $1 if $first =~ /\A#!.*\bperl\b.*\s(-[wtT]+)/;

    # A module that is not installed, such as this one, may come from PERL5LIB or -I
    my @include = map { "-I$_" } $self->{include}->@*, grep { !ref } @INC;
    my (undef, undef, @before) = times;
    my $start = Time::HiRes::time();
    my ($pid, $signal);
    {
        # The test does not get a signal that is only for this process, and would go on
        my @stops = grep { ($SIG{$_} // '') ne 'IGNORE' } qw(INT TERM HUP);
        local @SIG{@stops} = (sub ($name) { $signal = $name; _stop($pid, $name) if $pid }) x @stops;
        $pid = _start($output, $^X, @include, @options, $test);
        _stop($pid, $signal) if $signal;
        my $handler = $SIG{CHLD};
        local $SIG{CHLD} = sub { $handler->(@_) if ref $handler eq 'CODE' };    # it ends the sleep
        my ($written, $since) = (0, $start);
        while (waitpid($pid, POSIX::WNOHANG) == 0) {
            Time::HiRes::sleep(0.05);
            # A mutant may have taken what the test itself waits for, such as the text in a pipe
            my $now = $report && -s $report or next;
            if ($now != $written) { ($written, $since) = ($now, Time::HiRes::time()) }
            elsif (Time::HiRes::time() - $since > $self->{patience}) {
                my $longest = read_report($report)->{longest} // next;
                _stop($pid, 'KILL') if Time::HiRes::time() - $since > $longest;
            }
        }
    }
    my $status = $?;
    if ($signal) {
        File::Path::remove_tree(File::Basename::dirname($output));
        kill $signal => $$;
        die "stopped by SIG$signal\n";
    }
    my (undef, undef, @after) = times;
    return $status, $after[0] + $after[1] - $before[0] - $before[1], Time::HiRes::time() - $start;
}

# A test may need a moment to clean up, or not care about the signal. It is sent again before SIGKILL, as a
# test that is waiting for a mutant ends the mutant then.
sub _stop ($pid, $signal) {
    for ([$signal, 3], [$signal, 0.2], ['KILL', 5]) {
        my ($name, $seconds) = @$_;
        kill $name => $pid;
        for (1 .. 20 * $seconds) {
            return if waitpid $pid, POSIX::WNOHANG;
            Time::HiRes::sleep(0.05);
        }
    }
}

sub _start ($output, @command) {
    my $pid = fork // die "fork: $!";
    if (!$pid) {
        local @SIG{qw(INT TERM HUP)} = map { ($SIG{$_} // '') eq 'IGNORE' ? 'IGNORE' : 'DEFAULT' } qw(INT TERM HUP);
        open STDIN,  '<',  '/dev/null';
        open STDOUT, '>',  $output;
        open STDERR, '>&', \*STDOUT;
        exec @command;
        exit 127;
    }
    return $pid;
}

sub _read_file ($path) {
    open my $in, '<', $path or return '';
    local $/;
    return <$in> // '';
}

sub _write_file ($path, @lines) {
    open my $out, '>', $path or die "$path: $!";
    print $out @lines;
    close $out or die "$path: $!";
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

With this F<lib/Price.pm>:

    sub discounted ($price, $member, $coupon) {
        # Members, and big orders with a coupon
        if ($member || $coupon && $price >= 5000) { return $price * 0.9 }
        return $price;
    }

and this F<t/price.t>, which runs all the lines:

    is Price::discounted(1000, 1, 0), 900,  'a member';
    is Price::discounted(9000, 0, 1), 8100, 'a big order with a coupon';
    is Price::discounted(1000, 0, 0), 1000, 'anybody else';

the command C<test2-mutation> prints:

    lib/Price.pm:6:27: && -> ||  survived
            if ($member || $coupon && $price >= 5000) { return $price * 0.9 }
                                   ^^

    lib/Price.pm:6:37: >= -> >  survived
            if ($member || $coupon && $price >= 5000) { return $price * 0.9 }
                                             ^^

    6 mutants: 4 killed, 2 survived. The tests notice 67%.

Nobody would know if a coupon alone gave the discount, as no test has a small order with one. And no
test has an order of exactly 5000.

=head1 DESCRIPTION

Coverage tells which code the tests run, not whether they check what it does. Mutation testing changes
the code a little, and runs the tests again. When none fails, either a test is missing, or the code
does not matter.

This is known to be slow, as each change needs another run of the tests. Here it takes seconds, since
nothing is compiled twice and only the end of a test runs again: see L</HOW IT WORKS>.

The files are never written to. The places come from L<B::SourceMap>.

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

=item 2. When there is something to try, the test runs again. This is the process that the mutants come from.

=item 3. When the test reaches an operator for which a change would make a difference, the process
forks. As long as C<< > >> and C<< >= >> give the same, there is nothing to try.

=item 4. The child goes on with the other operator, from there to its first failure, or to the end of the
last subtest that reaches it. The parent waits, and goes on without the change.

=back

F<docs/design.md> tells more.

=head1 LIMITATIONS

=over 4

=item * A mutant starts in the middle of a test. What it does to files, databases or servers is seen by the
rest of the test. When this makes the test itself fail, the test is reported and not used. What it reads from a pipe or a socket is gone, and the test may wait for it forever.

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

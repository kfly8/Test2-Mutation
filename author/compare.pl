#!/usr/bin/env perl
# compare.pl <directory of a distribution> [part parts]: writes each mutant to a copy of it all,
# runs the tests there, and lists the ones for which Test2::Mutation says something else.
use v5.38;
use Cwd qw(abs_path);
use File::Temp ();
use Test2::Mutation;
use Test2::Mutation::Mutators qw(changed_lines);

my ($directory, $part, $parts) = (@ARGV, 0, 1);
chdir $directory or die "$directory: $!";
@INC = map { ref ? $_ : abs_path($_) // $_ } @INC;

my $project   = Test2::Mutation->new;
my $result    = $project->run;
my $number    = 0;
my %is_broken = map { $_->{test} => 1 } $result->{broken}->@*;
my %count;

# In a copy of everything, as a test may put its own lib before the others
my $copy = File::Temp->newdir;
system('cp', '-RL', '.', "$copy/all") == 0 or die 'cp failed';
chdir "$copy/all" or die $!;

my @include = map { "-I$_" } 'lib', grep { !ref } @INC;
for my $mutant ($result->{mutants}->@*) {
    next if $number++ % $parts != $part;
    my ($path, $status) = $mutant->@{ qw(path status) };
    my $source = read_file($path);
    my @lines  = split /^/, $source;
    my $new    = changed_lines($mutant, \@lines);
    if (!%$new) {
        $count{'not compared'}++;
        next
    }
    write_file($path, join '', map { $new->{$_} // $lines[ $_ - 1 ] } 1 .. @lines);

    # Otherwise the tests would fail, as if they had killed it
    if (run_perl(@include, '-c', $path) != 0) {
        $count{'do not compile'}++;
        print 'does not compile: ', $project->format_mutant($mutant, \@lines);
        write_file($path, $source);
        next;
    }

    my $expected = 'survived';
    for my $test (grep { !$is_broken{$_} } $project->{tests}->@*) {
        my $status = run_perl(@include, $test);
        next if $status == 0;
        $expected = ($status & 127) == 14 ? 'timeout' : 'killed';
        last;
    }
    write_file($path, $source);
    $status = 'survived' if $status eq 'not reached';
    if ($status eq $expected) {
        $count{same}++
    } else {
        $count{different}++;
        print "$expected in the source: ", $project->format_mutant($mutant, \@lines)
    }
}
say join ', ', map { "$count{$_} $_" } sort keys %count;
chdir '/';    # so that the copy can be removed

sub run_perl (@arguments) {
    my $pid = fork // die $!;
    if (!$pid) {
        open STDOUT, '>', '/dev/null';
        open STDERR, '>', '/dev/null';
        alarm 10;
        exec $^X, @arguments;
    }
    waitpid $pid, 0;
    return $?;
}

sub read_file ($path) {
    open my $in, '<:raw', $path or die "$path: $!";
    local $/;
    return scalar <$in>;
}

sub write_file ($path, $content) {
    open my $out, '>:raw', $path or die "$path: $!";
    print $out $content;
    close $out or die "$path: $!";
}

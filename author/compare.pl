#!/usr/bin/env perl
# compare.pl <directory of a distribution> [part parts]: writes each mutant to a copy of it all,
# runs the tests there, and lists the ones for which Test2::Mutation says something else.
#
# Only the text of the operator changes, so "$x || $y && $z" may become another expression than the
# mutant: look at these before blaming anything.
use v5.38;
use Cwd qw(abs_path);
use File::Temp ();
use Test2::Mutation;

my ($directory, $part, $parts) = (@ARGV, 0, 1);
chdir $directory or die "$directory: $!";
@INC = map { ref ? $_ : abs_path($_) // $_ } @INC;

my $project = Test2::Mutation->new;
my $result  = $project->run;
my $number  = 0;
my %is_broken = map { $_->{test} => 1 } $result->{broken}->@*;
my %count;

# In a copy of everything, as a test may put its own lib before the others
my $copy = File::Temp->newdir;
system('cp', '-RL', '.', "$copy/all") == 0 or die 'cp failed';
chdir "$copy/all" or die $!;

for my $mutant ($result->{mutants}->@*) {
    next if $number++ % $parts != $part;
    my ($path, $text, $replacement, $status) = $mutant->@{qw(path text replacement status)};
    if ($replacement =~ / /) { $count{'not compared'}++; next }

    my $source = read_file($path);
    my @lines  = split /^/, $source;
    substr($lines[$mutant->{line} - 1], $mutant->{column}, length $text) = $replacement;
    write_file($path, join '', @lines);

    my $expected = 'survived';
    for my $test (grep { !$is_broken{$_} } $project->{tests}->@*) {
        my $pid = fork // die $!;
        if (!$pid) {
            open STDOUT, '>', '/dev/null';
            open STDERR, '>', '/dev/null';
            alarm 10;
            exec $^X, (map { "-I$_" } 'lib', grep { !ref } @INC), $test;
        }
        waitpid $pid, 0;
        next if $? == 0;
        $expected = ($? & 127) == 14 ? 'timeout' : 'killed';
        last;
    }
    write_file($path, $source);
    $status = 'survived' if $status eq 'not reached';
    if ($status eq $expected) { $count{same}++ }
    else { $count{different}++; print "$expected in the source: ", $project->format_mutant($mutant, $lines[$mutant->{line} - 1]) }
}
say join ', ', map { "$count{$_} $_" } sort keys %count;
chdir '/'; # so that the copy can be removed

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

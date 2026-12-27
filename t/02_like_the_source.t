=pod

Changing the ops in memory has to give what changing the source would give. So each mutant is also
written to a file, and the test runs again with that.

=cut

use v5.38;
use Test2::V0;

use B::SourceMap;
use Cwd qw(getcwd);
use File::Temp ();
use POSIX qw(SIGVTALRM);
use Test2::Mutation;
use Time::HiRes qw(ITIMER_VIRTUAL setitimer);

chdir 't/every' or die $!;
unshift @INC, map { m{\A/} ? $_ : getcwd() . "/../../$_" } grep { !ref } @INC;

my $result = Test2::Mutation->new(tests => ['test.pl'])->run;
is $result->{broken}, [], 'the test can be used' or diag map { $_->{output} } $result->{broken}->@*;
my @mutants = $result->{mutants}->@*;

# The operators of the twin come in the same order, but further to the right
my sub places ($path) {
    my $pid = open(my $out, '-|') // die $!;
    if (!$pid) {
        my $found = B::SourceMap->record($path, sub { require "./$path" });
        say "$_->{line}:$_->{column}" for sort { $a->{line} <=> $b->{line} || $a->{column} <=> $b->{column} } grep { !$_->{unknown} } @$found;
        close STDOUT;
        require POSIX; POSIX::_exit(0);
    }
    chomp(my @places = <$out>);
    return @places;
}
my %in_twin;
@in_twin{ places('lib/Every.pm') } = my @twins = places('twin/Every.pm');
is scalar(keys %in_twin), scalar @twins, 'the twin has the same operators';

open my $in, '<', 'twin/Every.pm' or die $!;
my @twin = <$in>;

# Where the parenthesis at this column closes
my sub closing ($line, $open) {
    my $depth = 0;
    for my $column ($open .. length($line) - 1) {
        my $character = substr $line, $column, 1;
        $depth++ if $character eq '(';
        return $column if $character eq ')' && --$depth == 0;
    }
    die "No parenthesis in $line";
}

# The condition of a loop that never runs again, whatever it is
my sub never ($line, $column, $text) {
    if ($text eq 'for') {
        my $open = index $line, '(', index $line, ';', $column;
        substr $line, closing($line, $open), 1, '&& 0)';
        return $line;
    }
    substr $line, index($line, '(', $column), 1, $text eq 'until' ? '(1 || ' : '(0 && ';
    return $line;
}

# The condition of "?:" is in parentheses there
my sub negated ($line, $column) {
    my $open = 0;
    $open++ until substr($line, $open, 1) eq '(' && closing($line, $open) == $column - 2;
    substr $line, $open, 0, '!';
    return $line;
}

my sub changed ($mutant) {
    my ($number, $column) = split /:/, $in_twin{"$mutant->{line}:$mutant->{column}"};
    my @lines = @twin;
    my $line  = \$lines[$number - 1];
    my ($text, $replacement) = $mutant->@{qw(text replacement)};
    if ($replacement =~ /\Anever/) { $$line = never($$line, $column, $text) }
    elsif ($text eq '?')           { $$line = negated($$line, $column) }
    elsif ($text eq 'elsif')       { substr $$line, index($$line, '(', $column) + 1, 0, '!' }
    else                           { substr $$line, $column, length $text, $replacement }
    return join '', @lines;
}

my %count;
for my $mutant (@mutants) {
    my $directory = File::Temp->newdir;
    open my $out, '>', "$directory/Every.pm" or die $!;
    print $out my $source = changed($mutant);
    close $out;
    my $pid = fork // die $!;
    if (!$pid) {
        open STDOUT, '>', '/dev/null';
        open STDERR, '>', "$directory/errors";
        setitimer(ITIMER_VIRTUAL, 1);    # stays for the next program, and does not depend on what else runs
        exec $^X, (map { "-I$_" } "$directory", @INC), 'test.pl';
    }
    waitpid $pid, 0;
    my $expected = $? == 0 ? 'survived' : ($? & 127) == SIGVTALRM ? 'timeout' : 'killed';
    my $line     = (split /^/, $source)[$mutant->{line} - 1];
    my $status   = $mutant->{status} eq 'not reached' ? 'survived' : $mutant->{status};
    is $status, $expected, "$mutant->{line}:$mutant->{column} $mutant->{text} -> $mutant->{replacement}"
        or diag $line, do { open my $errors, '<', "$directory/errors"; <$errors> };
    $count{$expected}++;
}
ok $count{killed} > 50 && $count{survived} > 10, 'there are enough of both' or diag join ' ', %count;

done_testing;

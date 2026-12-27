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
use Test2::Mutation::Mutators qw(changes_of);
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

my @source = do { open my $in, '<', 'lib/Every.pm' or die $!; <$in> };

# An operator changes in the twin, where parentheses keep its operands. The other changes are the ones that are shown.
my sub changed ($mutant) {
    my @lines = $mutant->{replacement} =~ / / ? @source : @twin;
    my ($number, $column) = split /:/, $in_twin{"$mutant->{line}:$mutant->{column}"};
    my @changes = $mutant->{replacement} =~ / / ? changes_of($mutant) : [$number, $column, length $mutant->{text}, $mutant->{replacement}];
    ok scalar(@changes), "$mutant->{line}:$mutant->{column} can be shown";
    for my $change (reverse @changes) {
        my ($line, $from, $length, $text) = @$change;
        substr($lines[$line - 1], $from, $length) = $text;
    }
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

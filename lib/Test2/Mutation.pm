package Test2::Mutation;
use v5.38;

use File::Find ();
use File::Temp ();
use Time::HiRes ();

our $VERSION = "v0.0.1";

my @STATUSES = ('killed', 'timeout', 'survived', 'not reached');

sub new ($class, %options) {
    my $self = bless {
        include => $options{include} // ['lib'],
        files   => $options{files}   // [_find('lib', qr/\.pm\z/)],
        tests   => $options{tests}   // [_find('t', qr/\.t\z/)],
        timeout => $options{timeout} // 5,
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
        my $prefix = $directory =~ s{/*\z}{/}r;
        return substr $path, length $prefix if index($path, $prefix) == 0;
    }
    die "$path: not in " . join(', ', $self->{include}->@*) . "\n";
}

# Returns { mutants => [{ path, line, column, text, replacement, status, test }], broken => [{ test, reason, output }] }
sub run ($self) {
    my $directory = File::Temp->newdir;
    my %name_of   = map { $_ => $self->_name_of($_) } $self->{files}->@*;
    my (%mutants, @broken);

    # First without any mutation: a test that fails cannot notice anything. It also tells how long
    # is too long, and lets the quickest ones begin.
    my %seconds;
    for my $test ($self->{tests}->@*) {
        my ($status, $seconds) = $self->_run_test($test, "$directory/output");
        if ($status) { push @broken, { test => $test, reason => 'it fails without any mutation', output => _read_file("$directory/output") } }
        else         { $seconds{$test} = $seconds }
    }

    for my $test (sort { $seconds{$a} <=> $seconds{$b} || $a cmp $b } keys %seconds) {
        my ($configuration, $report) = map { "$directory/$_" } qw(configuration report);
        unlink $report;
        my $cpu = 1000 * (0.3 + 3 * $seconds{$test});
        _write_file($configuration, map { join("\t", @$_) . "\n" }
            ['report', $report],
            ['limits', int $cpu, int(1000 * $self->{timeout} + $cpu)],
            (map { ['file', $name_of{$_}, $_] } sort keys %name_of),
            (map { ['known', $_] } grep { $mutants{$_}{status} =~ /\A(?:killed|timeout)\z/ } sort keys %mutants),
        );
        my ($status) = $self->_run_test($test, "$directory/output", "-MTest2::Mutation::Worker=$configuration");
        my $reason = $status ? 'it fails when Test2::Mutation watches it' : _merge(\%mutants, $test, $report);
        push @broken, { test => $test, reason => $reason, output => _read_file("$directory/output") } if $reason;
    }

    my @sorted = sort { $a->{path} cmp $b->{path} || $a->{line} <=> $b->{line} || $a->{column} <=> $b->{column} || $a->{order} <=> $b->{order} } values %mutants;
    return { mutants => \@sorted, broken => \@broken };
}

sub _run_test ($self, $test, $output, @options) {
    open my $in, '<', $test or die "$test: $!";
    my $first = <$in> // '';
    push @options, $1 if $first =~ /\A#!.*\bperl\b.*\s(-[wtT]+)/;

    # A module that is not installed, such as this one, may come from PERL5LIB or -I
    my @include = map { "-I$_" } $self->{include}->@*, grep { !ref } @INC;
    my (undef, undef, @before) = times;
    my $pid = fork // die "fork: $!";
    if (!$pid) {
        open STDIN,  '<',  '/dev/null';
        open STDOUT, '>',  $output;
        open STDERR, '>&', \*STDOUT;
        exec $^X, @include, @options, $test;
        exit 127;
    }
    waitpid $pid, 0;
    my $status = $?;
    my (undef, undef, @after) = times;
    return $status, $after[0] + $after[1] - $before[0] - $before[1];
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

my %RANK = (killed => 3, timeout => 2, survived => 1, 'not reached' => 0);

# Returns why the report cannot be used, or nothing
sub _merge ($mutants, $test, $report) {
    open my $in, '<', $report or return;    # it did not load any of the files
    chomp(my @lines = <$in>);
    my ($error) = map { /\Aerror\t(.+)/ ? $1 : () } @lines;
    return $error if defined $error;

    my %id_of;
    for my $line (@lines) {
        my ($kind, @values) = split /\t/, $line;
        if ($kind eq 'mutation') {
            my ($point, $choice, $id, $path, $line_number, $column, $text, $replacement) = @values;
            $id_of{$point}[$choice] = $id;
            $mutants->{$id} //= {
                path => $path, line => $line_number, column => $column, order => $choice,
                text => $text, replacement => $replacement, status => 'not reached',
            };
        }
        elsif ($kind eq 'reached') { _set_status($mutants->{$_}, 'survived', $test) for $id_of{ $values[0] }->@* }
        elsif ($kind eq 'status')  { _set_status($mutants->{ $id_of{ $values[0] }[ $values[1] ] }, $values[2], $test) }
    }
    return;
}

sub _set_status ($mutant, $status, $test) {
    return if $RANK{$status} <= $RANK{ $mutant->{status} };
    $mutant->{status} = $status;
    $mutant->{test}   = $test;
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
        join(', ', map { "$count{$_} $_" } grep { $count{$_} } @STATUSES) || 'none',
        @$mutants ? sprintf('%.0f%%', 100 * $noticed / @$mutants) : 'nothing';
}

1;
__END__

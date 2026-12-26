package Test2::Mutation::Worker;
use v5.38;

use B::SourceMap;
use Test2::Mutation::Mutators qw(mutations_of);
require XSLoader;

XSLoader::load();

my %files;    # what "require" is given => the path to report
my %known;    # the mutations that an earlier test file has noticed
my $report;

# perl -MTest2::Mutation::Worker=CONFIGURATION test.t
sub import ($class, $configuration = undef) {
    return if !defined $configuration;
    my ($cpu, $wall);
    open my $in, '<', $configuration or die "$configuration: $!";
    while (my $line = <$in>) {
        chomp $line;
        my ($key, @values) = split /\t/, $line;
        if    ($key eq 'file')   { $files{ $values[0] } = $values[1] }
        elsif ($key eq 'known')  { $known{ $values[0] } = 1 }
        elsif ($key eq 'limits') { ($cpu, $wall) = @values }
        elsif ($key eq 'report') { $report = $values[0] }
    }
    close $in;
    _setup($report, $cpu, $wall);
    _watch_require();
}

# The test loads the modules itself, when it wants to, so that nothing changes for it
sub _watch_require () {
    my $previous = ${^HOOK}{require__before};
    my $recording = 0;
    ${^HOOK}{require__before} = sub {
        my $after = $previous ? $previous->($_[0]) : undef;
        my $name  = $_[0];
        return $after if $recording || exists $INC{$name} || !_is_parent();
        # Also "./lib/Price.pm"
        return $after if !grep { $name eq $_ || $name =~ m{/\Q$_\E\z} } keys %files;

        $recording = 1;
        my $from = _collect();
        B::SourceMap->start(keys %files);
        return sub {
            my @addresses = _collected($from);
            my $operators = B::SourceMap->stop;
            $recording = 0;
            _aim_all($from, \@addresses, $operators);
            $after->(@_) if ref $after eq 'CODE';
        };
    };
}

# The path to report for a file that was loaded. Another module of the same name, such as a mock in
# t/lib, is none of ours. The one in blib is a copy.
sub _path_of ($loaded) {
    state %found;
    return $found{$loaded} //= do {
        my ($path) = grep { _is_same($loaded, $_) } map { $files{$_} } grep { $loaded eq $_ || $loaded =~ m{/\Q$_\E\z} } keys %files;
        $path // '';
    };
}

sub _is_same ($one, $other) {
    my ($first, $second) = map { join ':', (stat)[0, 1] } $one, $other;
    return $first eq $second || _content($one) eq _content($other);
}

sub _content ($path) {
    open my $in, '<:raw', $path or return '';
    local $/;
    return <$in> // '';
}

sub _aim_all ($from, $addresses, $operators) {
    my %operator_at = map { $_->{address} => $_ } grep { !$_->{unknown} && _path_of($_->{file}) } @$operators;

    open my $out, '>>', $report or die "$report: $!";
    say $out "loaded\t$_" for grep { length } map { _path_of($_) } grep { defined && !ref } values %INC;
    # From the last one, as the ops of one that is gone may have had the same address
    for my $index (reverse 0 .. $#$addresses) {
        my $operator = delete $operator_at{ $addresses->[$index] } // next;
        my @names;
        for my $mutation (mutations_of($operator)) {
            my $path = _path_of($operator->{file});
            my $id   = join ':', $path, $operator->@{qw(line column)}, $mutation->{text};
            say $out join "\t", 'mutation', $from + $index, scalar @names, $id, $path, $operator->@{qw(line column text)}, $mutation->{text};
            push @names, $known{$id} ? '' : $mutation->{op};
        }
        _aim($from + $index, @names) if @names;
    }
    close $out or die "$report: $!";
}

# ---- In a mutant ----

my $is_mutant;

sub _in_mutant {
    $is_mutant = 1;
    _silence();
    return if !$INC{'Test2/API.pm'};
    for my $hub (Test2::API::test2_stack()->all) {
        next if $hub->isa('Test2::Hub::Interceptor');
        $hub->format(undef);
        # The events of another process would be sent to the parent
        $hub->{pid} = $$;
        # The first failure is enough
        $hub->listen(sub ($hub, $event, @) { _exit(1) if $event->causes_fail }, inherit => 1);
    }
}

# This one runs after those of the test, since it was compiled before
END {
    if ($is_mutant) {
        # Test2 leaves the exit status alone in a process that did not load it
        my ($hub) = $INC{'Test2/API.pm'} ? Test2::API::test2_stack()->all : ();
        my $plan = $hub && $hub->plan;
        # Without a hub it has ended before the first test
        my $is_complete = defined $plan && ($plan !~ /\A[0-9]+\z/ || $plan == $hub->count) && $hub->is_passing;
        # Without the destructors that are left: what they remove is still used by the parent
        _exit($? || !$is_complete ? 1 : 0);
    }
    elsif (defined $report && _is_parent() && -e $report && !$INC{'Test2/API.pm'}) {
        open my $out, '>>', $report;
        say $out "error\tit does not use Test2 or Test::More, so its failures cannot be seen";
    }
}

1;
__END__

=encoding utf-8

=head1 NAME

Test2::Mutation::Worker - Runs one test file with mutations

=head1 DESCRIPTION

Loaded by L<Test2::Mutation> in the process of each test file. Not to be used directly.

=cut

#!/usr/bin/env perl
# measure.pl [name part]: times Test2::Mutation and the tools of other languages, one after the other, each in its own
# container, and prints the results as JSON. Only the ones with this part in the name, if given. Needs Docker.
use v5.36;
use utf8;
use FindBin;
use JSON::PP;
use POSIX qw(strftime);

use constant JOBS => 4;    # the processors of the machines of GitHub Actions

my $only = shift // '';
my $top  = "$FindBin::Bin/../..";

# The mutants: how many there are, and how many of them the tests notice
my $statuses = sub ($killed, $timeout, $survived) { return { mutants => $killed + $timeout + $survived, noticed => $killed + $timeout } };

my $test2_mutation = {
    name    => 'Test2::Mutation',
    image   => 'perl',
    times   => 5,
    version => 'test2-mutation --version',
    command => sub ($jobs) { "test2-mutation -j $jobs" },
    most    => 1,    # as exit status. More when a test could not be used, and then the mutants are not all tried.
    count   => sub ($output) {
        my ($mutants, $counts) = $output =~ /^(\d+) mutants: (.*)\. Mutation score/m or return;
        my %count = map { reverse split / /, $_, 2 } split /, /, $counts;
        return { mutants => 0 + $mutants, noticed => ($count{killed} // 0) + ($count{timeout} // 0) };
    },
};

my $devel_mutator = {
    name     => 'Devel::Mutator',
    language => 'Perl',
    image    => 'perl',
    version  => q{perl -MDevel::Mutator -e 'print Devel::Mutator->VERSION'},
    command  => sub ($jobs) { $jobs == 1 ? q{mutator mutate $(find lib -name '*.pm') && mutator test --timeout=10 --command='prove -lr t'} : undef },
    count    => sub ($output) {
        my ($survived, $mutants) = $output =~ m{^Result: \w+ \((\d+)/(\d+)\)}m or return;
        my $timeouts = () = $output =~ m{^\(\d+/\d+\) .* n/a \(timeout 10s\)$}mg;
        return { mutants => 0 + $mutants, noticed => $mutants - $survived, waiting => 10 * $timeouts };
    },
};

my $test_generator = {
    name     => 'App::Test::Generator',
    language => 'Perl',
    image    => 'perl',
    version  => q{perl -MApp::Test::Generator -e 'print App::Test::Generator->VERSION'},
    command  => sub ($jobs) { $jobs == 1 ? 'test-generator-mutate --lib lib --tests t --timeout 10' : undef },
    count    => sub ($output) {
        my %count = $output =~ /^(Total|Killed|Timed out): (\d+)$/mg;
        return if !defined $count{Total} || !defined $count{Killed};
        return { mutants => 0 + $count{Total}, noticed => 0 + $count{Killed}, waiting => 10 * ($count{'Timed out'} // 0) };
    },
};

my $stryker_js = {
    name     => 'StrykerJS',
    language => 'JavaScript',
    image    => 'javascript',
    times    => 5,
    tests    => 'npx mocha test/*.mjs',
    version  => 'npx stryker --version',
    command  => sub ($jobs) { "npx stryker run --concurrency $jobs" },
    count    => sub ($output) {
        my ($killed, $timeout, $survived) = $output =~ /^All files\s*\|[^|]+\|[^|]+\|\s*(\d+) \|\s*(\d+) \|\s*(\d+) \|/m or return;
        return $statuses->($killed, $timeout, $survived);
    },
};

# The same functions with the same tests, in the directory of each language. None has a loop: a mutant of one may never
# end, and most tools then wait for some seconds, which would be nearly all of their time here.
my @tools = (
    { %$test2_mutation, language => 'Perl', directory => '/calc', tests => 'perl -Ilib t/calc.t' },
    { %$devel_mutator, directory => '/calc', tests => 'perl -Ilib t/calc.t' },
    { %$test_generator, directory => '/calc', tests => 'perl -Ilib t/calc.t' },
    { %$stryker_js, directory => '/calc' },
    {
        name      => 'mutmut',
        language  => 'Python',
        image     => 'python',
        directory => '/calc',
        tests     => 'python -m pytest -q',
        version   => q{python -c 'from importlib.metadata import version; print(version("mutmut"))'},
        command   => sub ($jobs) { "mutmut run --max-children $jobs" },
        count     => sub ($output) {
            # The last state of the line that it writes again and again
            my ($killed, $timeout, $survived) = $output =~ /.*🎉\s*(\d+).*?⏰\s*(\d+).*?🙁\s*(\d+)/s or return;
            return $statuses->($killed, $timeout, $survived);
        },
    },
    {
        name      => 'cosmic-ray',
        language  => 'Python',
        image     => 'python',
        directory => '/calc',
        tests     => 'python -m pytest -q',
        version   => q{python -c 'from importlib.metadata import version; print(version("cosmic-ray"))'},
        command   => sub ($jobs) { $jobs == 1 ? 'cosmic-ray init cosmic-ray.toml all.sqlite && cosmic-ray exec cosmic-ray.toml all.sqlite' : undef },
        report    => 'cr-report all.sqlite',
        count     => sub ($output) {
            my ($mutants)  = $output =~ /^complete: (\d+) \(100\.00%\)/m or return;
            my ($survived) = $output =~ /^surviving mutants: (\d+)/m or return;
            return { mutants => 0 + $mutants, noticed => $mutants - $survived };
        },
    },
    {
        name      => 'Infection',
        language  => 'PHP',
        image     => 'php',
        directory => '/calc',
        tests     => 'vendor/bin/phpunit',
        version   => 'vendor/bin/infection --version',
        command   => sub ($jobs) { "vendor/bin/infection --threads=$jobs --no-progress --no-interaction" },
        count     => sub ($output) {
            my ($killed)   = $output =~ /(\d+) mutants were killed/ or return;
            my ($survived) = $output =~ /(\d+) covered mutants were not detected/;
            my ($timeout)  = $output =~ /(\d+) time outs were encountered/;
            return $statuses->($killed, $timeout // 0, $survived // 0);
        },
    },
);

my @distributions = map {
    {
        %$test2_mutation,
            name      => $_,
            directory => "/modules/$_",
            times     => 3,
            tests     => 'prove -lr t',
    }
} qw(Try-Tiny-0.32 HTTP-Date-6.08 URI-5.40 Moo-2.005005);

# Of another architecture, which takes too long for the big ones
my @rewritten = map {
    my $distribution = $_;
    map {
        {
            %$_, name => "$_->{name}, $distribution", directory => "/modules/$distribution", tests => 'prove -lr t'
        }
    } $devel_mutator, $test_generator;
} qw(Try-Tiny-0.32 HTTP-Date-6.08);

# A library that is written in the same way in both languages, with the same tests, loops included. StrykerJS leaves out
# the kinds of changes that Test2::Mutation does not have, so that both change the same operators.
my @same_logic = (
    { %$test2_mutation, name => 'Test2::Mutation, calendar', language => 'Perl', directory => '/calendar', tests => 'perl -Ilib t/calendar.t' },
    { %$stryker_js, name => 'StrykerJS, calendar', directory => '/calc/calendar' },
    map {
        {
            %$_, name => "$_->{name}, calendar", directory => '/calendar', tests => 'perl -Ilib t/calendar.t'
        }
    } $devel_mutator, $test_generator,
);

sub image ($name) { return "test2-mutation-benchmark-$name" }

sub build ($name) {
    my @arguments = $name eq 'perl' ? ('-f', "$FindBin::Bin/perl/Dockerfile", $top) : "$FindBin::Bin/$name";
    open my $stdout, '>&', \*STDOUT or die $!;
    open STDOUT, '>&', \*STDERR or die $!;    # this has only the results
    my $status = system 'docker', 'build', '--quiet', '-t', image($name), @arguments;
    open STDOUT, '>&', $stdout or die $!;
    die "Cannot build the image of $name\n" if $status;
}

# What a command prints in a new container, its exit status, and how many seconds it takes there. Another command may
# print more after that.
sub run ($benchmark, $command, $report = ':') {
    my $script = "start=\$(date +%s%N); { $command; } 2>&1; status=\$?; end=\$(date +%s%N); $report; echo; echo \"\$status \$((end - start))\"";
    open my $out, '-|', qw(docker run --rm --init --network none --workdir), $benchmark->{directory}, image($benchmark->{image}), 'bash', '-c', $script
         or die "docker: $!";
    binmode $out, ':encoding(UTF-8)';
    my $output = do { local $/; <$out> };
    close $out;
    $output =~ s/\n(\d+) (\d+)\n\z// or die "No result of '$command':\n$output\n";
    return ($output, $1, $2 / 1e9);
}

sub median (@values) { return (sort { $a <=> $b } @values)[ $#values / 2 ] }

# The mutants, how many of them the tests notice, and the seconds of one run
sub measure_once ($benchmark, $name, $command) {
    my ($output, $status, $seconds) = run($benchmark, $command, $benchmark->{report} // ':');
    die "$name fails:\n$output\n" if $status > ($benchmark->{most} // 255);
    my $count = $benchmark->{count}->($output) or die "Cannot read what $name prints:\n", substr($output, -3000), "\n";
    die "$name has no mutants\n" if !$count->{mutants};
    return ($count, $seconds);
}

sub measure ($benchmark) {
    my %result = $benchmark->%{ grep { exists $benchmark->{$_} } qw(name language) };
    ($result{version}) = (run($benchmark, $benchmark->{version}))[0] =~ /(\d+(?:\.\d+)+)/ or die "No version of $result{name}\n";

    my @tests = map {
        my ($output, $status, $seconds) = run($benchmark, $benchmark->{tests});
        die "The tests of $result{name} fail:\n$output\n" if $status;
        $seconds;
    } 1 .. 5;
    $result{tests} = median(@tests);

    for my $jobs (1, JOBS) {
        my $command = $benchmark->{command}->($jobs) // next;
        my @seconds;
        for (1 .. $benchmark->{times} // 1) {
            my ($count, $seconds) = measure_once($benchmark, $result{name}, $command);
            %result = (%result, %$count) if $jobs == 1;
            push @seconds, $seconds;
        }
        $result{seconds}{$jobs} = median(@seconds);
        printf STDERR "%s: %.2f seconds with %d at the same time, %d of %d noticed\n", $result{name}, $result{seconds}{$jobs}, $jobs, @result{ qw(noticed mutants) };
    }
    return \%result;
}

sub processor {
    open my $in, '<', '/proc/cpuinfo' or return 'unknown';
    my ($name) = map { /^model name\s*:\s*(.+)/ ? $1 : () } <$in>;
    return $name // 'unknown';
}

binmode $_, ":encoding(UTF-8)" for *STDOUT, *STDERR;

my @wanted    = grep { index($_->{name}, $only) >= 0 } @tools, @same_logic, @distributions, @rewritten;
my %is_needed = map { $_->{image} => 1 } @wanted;
build($_) for sort keys %is_needed;

chomp(my $commit = `git -C "$top" rev-parse HEAD`);
my %result = (
    date          => strftime('%Y-%m-%d', gmtime),
    commit        => $commit,
    processor     => processor(),
    jobs          => JOBS,
    tools         => [ map { measure($_) } grep { index($_->{name}, $only) >= 0 } @tools ],
    same_logic    => [ map { measure($_) } grep { index($_->{name}, $only) >= 0 } @same_logic ],
    distributions => [ map { measure($_) } grep { index($_->{name}, $only) >= 0 } @distributions ],
    rewritten     => [ map { measure($_) } grep { index($_->{name}, $only) >= 0 } @rewritten ],
);
print JSON::PP->new->canonical->utf8(0)->encode(\%result), "\n";

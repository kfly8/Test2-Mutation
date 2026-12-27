# Several test files at the same time
use v5.38;
use Test2::V0;

use lib 't/lib';
use Project qw(mutate statuses);
use File::Temp ();

subtest 'the same result' => sub {
    my @files = (
        'lib/My.pm' => "package My; use v5.38;\n" . join('', map { "sub f$_ (\$n) { return \$n + $_ }\n" } 1 .. 6) . "1;\n",
        (map { ("t/$_.t" => "use Test2::V0; use My; is My::f$_(1), 1 + $_; My::f6(1); done_testing;\n") } 1 .. 5),
        't/slow.t' => "use Test2::V0; use My; is My::f1(1), 2; My::f6(1); my \$end = 0.2 + (times)[0]; while ((times)[0] < \$end) { 1 for 1 .. 10000 } done_testing;\n",
    );
    my @expected = ((map { ($_ + 1) . ':24 + -> - killed' } 1 .. 5), '7:24 + -> - survived');
    is statuses(mutate(@files, { jobs => $_ })), \@expected, "jobs => $_" for 1, 2, 10;
};

subtest 'how many' => sub {
    # Each test tells when it starts and ends
    my $directory = File::Temp->newdir;
    local $ENV{EVENTS} = "$directory/events";
    my $tell  = 'my $tell = sub { open my $out, ">>", $ENV{EVENTS} or die; syswrite $out, $_[0]; close $out };';
    my @files = ('lib/My.pm' => "package My; 1;\n", map { ("t/$_.t" => "use Test2::V0; $tell \$tell->('+'); select undef, undef, undef, 0.2; \$tell->('-'); ok 1; done_testing;\n") } 1 .. 6);
    for my $jobs (1, 3) {
        unlink $ENV{EVENTS};
        mutate(@files, { jobs => $jobs });
        open my $in, '<', $ENV{EVENTS} or die $!;
        my ($now, $most) = (0, 0);
        for my $event (split //, <$in>) { $now += $event eq '+' ? 1 : -1; $most = $now if $now > $most }
        is $most, $jobs, "at most $jobs at the same time";
    }
};

subtest 'a test that fails' => sub {
    my $result = mutate(
        'lib/My.pm' => "package My; use v5.38;\nsub f (\$n) { return \$n + 1 }\n1;\n",
        't/a.t'     => "use Test2::V0; use My; is My::f(1), 2; done_testing;\n",
        't/b.t'     => "use Test2::V0; use My; is My::f(1), 3, 'wrong'; done_testing;\n",
        't/c.t'     => "use Test2::V0; use My; ok My::f(1); done_testing;\n",
        { jobs => 3 },
    );
    is [map { $_->{test}, $_->{reason} } $result->{broken}->@*], ['t/b.t', 'it fails without any mutation'], 'it is left out';
    like $result->{broken}[0]{output}, qr/wrong/, 'with its own output';
    is [map { $_->{status} } $result->{mutants}->@*], ['killed'], 'the others count';
};

like dies { mutate('lib/My.pm' => "1;\n", 't/a.t' => "1;\n", { jobs => 0 }) }, qr/\A0: not a number of jobs$/m, 'a wrong number';

done_testing;

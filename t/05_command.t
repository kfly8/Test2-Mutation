use v5.38;
use Test2::V0;

use Cwd qw(getcwd);
use File::Temp ();
use POSIX ();
use Test2::Mutation;

my $home   = getcwd();
my @inc    = map { m{\A/} ? $_ : "$home/$_" } grep { !ref } @INC;
my $script = "$home/script/test2-mutation";

my sub read_file ($path) { open my $in, '<', $path or die "$path: $!"; return join '', <$in> }

# Returns the output, the errors and the exit status
my sub command ($directory, @arguments) {
    my $temporary = File::Temp->newdir;
    my $pid = fork // die $!;
    if (!$pid) {
        chdir "$home/$directory" or die $!;
        $ENV{PERL5LIB} = join ':', @inc;
        open STDOUT, '>', "$temporary/output" or die $!;
        open STDERR, '>', "$temporary/errors" or die $!;
        exec $^X, $script, @arguments;
    }
    waitpid $pid, 0;
    return read_file("$temporary/output"), read_file("$temporary/errors"), $? >> 8;
}

subtest 'the example of the documentation' => sub {
    my ($output, $errors, $status) = command('eg/price');
    is $errors, '', 'no error';
    is $status, 1, 'a mutant has survived';
    my $pod = read_file($INC{'Test2/Mutation.pm'}) =~ s/^    //gmr;
    like $pod, qr/\n\n\Q$output\E\n/, 'the output is the one of the documentation' or diag $output;
    for my $path ('lib/Price.pm', 't/price.t') {
        my @paragraphs = grep { /discounted/ } split /\n\n+/, read_file("eg/price/$path") =~ s/\n1;\n\z//r;
        like $pod, qr/\n\n\Q$_\E/, $path for @paragraphs;
    }
};

subtest 'options' => sub {
    my ($output, $errors, $status) = command('eg/price', '-v', '-t', 't/price.t', '-I', 'lib', './lib/Price.pm');
    is scalar(() = $output =~ /^lib.*killed$/mg), 4, '-v shows the ones that are killed';

    is [(command('eg/price/lib', '-I', '.', '-t', '../t/price.t', './Price.pm'))[1, 2]], ['', 1], 'a module in the current directory';

    is [(command('eg/price', '--version'))[0, 2]], ["test2-mutation $Test2::Mutation::VERSION\n", 0], '--version';
    is [command('eg/price', 'lib/None.pm')], ['', "test2-mutation: lib/None.pm: no such file\n", 2], 'a file that does not exist';
    is [command('docs')], ['', "test2-mutation: No module to change\n", 2], 'no module';
};

# A signal of the terminal gets to all the processes, but one of "kill" only to the command
subtest 'when it is told to stop' => sub {
    my sub write_file ($path, $content) { open my $out, '>', $path or die "$path: $!"; print $out $content; close $out or die $! }

    my sub wait_until ($seconds, $is_done) { for (1 .. 20 * $seconds) { return 1 if $is_done->(); select undef, undef, undef, 0.05 } return 0 }

    my %when = (
        'without a mutation'              => ['1'],
        'in a mutant'                     => ['!My::f(1)'],
        'without a mutation, and ignored' => ['1', q($SIG{TERM} = 'IGNORE';)],
        'in a mutant, and ignored'        => ['!My::f(1)', q($SIG{TERM} = 'IGNORE';)],
        'in a mutant, and blocked'        => ['!My::f(1)', q(use POSIX (); POSIX::sigprocmask(POSIX::SIG_BLOCK, POSIX::SigSet->new(POSIX::SIGTERM));)],
        'in two tests'                    => ['!My::f(1)', undef, '-j2'],
    );
    for my $when (sort keys %when) {
        my ($is_waiting, $before, @options) = $when{$when}->@*;
        my @tests = @options ? qw(my your) : 'my';
        for my $signal ($before ? 'TERM' : qw(INT TERM HUP)) {
            my $project = File::Temp->newdir;
            mkdir "$project/$_" or die $! for qw(lib t tmp);
            write_file("$project/lib/My.pm", "package My; use v5.38;\nsub f (\$n) { return \$n >= 1 }\n1;\n");
            write_file("$project/t/$_.t", <<~PERL) for @tests;
                use Test2::V0;
                use My;
                @{[$before // '']}
                if ($is_waiting) {
                    open my \$out, '>', "new-\$\$" or die;
                    print \$out join ' ', \$\$, getppid;
                    close \$out;
                    rename "new-\$\$", 'processes-$_';
                    sleep 30;
                }
                ok 1;
                done_testing;
                PERL

            my $pid = fork // die $!;
            if (!$pid) {
                chdir $project or die $!;
                $ENV{PERL5LIB} = join ':', @inc;
                $ENV{TMPDIR}   = "$project/tmp";
                $SIG{$signal}  = 'DEFAULT';
                open STDOUT, '>', "$project/output" or die $!;
                open STDERR, '>&', \*STDOUT or die $!;
                exec $^X, $script, @options;
            }
            wait_until(20, sub { !grep { !-e "$project/processes-$_" } @tests }) or diag read_file("$project/output");
            kill $signal => $pid;
            # The test would take 30 seconds, and a mutant 5
            my $status;
            wait_until(4.5, sub { waitpid($pid, POSIX::WNOHANG) && defined($status = $?) }) or kill KILL => $pid;
            is $status && $status & 127, { INT => 2, TERM => 15, HUP => 1 }->{$signal}, "SIG$signal $when: it ends by the signal";

            my @processes = grep { $_ != $$ } map { split / /, read_file("$project/processes-$_") } @tests;
            ok wait_until(0.5, sub { !kill 0 => @processes }), 'and so does each test' or kill KILL => @processes;
            is [glob "$project/tmp/*"], [], 'no file is left';
        }
    }
};

done_testing;

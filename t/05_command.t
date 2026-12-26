use v5.38;
use Test2::V0;

use Cwd qw(getcwd);
use File::Temp ();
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

done_testing;

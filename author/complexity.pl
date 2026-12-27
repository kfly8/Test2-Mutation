#!/usr/bin/env perl
# complexity.pl: fails when a function is more complex than cccc.toml allows. Needs https://github.com/moznion/cccc
#
# A comment in the line before a function allows more for it. It has the most that is allowed, and the reason:
#
#     # complexity: 26, all the cases are easier to compare in one place
#     /* complexity: 26, the same in C */
#
# An exception that is not needed any more fails, too. On GitHub Actions, the summary gets the most complex functions.
use v5.36;
use File::Basename qw(basename);
use File::Temp ();
use JSON::PP ();

# The lines that a command prints. cccc ends with 1 when a function has too much, and "git grep" when it finds nothing.
sub lines_of (@command) {
    open my $out, '-|', @command or die "$command[0]: $!\n";
    my @lines = <$out>;
    close $out;
    die "$command[0] fails\n" if $? & 127 || $? >> 8 > 1;
    return @lines;
}

# cccc knows a file by its extension, which a command does not have, and it does not know XS
my $directory = File::Temp->newdir;
my %original;
for my $path (glob('script/*'), grep { -e } map { s/\n//r } lines_of(qw(git -c core.quotePath=false ls-files --cached --others --exclude-standard *.xs))) {
    my $is_xs = $path =~ /\.xs\z/;
    my $copy  = sprintf '%s/%d-%s%s', $directory, scalar(%original), basename($path), $is_xs ? '.c' : '.pl';
    write_file($copy, $is_xs ? c_of($path) : read_file($path));
    $original{$copy} = $path;
}

my @paths = ('.', sort keys %original);

sub read_file ($path) {
    open my $in, '<:raw', $path or die "$path: $!\n";
    local $/;
    return scalar <$in>;
}

sub write_file ($path, $content) {
    open my $out, '>:raw', $path or die "$path: $!\n";
    print $out $content;
    close $out or die "$path: $!\n";
    return;
}

# The C code of an .xs file, with everything on the same line as there
sub c_of ($path) {
    # The macros for threads have no comma after them, or are no expression
    my $xs = read_file($path) =~ s/\b([ap]THX)(_?)\b/$2 ? ' ' x 5 : $1 eq 'pTHX' ? 'void' : ' ' x 4/ger;
    my ($c, $functions) = split /^(?=MODULE\s*=)/m, $xs, 2;
    return $c if !defined $functions;
    $functions =~ s/[ \t\r]+$//mg;
    $functions =~ s{^=[a-zA-Z].*?(?:^=cut\b.*?$|\z)}{$& =~ s/.+//gr}gmse;
    return join '', $c, map { function_of($path, $_) } split /(?<=\n)\n(?=\S)/, $functions;
}

# After MODULE a function ends at the empty line before the next one, and has parts with a name instead of braces.
# Such a line is missing in the text, so there is one for the brace.
sub function_of ($path, $text) {
    my $empty = sub ($lines) { $lines =~ s/.+//gr };
    # Comments, and lines such as PROTOTYPES: DISABLE
    $text =~ s{\A(?:(?:(?:\#|/\*|MODULE\s*=|(?!BOOT:)[A-Z_]+:).*)?\n)+}{$empty->($&)}e;
    return "$text\n" if $text !~ /\S/;

    $text =~ s/\A(\n*)BOOT:/$1void BOOT() {/
        or $text =~ s/\A(\n*(?:\S.*\n)?(?=\S).*\w[ \t]*\(.*\))\n/$1 {\n/
        or die "$path: this is no function that this script can read:\n$text";
    state $code   = qr/PREINIT|INIT|CODE|PPCODE|POSTCALL|CLEANUP/;
    state $others = qr/INPUT|OUTPUT|ALIAS|ATTRS|C_ARGS|CASE|INTERFACE|INTERFACE_MACRO|OVERLOAD|PROTOTYPE|SCOPE/;
    $text =~ s{^[ \t]*(?:$others):.*?(?=^[ \t]*(?:$code|$others):|\z)}{$empty->($&)}gmse;
    return $text =~ s/^[ \t]*(?:$code):[ \t]*$//mgr . "}\n";
}

if (my $summary = $ENV{GITHUB_STEP_SUMMARY}) {
    my $table = join '', lines_of(qw(cccc --top-cognitive 10 --format table), @paths);
    $table =~ s/\Q$_\E/$original{$_}/g for keys %original;
    open my $out, '>>', $summary or die "$summary: $!\n";
    print $out "```\n$table```\n";
    close $out or die "$summary: $!\n";
}

my (%exception, @problems);
for (lines_of(qw(git -c core.quotePath=false grep --untracked -nE), '^[[:space:]]*(#|/\*) complexity:', '--', ':!*.md')) {
    my ($path, $line, $text) = /\A(.+?):(\d+):(.*)/ or next;
    my ($most, $reason) = $text =~ s{\s*\*/\s*\z}{}r =~ /complexity:\s*(\d+),\s*(\S.*)/;
    if   (defined $reason) { $exception{$path}{ $line + 1 } = { most => $most, reason => $reason } }
    else           { push @problems, "$path:$line: an exception needs a number and a reason, like \"complexity: 26, because\"" }
}

# Paths stay as bytes, as they are everywhere else here
my $report = JSON::PP->new->decode(join '', lines_of('cccc', '--violations', @paths));
for my $file ($report->{files}->@*) {
    my $path = $original{ $file->{path} } // $file->{path} =~ s{\A\./}{}r;
    for my $function ($file->{functions}->@*) {
        my $has       = "$path:$function->{line}: $function->{name} has a cognitive complexity of $function->{cognitive}";
        my $exception = $exception{$path}{ $function->{line} };
        $exception->{is_used} = 1 if $exception;
        if    (!$exception)                                   { push @problems, "$has, which is more than cccc.toml allows" }
        elsif ($function->{cognitive} > $exception->{most})   { push @problems, "$has, which is more than the $exception->{most} of its exception" }
        else                                                  { say "$has, and $exception->{most} are allowed: $exception->{reason}" }
    }
}
for my $path (sort keys %exception) {
    push @problems, map { $path . ':' . ($_ - 1) . ': this exception is not needed' }
        grep { !$exception{$path}{$_}{is_used} } sort { $a <=> $b } keys $exception{$path}->%*;
}

say for @problems;
exit !!@problems;

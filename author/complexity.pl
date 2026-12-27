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
use File::Temp ();
use JSON::PP qw(decode_json);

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
for my $path (glob('script/*'), map { s/\n//r } lines_of(qw(git ls-files --cached --others --exclude-standard *.xs))) {
    my $is_xs = $path =~ /\.xs\z/;
    my $copy  = "$directory/" . ($path =~ s{/}{-}gr) . ($is_xs ? '.c' : '.pl');
    write_file($copy, $is_xs ? c_of(read_file($path)) : read_file($path));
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
sub c_of ($xs) {
    # The macros for threads have no comma after them, or are no expression
    $xs =~ s/\b([ap]THX)(_?)\b/$2 ? ' ' x 5 : $1 eq 'pTHX' ? 'void' : ' ' x 4/ge;
    my ($c, $functions) = split /^(?=MODULE\s*=)/m, $xs, 2;
    return $c if !defined $functions;

    # After MODULE a function ends at the empty line before the next one, and has parts with a name instead of braces
    my @paragraphs = split /(\n\n+(?=\S))/, $functions;
    for (@paragraphs) {
        next if !/\S/;
        if (!s/\A(\S.*\n\w+\(.*\))[ \t]*\n/$1 {\n/) { s/.+//g; next }
        s{^[ \t]*OUTPUT:.*}{$& =~ s/.+//gr}mse;
        s/^[ \t]*(?:PREINIT|INIT|CODE|PPCODE|CLEANUP):[ \t]*$//mg;
        s/\n*\z/}$&/;
    }
    return join '', $c, @paragraphs, "\n";
}

if (my $summary = $ENV{GITHUB_STEP_SUMMARY}) {
    my $table = join '', lines_of(qw(cccc --top-cognitive 10 --format table), @paths);
    $table =~ s/\Q$_\E/$original{$_}/g for keys %original;
    open my $out, '>>', $summary or die "$summary: $!\n";
    print $out "```\n$table```\n";
    close $out or die "$summary: $!\n";
}

my (%exception, @problems);
for (lines_of(qw(git grep --untracked -nE), '^[[:space:]]*(#|/\*) complexity:', '--', ':!*.md')) {
    my ($path, $line, $text) = /\A(.+?):(\d+):(.*)/ or next;
    my ($most, $reason) = $text =~ s{\s*\*/\s*\z}{}r =~ /complexity:\s*(\d+),\s*(\S.*)/;
    if   (defined $reason) { $exception{$path}{ $line + 1 } = { most => $most, reason => $reason } }
    else           { push @problems, "$path:$line: an exception needs a number and a reason, like \"complexity: 26, because\"" }
}

my $report = decode_json(join '', lines_of('cccc', '--violations', @paths));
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

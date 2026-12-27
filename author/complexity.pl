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
use File::Copy qw(copy);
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

# cccc knows a file by its extension, which a command does not have
my $directory = File::Temp->newdir;
my %original;
for my $script (glob 'script/*') {
    my $copy = "$directory/" . basename($script) . '.pl';
    copy($script, $copy) or die "$script: $!\n";
    $original{$copy} = $script;
}

my @paths = ('.', sort keys %original);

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

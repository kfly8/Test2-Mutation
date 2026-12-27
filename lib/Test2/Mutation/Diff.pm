package Test2::Mutation::Diff;
use v5.38;

use Exporter qw(import);

our @EXPORT_OK = qw(changed_lines);

# The lines that a unified diff adds or changes: { path => { number => content } } with the paths of the diff.
# What is not understood is an error, as it would look like a change without mutants.
sub changed_lines ($diff) {
    my %changed;
    my ($path, $number);
    my ($old_left, $new_left) = (0, 0);
    die "not a unified diff\n" if $diff =~ /\S/ && $diff !~ /^(?:diff |\+\+\+ )/m;
    for my $line (split /\n/, $diff) {
        if ($old_left || $new_left) {
            my $kind = $line =~ s/\A([-+\\ ])// ? $1 : ' ';    # some programs remove the space of an empty line
            next if $kind eq '\\';                             # No newline at end of file
            $changed{$path}{$number} = $line if $kind eq '+' && defined $path;
            if ($kind ne '+') { $old_left-- }
            if ($kind ne '-') { $new_left--; $number++ }
            die "the diff has a hunk with too many lines\n" if $old_left < 0 || $new_left < 0;
        }
        elsif ($line =~ /\A\+\+\+ (.*)/) {
            $path = _path_of($1);
        }
        elsif ($line =~ /\A@@ -[0-9]+(?:,([0-9]+))? \+([0-9]+)(?:,([0-9]+))? @@/) {
            ($old_left, $number, $new_left) = ($1 // 1, $2, $3 // 1);
        }
        elsif ($line =~ /\A@@@/) {
            die "the diff of a merge has several old versions, and cannot be used\n";
        }
    }
    die "the diff ends in the middle of a hunk\n" if $old_left || $new_left;
    return \%changed;
}

# What follows "+++ ". Nothing for a file that is gone.
sub _path_of ($name) {
    $name =~ s/\r\z//;
    if ($name =~ /\A"(.*)"/) {
        state %character = (a => "\a", b => "\b", f => "\f", n => "\n", r => "\r", t => "\t", v => "\x0b");
        $name = $1 =~ s/\\([0-7]{3}|.)/length $1 == 3 ? chr oct $1 : $character{$1} \/\/ $1/ger;
    }
    else {
        $name =~ s/\t.*//;    # the time of the file
    }
    return $name eq '/dev/null' ? undef : $name;
}

1;

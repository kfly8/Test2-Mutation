package Test2::Mutation::Diff;
use v5.38;

use Exporter qw(import);

our @EXPORT_OK = qw(read_diff);

# The files of a unified diff, with the lines that it adds or changes:
# { paths => [what the file may be called, the first one that exists], lines => { number => content } }.
# What is not understood is an error, as it would look like a change without mutants.
sub read_diff ($diff) {
    my (@files, $old_path, $number);
    my $file;    # between its "+++" and the next file, where each other line with a "+" belongs to a hunk
    my ($old_left, $new_left) = (0, 0);
    die "not a unified diff\n" if $diff =~ /\S/ && $diff !~ /^(?:diff --git |\+\+\+ )/m;
    for my $line (split /\n/, $diff =~ s/\n\z//r, -1) {
        if ($old_left || $new_left) {
            $line = ' ' if $line =~ /\A\r?\z/;    # some programs remove the space of an empty line
            my $kind = $line =~ s/\A([-+\\ ])// ? $1 : die "not a unified diff: $line\n";
            next if $kind eq '\\';                # No newline at end of file
            $file->{lines}{$number} = $line if $kind eq '+';
            if ($kind ne '+') { $old_left-- }
            if ($kind ne '-') { $new_left--; $number++ }
            die "the diff has a hunk with too many lines\n" if $old_left < 0 || $new_left < 0;
        }
        elsif ($line =~ /\A--- (.*)/) {
            ($old_path, $file) = _path_of($1);
        }
        elsif ($line =~ /\A\+\+\+ (.*)/) {
            push @files, $file = { paths => [_candidates($old_path, _path_of($1))], lines => {} };
        }
        elsif ($file && $line =~ /\A@@ -[0-9]+(?:,([0-9]+))? \+([0-9]+)(?:,([0-9]+))? @@/ && ($2 || !($3 // 1))) {
            ($old_left, $number, $new_left) = ($1 // 1, $2, $3 // 1);
            $file->{has_hunk} = 1;
        }
        elsif ($line =~ /\A@@@/) {
            die "the diff of a merge has several old versions, and cannot be used\n";
        }
        elsif ($line =~ /\A@@/ || $file && $line =~ /\A\+/) {
            die "not a unified diff: $line\n";
        }
        # After "-- " there may be the message of the next commit
        elsif ($line =~ /\A(?:diff |-- \z)/) {
            ($old_path, $file) = ();
        }
    }
    die "the diff ends in the middle of a hunk\n" if $old_left || $new_left;
    die "the diff has a file without a hunk\n"    if grep { !delete $_->{has_hunk} } @files;
    return [grep { $_->{lines}->%* } @files];
}

# What follows "+++ ". It is undef for a file that is gone.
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

# git writes a/lib/Price.pm and b/lib/Price.pm, or other letters, and "diff -r" two directories. When both are the same,
# there is nothing in front of the path: eg/lib/Price.pm is not lib/Price.pm.
sub _candidates ($old, $new) {
    return if !defined $new;
    my ($first, $rest) = $new =~ m{\A([^/]+)/(.+)}s;
    return $new if !defined $rest || defined $old && $old eq $new;
    my $is_prefix = $first =~ /\A[abciow]\z/ || defined $old && $old =~ m{\A[^/]+/\Q$rest\E\z};
    return $new, $is_prefix ? $rest : ();
}

1;

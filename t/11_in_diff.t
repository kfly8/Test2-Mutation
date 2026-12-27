# Only the lines of a diff
use v5.38;
use Test2::V0;

use lib 't/lib';
use Project qw(mutate statuses);
use Test2::Mutation::Diff qw(changed_lines);

my $module = <<'PERL';
package My; use v5.38;
sub first ($n) { return $n + 1 }
sub second ($n) {
    return $n > 5;
}
sub third ($n) { return $n - 1 }
1;
PERL
my $test  = "use v5.38; use Test2::V0; use My; is My::first(1), 2; ok My::second(6); is My::third(3), 2; done_testing;\n";
my @files = ('lib/My.pm' => $module, 't/my.t' => $test);
my $diff  = <<'DIFF';
diff --git a/lib/My.pm b/lib/My.pm
index 4e1c0f7..d1f3a55 100644
--- a/lib/My.pm
+++ b/lib/My.pm
@@ -1,7 +1,7 @@
 package My; use v5.38;
 sub first ($n) { return $n + 1 }
 sub second ($n) {
-    return $n > 4;
+    return $n > 5;
 }
 sub third ($n) { return $n - 1 }
 1;
DIFF

subtest 'the lines of a diff' => sub {
    is changed_lines(''), {}, 'nothing has changed';
    is changed_lines($diff), { 'b/lib/My.pm' => { 4 => '    return $n > 5;' } }, 'a changed line';
    is changed_lines(<<'DIFF'), { 'b/lib/A.pm' => { 2 => '-- two', 3 => '', 11 => '++ eleven' }, 'b/lib/New.pm' => { 1 => 'one' } }, 'several hunks and files';
diff --git a/lib/A.pm b/lib/A.pm
--- a/lib/A.pm
+++ b/lib/A.pm
@@ -1,2 +1,4 @@ sub a {
 one
+-- two
+
 three
@@ -9,3 +11 @@
--- a/lib/B.pm
-ten
-eleven
+++ eleven
\ No newline at end of file
diff --git a/lib/Gone.pm b/lib/Gone.pm
deleted file mode 100644
--- a/lib/Gone.pm
+++ /dev/null
@@ -1 +0,0 @@
-one
diff --git a/lib/New.pm b/lib/New.pm
new file mode 100644
--- /dev/null
+++ b/lib/New.pm
@@ -0,0 +1 @@
+one
diff --git a/logo.png b/logo.png
Binary files a/logo.png and b/logo.png differ
DIFF
    is changed_lines("--- old/A.pm\t2026-01-01 00:00:00\n+++ new/A.pm\t2026-01-02 00:00:00\n\@\@ -1,2 +1,3 \@\@\n one\n\n+three\n"),
        { 'new/A.pm' => { 3 => 'three' } }, 'the times of diff -u, and an empty line without its space';
    is changed_lines(qq{+++ "b/lib/\\303\\251\\t\\"\\\\.pm"\n\@\@ -0,0 +1 \@\@\n+one\n}), { qq{b/lib/\xc3\xa9\t"\\.pm} => { 1 => 'one' } }, 'a quoted path';

    like dies { changed_lines("lib/My.pm\n") }, qr/^not a unified diff$/, 'a list of files';
    like dies { changed_lines($diff =~ s/ 1;\n\z//r) }, qr/^the diff ends in the middle of a hunk$/, 'only a part of it';
    like dies { changed_lines("diff --cc lib/A.pm\n--- a/lib/A.pm\n+++ b/lib/A.pm\n\@\@\@ -1,1 -1,1 +1,1 \@\@\@\n++one\n") }, qr/^the diff of a merge /, 'a merge';
};

subtest 'only these are changed' => sub {
    is statuses(mutate(@files)), ['2:27 + -> - killed', '4:14 > -> >= survived', '4:14 > -> <= killed', '6:27 - -> + killed'], 'without a diff';
    for my $jobs (1, 2) {
        is statuses(mutate(@files, { in_diff => $diff, jobs => $jobs })), ['4:14 > -> >= survived', '4:14 > -> <= killed'], "with one, and jobs => $jobs";
    }
    is statuses(mutate(@files, { in_diff => $diff, exact => 1 })), ['4:14 > -> >= survived', '4:14 > -> <= killed'], 'exact';
    is statuses(mutate(@files, { in_diff => $diff =~ s{b/lib}{lib}r })), ['4:14 > -> >= survived', '4:14 > -> <= killed'], 'a path without a prefix';
};

subtest 'the files of a diff' => sub {
    my @others = (@files, 'lib/Other.pm' => "package Other; use v5.38;\nsub f (\$n) { return \$n + 1 }\n1;\n");
    is mutate(@others)->{unused}, ['lib/Other.pm'], 'without a diff, all of them count';
    is mutate(@others, { in_diff => $diff })->{unused}, [], 'with one, the others do not';
    is mutate(@others, { in_diff => "+++ b/lib/Other.pm\n\@\@ -1,0 +2 \@\@\n+sub f (\$n) { return \$n + 1 }\n" }), hash { field unused => ['lib/Other.pm']; field mutants => []; etc },
        'a changed file that no test loads';

    my %nothing = (mutants => [], broken => [], unused => []);
    is mutate(@files, { in_diff => '' }), \%nothing, 'an empty diff';
    is mutate(@files, { in_diff => $diff =~ s{lib/My}{eg/My}gr }), \%nothing, 'other files';
    is mutate(@files, { in_diff => $diff, files => ['lib/My.pm'] })->{mutants}, [D, D], 'a file that is also given';
    is mutate(@others, { in_diff => $diff, files => ['lib/Other.pm'] }), \%nothing, 'another one is given';

    like dies { mutate(@files, { in_diff => $diff =~ s/^\+    return \$n > 5;$/+    return \$n > 6;/mr }) },
        qr{^lib/My\.pm:4: the diff has another line here}, 'the diff of another version';
    my $windows = $module =~ s/\n/\r\n/gr;
    is scalar mutate('lib/My.pm' => $windows, 't/my.t' => $test, { in_diff => $diff })->{mutants}->@*, 2, 'lines that end as on Windows';
};

done_testing;

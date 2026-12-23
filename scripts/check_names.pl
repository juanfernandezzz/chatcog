# Fails if the former name of this project is anywhere in the repository: files (also in UTF-16), file names, commit
# messages, branches, tags, and the title and body of the pull request. It is written backwards so that this file passes.
use strict;
use warnings;

my ($first, $second) = map { scalar reverse } qw(tahc licnuoc);
my $old = qr/$first[^a-z]{0,6}$second/i;
sub found { my ($t) = @_; $t =~ tr/\0//d; return $t =~ $old }

my $name = $first . $second;
for my $t ($name, uc $name, "$first-$second", "$first $second", "$first%20$second", join("\0", split //, $name)) {
    die "the check itself does not work\n" unless found("a $t b");
}
die "the check itself does not work\n" if found("$first cog $second");

my @bad;
for my $f (split /\0/, `git ls-files -z`) {
    push @bad, "file=${f}::the file name" if found($f);
    open my $h, '<:raw', $f or next;
    my $text = do { local $/; <$h> } // '';
    next unless found($text);
    my $line = 0;
    for (split /\n/, $text) { $line++; if (found($_)) { push @bad, "file=$f,line=${line}::the text"; last } }
    push @bad, "file=${f}::the text" unless $bad[-1] && $bad[-1] =~ /^file=\Q$f\E,line/;
}
push @bad, "::commit $_" for map { /^(\w+)/ } grep { found($_) } split /\x01/, `git log --all --format=%h%x20%B%x01`;
push @bad, "::a branch or a tag" if found(scalar `git for-each-ref --format="%(refname)"`);
for (qw(PR_TITLE PR_BODY PR_BRANCH)) { push @bad, "::$_" if found($ENV{$_} // '') }

print "::error $_ has the former name\n" for @bad;
print scalar(@bad), " places with the former name\n";
exit(@bad ? 1 : 0);

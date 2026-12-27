use strict;
use warnings;
use File::Basename qw(basename);
my ($mode, $path) = @ARGV;
my $dir = '.git/jisu-home';
sub read_all {
    my ($file) = @_;
    open my $fh, '<', $file or die "$file: $!";
    local $/;
    return <$fh> // '';
}
local $/;
my $input = <STDIN> // '';
if ($path eq '.gitignore') {
    my $rules = "\n" . read_all("$dir/rules");
    $input =~ s/\Q$rules\E//g;
    print $input;
    print $rules if $mode eq 'smudge';
} elsif ($path =~ m{\A(?:\.claude/settings\.json|\.codex/config\.toml|\.gitconfig)\z}) {
    if ($mode eq 'clean') {
        # Keep the existing index blob, even when new private keys appear.
        exec 'git', 'cat-file', 'blob', ":$path";
        die "git cat-file: $!";
    }
    my $copy = "$dir/" . basename($path);
    print -f $copy ? read_all($copy) : $input;
} else {
    die "Unexpected local filter path";
}

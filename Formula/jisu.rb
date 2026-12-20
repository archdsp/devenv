class Jisu < Formula
  desc "Terminal setup, diagnostics and maintenance for developers"
  homepage "https://archdsp.github.io/devenv/"
  url "https://github.com/archdsp/devenv/releases/download/v0.10.0/devenv-0.10.0.tar"
  sha256 "0a629c32dbe3d16e3e6f01a6701a33e2a00c70e6e31793a868682b9ac519e10b"

  depends_on "bat"
  depends_on "fzf"
  depends_on "git"
  depends_on "gnupg"
  depends_on "starship"
  conflicts_with "archdsp-devenv", because: "both install devenv"

  def install
    libexec.install Dir["*", ".emacs", ".emacs.d"]
    if (libexec/"jisu.1").exist?
      man1.install libexec/"jisu.1"
      bash_completion.install_symlink libexec/"scripts/jisu.bash" => "jisu"
      bash_completion.install_symlink libexec/"scripts/jisu.bash" => "jgit"
      zsh_completion.install_symlink libexec/"scripts/_jisu"
    end
    (libexec/"bin").children.each { |exe| bin.write_exec_script exe }
  end

  test do
    assert_equal "jisu #{version}", shell_output("#{bin}/jisu version").strip
    system bin/"jisu-status"
  end
end

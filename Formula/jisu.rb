class Jisu < Formula
  desc "Terminal setup, diagnostics and maintenance for developers"
  homepage "https://archdsp.github.io/devenv/"
  url "https://github.com/archdsp/devenv/releases/download/v0.19.2/devenv-0.19.2.tar"
  sha256 "89eb7ec6a02e007103db3103078398c04f9feb80f5e4c3ba2a330df1a2588550"

  depends_on "bat"
  depends_on "fzf"
  depends_on "git"
  depends_on "gnupg"
  depends_on "node"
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

  def caveats
    return if ENV["JISU_ART"] == "0" || !File.file?(libexec/"scripts/squirtle.sh")

    Utils.safe_popen_read("/bin/bash", libexec/"scripts/squirtle.sh", "brew")
  end

  test do
    assert_equal "jisu #{version}", shell_output("#{bin}/jisu version").strip
    system bin/"jisu-status"
  end
end

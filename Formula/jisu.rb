class Jisu < Formula
  desc "Terminal setup, diagnostics and maintenance for developers"
  homepage "https://archdsp.github.io/devenv/"
  url "https://github.com/archdsp/devenv/releases/download/v0.9.0/devenv-0.9.0.tar"
  sha256 "f6d533d65cbc2ab94805cbf81c43e41c949b40a2aa3110840b77580e6b695cd2"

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
      zsh_completion.install_symlink libexec/"scripts/_jisu"
    end
    (libexec/"bin").children.each { |exe| bin.write_exec_script exe }
  end

  test do
    assert_equal "jisu #{version}", shell_output("#{bin}/jisu version").strip
    system bin/"jisu-status"
  end
end

class Jisu < Formula
  desc "Terminal setup, diagnostics and maintenance for developers"
  homepage "https://archdsp.github.io/devenv/"
  url "https://github.com/archdsp/devenv/releases/download/v0.8.0/devenv-0.8.0.tar"
  sha256 "984e4da53eafe4c2a7d09dc477f9adf7a50bc017a0ece07f113dfd7bfa814d50"

  depends_on "bat"
  depends_on "fzf"
  depends_on "git"
  depends_on "gnupg"
  depends_on "starship"
  conflicts_with "archdsp-devenv", because: "both install devenv"

  def install
    libexec.install Dir["*", ".emacs", ".emacs.d"]
    (libexec/"bin").children.each { |exe| bin.write_exec_script exe }
  end

  test do
    assert_equal "jisu #{version}", shell_output("#{bin}/jisu version").strip
    system bin/"jisu-status"
  end
end

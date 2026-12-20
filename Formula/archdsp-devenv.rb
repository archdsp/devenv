class ArchdspDevenv < Formula
  desc "Interactive terminal and editor setup for macOS and Ubuntu"
  homepage "https://github.com/archdsp/devenv"
  url "https://github.com/archdsp/devenv/releases/download/v0.1.0/devenv-0.1.0.tar"
  sha256 "98ae00adbfc55d1deb1e6736f65af09d1df357ec10516fa500dd4f0ad427ed04"
  revision 1

  depends_on "git"

  def install
    libexec.install Dir["*", ".emacs", ".emacs.d"]
    bin.write_exec_script libexec/"bin/devenv"
  end

  test do
    assert_equal "devenv #{version}", shell_output("#{bin}/devenv version").strip
    system bin/"devenv", "doctor"
  end
end

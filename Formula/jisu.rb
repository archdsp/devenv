class Jisu < Formula
  desc "Terminal setup, diagnostics and maintenance for developers"
  homepage "https://archdsp.github.io/devenv/"
  url "https://github.com/archdsp/devenv/releases/download/v0.2.1/devenv-0.2.1.tar"
  sha256 "c668d171295e827098a9c54b796c636da71cfb89be54cab6369f0cf718f87dc6"

  depends_on "bat"
  depends_on "git"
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

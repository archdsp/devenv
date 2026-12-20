class Jisu < Formula
  desc "Terminal setup, diagnostics and maintenance for developers"
  homepage "https://archdsp.github.io/devenv/"
  url "https://github.com/archdsp/devenv/releases/download/v0.2.2/devenv-0.2.2.tar"
  sha256 "2637644a3286a6011dc99efd77a70d43962e4562a8756990f8c325af76da3212"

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

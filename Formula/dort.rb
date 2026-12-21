require "json"
require "open3"

class Dort < Formula
  desc "Experimental, TUI-first local dotfile manager with guarded recovery"
  homepage "https://github.com/katesongsy/dort"
  version "0.7.0"
  license "MIT"

  on_macos do
    depends_on macos: :sequoia

    on_arm do
      url "https://github.com/katesongsy/dort/releases/download/v0.7.0/dort-v0.7.0-aarch64-apple-darwin.tar.gz"
      sha256 "a58fc77b19fdcda10757cba43b1352ca9f51e6c06fd1241378dd39ba567a7458"
    end
    on_intel do
      url "https://github.com/katesongsy/dort/releases/download/v0.7.0/dort-v0.7.0-x86_64-apple-darwin.tar.gz"
      sha256 "b7b9e021abf66fee25d270328d237702e01dcacd0e8422c642c7387fd24f9345"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/katesongsy/dort/releases/download/v0.7.0/dort-v0.7.0-aarch64-unknown-linux-gnu.tar.gz"
      sha256 "c531baea65822b5159817238f1704a2c6f474acbf4fbe708a9e56357c8ccf26c"
    end
    on_intel do
      url "https://github.com/katesongsy/dort/releases/download/v0.7.0/dort-v0.7.0-x86_64-unknown-linux-gnu.tar.gz"
      sha256 "b26ffd105215867e867b7c27319c5460c4c766ece7dac3e2d84ddeefc9c0ca66"
    end
  end

  # These upstream binaries support Ubuntu, not arbitrary Linux distributions.
  def self.supported_ubuntu?(release)
    fields = release.each_line.filter_map do |line|
      match = /\A(ID|VERSION_ID)=(?:"([^"]*)"|'([^']*)'|([^\s]+))\s*\z/.match(line)
      [match[1], match[2] || match[3] || match[4]] if match
    end.to_h
    version = /\A(\d+)\.(\d+)\z/.match(fields.fetch("VERSION_ID", ""))
    return false if fields["ID"] != "ubuntu"
    return false unless version

    major, minor = version.captures.map(&:to_i)
    major > 24 || (major == 24 && minor >= 4)
  end

  def install
    if OS.linux?
      release = Pathname.new("/etc/os-release")
      supported = release.file? && self.class.supported_ubuntu?(release.read)
      odie "Dort's prebuilt Linux binaries require Ubuntu 24.04 or newer (glibc 2.39+)." unless supported
    end

    bin.install "dort"
    doc.install "LICENSE", "THIRD-PARTY-NOTICES.txt", "RUST-COPYRIGHT.html"
    pkgshare.install "BUILD-INFO.json"
  end

  test do
    home = testpath/"isolated-home"
    home.mkpath
    environment = {
      "HOME"            => home.to_s,
      "XDG_CONFIG_HOME" => (home/"config").to_s,
      "XDG_STATE_HOME"  => (home/"state").to_s,
    }
    output, error, status = Open3.capture3(environment, (bin/"dort").to_s, "--version", chdir: home.to_s)
    assert_predicate status, :success?
    assert_equal "dort #{version}\n", output
    assert_empty error
    assert_empty home.children
    assert_equal version.to_s, JSON.parse((pkgshare/"BUILD-INFO.json").read).fetch("version")
    assert_path_exists doc/"LICENSE"
    assert_path_exists doc/"THIRD-PARTY-NOTICES.txt"
    assert_path_exists doc/"RUST-COPYRIGHT.html"
  end
end

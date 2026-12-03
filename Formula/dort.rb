require "json"
require "open3"

class Dort < Formula
  desc "Experimental, TUI-first local dotfile manager with guarded recovery"
  homepage "https://github.com/katesongsy/dort"
  version "0.6.0"
  license "MIT"

  on_macos do
    depends_on macos: :sequoia

    on_arm do
      url "https://github.com/katesongsy/dort/releases/download/v0.6.0/dort-v0.6.0-aarch64-apple-darwin.tar.gz"
      sha256 "082f53907491ab0bb56504b1a2226b8a18744287c047ee8f85b1ba7b345f107d"
    end
    on_intel do
      url "https://github.com/katesongsy/dort/releases/download/v0.6.0/dort-v0.6.0-x86_64-apple-darwin.tar.gz"
      sha256 "670bf9b983529c564124518faac4c94ba96d906215f9ece2cc8ed97fc6ec818a"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/katesongsy/dort/releases/download/v0.6.0/dort-v0.6.0-aarch64-unknown-linux-gnu.tar.gz"
      sha256 "fa7e9eab5e64642136b0084e8747c5ef21d7fb3aa9c787007058ff8e42a2007a"
    end
    on_intel do
      url "https://github.com/katesongsy/dort/releases/download/v0.6.0/dort-v0.6.0-x86_64-unknown-linux-gnu.tar.gz"
      sha256 "fdcbbb63f917166ac286f3cccb2cc5300d55d02187ee1ca95d3d41984d024029"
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

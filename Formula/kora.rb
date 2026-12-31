class Kora < Formula
  desc "Self-hosted orchestration for coding agents"
  homepage "https://github.com/realkarych/kora"
  version "0.2.0"
  license "Apache-2.0"

  on_macos do
    on_arm do
      url "https://github.com/realkarych/kora/releases/download/v0.2.0/kora-0.2.0-darwin-arm64.tar.gz", using: :nounzip
      sha256 "7b3aa96462fa0228dcb3b3c00ae149cb66a2fde18fd6ffe23241e4c2bb9edba9"
    end
    on_intel do
      url "https://github.com/realkarych/kora/releases/download/v0.2.0/kora-0.2.0-darwin-amd64.tar.gz", using: :nounzip
      sha256 "9612563c2278222ed9c1dc5ff6d7949487cae06fc448c642e6f3b2c70f963dc3"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/realkarych/kora/releases/download/v0.2.0/kora-0.2.0-linux-arm64.tar.gz", using: :nounzip
      sha256 "78df4419d9e0bcd2040fcf4c6dab97d8bd2f2620a337b3a84c8f75dbd29d7272"
    end
    on_intel do
      url "https://github.com/realkarych/kora/releases/download/v0.2.0/kora-0.2.0-linux-amd64.tar.gz", using: :nounzip
      sha256 "f881ecd14949cf0c0ee8930fd8f528bfed8abbd2b86ef01abab1ba356f451fac"
    end
  end

  def install
    archive = File.basename(stable.url)
    libexec.install archive
    (bin/"kora").write "#!/bin/bash\n" + <<~BASH
      set -euo pipefail
      command=${0##*/}
      if [[ $command == kora && $# == 1 && $1 == --version ]]; then
          echo "kora #{version}"
          exit 0
      fi
      [[ $command == kora || $command == kora-runner ]] || exit 1

      refuse() {
          echo "kora: unsafe or incomplete Homebrew installation" >&2
          exit 1
      }

      private_dir() {
          [[ -d $1 && ! -L $1 && -O $1 && $(find "$1" -prune -perm 0700) == "$1" ]] || refuse
      }

      if [[ -z ${HOME:-} ]]; then
          echo "kora: set HOME to your home directory to run the Homebrew installation" >&2
          exit 1
      fi
      [[ $HOME == /* && -O $HOME && ! -L $HOME ]] || refuse
      base=$HOME/.kora-homebrew
      name=#{File.basename(archive, ".tar.gz")}
      digest=#{stable.checksum}
      root=$base/$name-$digest
      (
          PATH=/usr/bin:/bin
          umask 077
          [[ $(find "$HOME" -prune -type d ! -perm -0020 ! -perm -0002) == "$HOME" ]] || refuse
          mkdir -p "$base"
          private_dir "$base"
          if [[ ! -e $root && ! -L $root ]]; then
              archive=#{(libexec/archive).to_s.shellescape}
              [[ -f $archive && ! -L $archive ]] || refuse
              stage=$(mktemp -d "$base/.install.XXXXXXXX")
              trap 'rm -rf "$stage"' EXIT
              cp "$archive" "$stage/archive"
              if [[ -x /usr/bin/sha256sum ]]; then
                  actual=$(sha256sum < "$stage/archive")
              else
                  actual=$(shasum -a 256 < "$stage/archive")
              fi
              [[ ${actual%% *} == "$digest" ]] || refuse
              unset TAR_OPTIONS
              mkdir "$stage/$name-$digest"
              tar -xzpf "$stage/archive" -C "$stage/$name-$digest" --strip-components=1 "$name"
              mv -n "$stage/$name-$digest" "$base/" 2>/dev/null || [[ -d $root ]] || refuse
          fi
          private_dir "$root"
          [[ -d $root/runtime && ! -L $root/runtime ]] || refuse
          [[ -d $root/bin && ! -L $root/bin && -f $root/bin/$command && ! -L $root/bin/$command ]] || refuse
      )
      exec "$root/bin/$command" "$@"
    BASH
    bin.install_symlink "kora" => "kora-runner"
  end

  test do
    assert_equal "kora #{version}", shell_output("#{bin}/kora --version").strip
    assert_match "kora", shell_output("#{bin}/kora --help")
  end
end

class Kora < Formula
  desc "Self-hosted orchestration for coding agents"
  homepage "https://github.com/realkarych/kora"
  version "0.1.3"
  license "Apache-2.0"

  on_macos do
    on_arm do
      url "https://github.com/realkarych/kora/releases/download/v0.1.3/kora-0.1.3-darwin-arm64.tar.gz", using: :nounzip
      sha256 "998e1649dc0b85aa587e59eb4efeca42b99eaaace507afeefa4a0eef2c364204"
    end
    on_intel do
      url "https://github.com/realkarych/kora/releases/download/v0.1.3/kora-0.1.3-darwin-amd64.tar.gz", using: :nounzip
      sha256 "f849a60960ff7cb6bdb44f73f2b1198af72bd6a43b11d7366b9391f5a6b7239c"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/realkarych/kora/releases/download/v0.1.3/kora-0.1.3-linux-arm64.tar.gz", using: :nounzip
      sha256 "282438878fc6c4134ac762e79d1f17dd89ebdabfe882180adaff91a9645f6344"
    end
    on_intel do
      url "https://github.com/realkarych/kora/releases/download/v0.1.3/kora-0.1.3-linux-amd64.tar.gz", using: :nounzip
      sha256 "9976de806b09568dde3facb299f1fa8d51694ae16c45754353a141803f855568"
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

      [[ ${HOME:-} == /* && -O $HOME && ! -L $HOME ]] || refuse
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

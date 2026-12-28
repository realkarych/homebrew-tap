class Kora < Formula
  desc "Self-hosted orchestration for coding agents"
  homepage "https://github.com/realkarych/kora"
  version "0.1.2"
  license "Apache-2.0"

  on_macos do
    on_arm do
      url "https://github.com/realkarych/kora/releases/download/v0.1.2/kora-0.1.2-darwin-arm64.tar.gz", using: :nounzip
      sha256 "fbcd7e9f7cc61d5a66cb18c730121b3b2927c333950abeec4715a2fe8f5b68eb"
    end
    on_intel do
      url "https://github.com/realkarych/kora/releases/download/v0.1.2/kora-0.1.2-darwin-amd64.tar.gz", using: :nounzip
      sha256 "03341b41acca9e16eff7b634fa85e315d3b52da24906d99535039e0457edc57a"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/realkarych/kora/releases/download/v0.1.2/kora-0.1.2-linux-arm64.tar.gz", using: :nounzip
      sha256 "b13f86f2b7e2356ae85cc4c83a43b6128244fda59441d8e4eb1fb2f6b5fd6f3f"
    end
    on_intel do
      url "https://github.com/realkarych/kora/releases/download/v0.1.2/kora-0.1.2-linux-amd64.tar.gz", using: :nounzip
      sha256 "946752f93d05366af80b4e4b5703170c1dd276e1dd5de7fe773741de03f7568f"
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

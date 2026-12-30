#!/usr/bin/env bash
# Ruby-3.4.13 (Ruby license/BSD-2-Clause), from https://www.ruby-lang.org/en/downloads/.
# Gem SHA-256 values come from the RubyGems versions API for the ruby platform.
set -euo pipefail
source "$TGAC_HELPERS"

version=3.4.13
archive="ruby-$version.tar.gz"
sha256=d0d3bf3dd8c224a3c3b7ecd816a0f1b2cbcf4f87b5afcbdbe91d3fef177f351a

# Match the engine's exact gem versions. Its original lockfile pins macOS and
# Ruby 3.2.2, so recreate a Linux lock from these locally verified artifacts.
gem_manifest() {
    cat <<'GEMS'
ast 2.4.3 954615157c1d6a382bc27d690d973195e79db7f55e9765ac7c481c60bdb4d383
diff-lcs 1.6.2 9ae0d2cba7d4df3075fe8cd8602a8604993efc0dfa934cff568969efb1909962
json 2.15.1 b1c1b2e7c116eb1903e0ce0c374783e6ead8747a0f9eca132d274018ebb80b89
language_server-protocol 3.17.0.5 fd1e39a51a28bf3eec959379985a72e296e9f9acfce46f6a79d31ca8760803cc
lint_roller 1.1.0 2c0c845b632a7d172cb849cc90c1bce937a28c5c8ccccb50dfd46a485003cc87
parallel 1.27.0 4ac151e1806b755fb4e2dc2332cbf0e54f2e24ba821ff2d3dcf86bf6dc4ae130
parser 3.3.9.0 94d6929354b1a6e3e1f89d79d4d302cc8f5aa814431a6c9c7e0623335d7687f2
prism 1.6.0 bfc0281a81718c4872346bc858dc84abd3a60cae78336c65ad35c8fbff641c6b
racc 1.8.1 4a7f6929691dbec8b5209a0b373bc2614882b55fc5d2e447a21aaa691303d62f
rainbow 3.1.1 039491aa3a89f42efa1d6dec2fc4e62ede96eb6acd95e52f1ad581182b79bc6a
regexp_parser 2.11.3 ca13f381a173b7a93450e53459075c9b76a10433caadcb2f1180f2c741fc55a4
rspec 3.13.2 206284a08ad798e61f86d7ca3e376718d52c0bc944626b2349266f239f820587
rspec-core 3.13.6 a8823c6411667b60a8bca135364351dda34cd55e44ff94c4be4633b37d828b2d
rspec-expectations 3.13.5 33a4d3a1d95060aea4c94e9f237030a8f9eae5615e9bd85718fe3a09e4b58836
rspec-mocks 3.13.6 78b137ae5e91c5072bf81d40d78189aa911e965a81adc245e2d8d9ba624d9b4e
rspec-support 3.13.6 2e8de3702427eab064c9352fe74488cc12a1bfae887ad8b91cba480ec9f8afb2
rubocop 1.81.6 a7095eca1b79bbbe7d81c74c11ed2c532faa868bd9d31c2f12b7be7fbfbfef42
rubocop-ast 1.47.1 592682017855408b046a8190689490763aecea175238232b1b526826349d01ae
rubocop-performance 1.26.1 cd19b936ff196df85829d264b522fd4f98b6c89ad271fa52744a8c11b8f71834
ruby-progressbar 1.13.0 80fc9c47a9b640d6834e0dc7b3c94c9df37f08cb072b7761e4a71e22cff29b33
unicode-display_width 3.2.0 0cdd96b5681a5949cdbc2c55e7b420facae74c4aaf9a9815eee1087cb1853c42
unicode-emoji 4.1.0 4997d2d5df1ed4252f4830a9b6e86f932e2013fbff2182a9ce9ccabda4f325a5
GEMS
}

case "${1-}" in
    fetch)
        tgac_fetch "https://cache.ruby-lang.org/pub/ruby/3.4/$archive" "$sha256" "$archive"
        while read -r name gem_version digest; do
            gem_archive="$name-$gem_version.gem"
            tgac_fetch "https://rubygems.org/gems/$gem_archive" "$digest" "$gem_archive"
        done < <(gem_manifest)
        ;;
    packages)
        tgac_packages gcc make libc6-dev libffi-dev libssl-dev libyaml-dev pkgconf zlib1g-dev
        ;;
    install)
        tgac_verify "$sha256" "$archive"
        work=$(mktemp -d)
        trap 'rm -rf "$work"' EXIT
        tar -xzf "$TGAC_SOURCES/$archive" -C "$work" --strip-components=1
        cd "$work"
        ./configure --prefix="$TGAC_PREFIX" --disable-install-doc --disable-yjit
        make -j "${TGAC_JOBS:-2}"
        make install
        export PATH="$TGAC_PREFIX/bin:$PATH"

        gemfile="$TGAC_PREFIX/Gemfile"
        printf "source 'https://rubygems.org'\n" > "$gemfile"
        while read -r name gem_version digest; do
            gem_archive="$name-$gem_version.gem"
            tgac_verify "$digest" "$gem_archive"
            gem install --local --ignore-dependencies --no-document "$TGAC_SOURCES/$gem_archive"
            printf "gem '%s', '= %s'\n" "$name" "$gem_version" >> "$gemfile"
        done < <(gem_manifest)
        BUNDLE_GEMFILE="$gemfile" bundle lock --local
        BUNDLE_GEMFILE="$gemfile" bundle check
        printf '%s\n' 'export BUNDLE_GEMFILE=/opt/tgac/ruby/Gemfile' > "$TGAC_PREFIX/env.sh"
        ruby -v
        ;;
    *) exit 2 ;;
esac

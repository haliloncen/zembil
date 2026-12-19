# (template) Homebrew cask of Zembil (docs/v2/updates.md). release.sh fills in the version, the DMG's sha256, the
# (template) GitHub repository, the bundle id and the macOS of the package's LSMinimumSystemVersion, drops these lines and
# (template) writes dist/<version>/zembil.rb for the tap's Casks/zembil.rb. The tap's name is release.sh's TAP.
# (template) Not Ruby until filled in: @MACOS@ becomes a bare symbol such as :tahoe (Homebrew's form; the string
# (template) form ">= :tahoe" is deprecated). verify-release.sh checks the filled-in line.
cask "zembil" do
  version "@VERSION@"
  sha256 "@SHA256@"

  url "https://github.com/@REPO@/releases/download/v#{version}/Zembil-#{version}.dmg"
  name "Zembil"
  desc "Drop-down terminal that lives in the notch"
  homepage "https://zembil.halil.works/"

  livecheck do
    url "https://zembil.halil.works/appcast.xml"
    strategy :sparkle, &:short_version
  end

  # Zembil updates itself (Sparkle); brew upgrade leaves it alone unless --greedy.
  auto_updates true
  # bundle.sh builds for the host's architecture only: Apple silicon.
  depends_on arch: :arm64
  depends_on macos: @MACOS@

  app "Zembil.app"

  zap trash: [
    "~/Library/Application Support/Zembil",
    "~/Library/Caches/@BUNDLE_ID@",
    "~/Library/HTTPStorages/@BUNDLE_ID@",
    "~/Library/Logs/Zembil",
    "~/Library/Preferences/@BUNDLE_ID@.plist",
    "~/Library/Saved Application State/@BUNDLE_ID@.savedState",
  ]
end

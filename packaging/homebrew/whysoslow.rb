cask "whysoslow" do
  version "0.0.0"
  sha256 "0000000000000000000000000000000000000000000000000000000000000000"

  url "https://github.com/danielamram/whysoslow/releases/download/v#{version}/WhySoSlow-#{version}.zip"
  name "WhySoSlow"
  desc "Menu bar app that explains in one sentence what is slowing the computer"
  homepage "https://github.com/danielamram/whysoslow"

  livecheck do
    url "https://github.com/danielamram/whysoslow/releases/latest/download/appcast.xml"
    strategy :sparkle
  end

  auto_updates true
  depends_on macos: ">= :sonoma"

  app "WhySoSlow.app"

  uninstall quit: "app.whysoslow.WhySoSlow"

  zap trash: [
    "~/Library/Caches/app.whysoslow.WhySoSlow",
    "~/Library/HTTPStorages/app.whysoslow.WhySoSlow",
    "~/Library/Preferences/app.whysoslow.WhySoSlow.plist",
  ]
end

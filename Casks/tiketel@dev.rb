# Tiketel desktop app (with its report widget) from the Tiketel test server.
# Source of truth: infra/homebrew/ in the Tiketel monorepo; copied by hand into the tap repository.
#
# The server only serves its newest build (/downloads/, apps/web/nginx.conf.template) and nothing
# rewrites this file per build yet, so it cannot pin a version and checksum: they would be wrong
# after the next build. Trust is TLS to the server, then the checks in postflight.
cask "tiketel@dev" do
  version :latest
  sha256 :no_check

  url "https://tiketel-dev.app.knapkom.com/downloads/Tiketel-macOS.dmg"
  name "Tiketel"
  desc "Bug reports with a screenshot, sent to your issue tracker (test server build)"
  homepage "https://tiketel-dev.app.knapkom.com/"

  app "Tiketel.app"

  postflight do
    app_path = "#{appdir}/Tiketel.app"
    info = "#{app_path}/Contents/Info.plist"
    bundle_id = system_command("/usr/libexec/PlistBuddy",
                               args:         ["-c", "Print :CFBundleIdentifier", info],
                               print_stderr: false).stdout.strip
    raise CaskError, "#{app_path} is #{bundle_id.inspect}, not com.knapkom.tiketel" if bundle_id != "com.knapkom.tiketel"

    system_command "/usr/bin/codesign", args: ["--verify", "--deep", "--strict", app_path], must_succeed: true

    # Test-server builds are ad-hoc signed until a Developer ID is set up
    # (infra/desktop-release/signing.md), and Gatekeeper refuses those while they carry the
    # quarantine flag. A Developer ID build keeps the flag and Gatekeeper's check.
    signature = system_command("/usr/bin/codesign", args: ["-dv", app_path], print_stderr: false).stderr
    if signature.include?("Signature=adhoc")
      system_command "/usr/bin/xattr", args: ["-dr", "com.apple.quarantine", app_path], print_stderr: false
    end
  end

  uninstall quit: "com.knapkom.tiketel"

  # Sign-in, settings and the outbox of unsent reports. Electron names the folder after the app's
  # package name, which is not settled yet, so both candidates are listed.
  zap trash: [
    "~/Library/Application Support/@tiketel/desktop",
    "~/Library/Application Support/Tiketel",
    "~/Library/Logs/Tiketel",
    "~/Library/Preferences/com.knapkom.tiketel.plist",
    "~/Library/Saved Application State/com.knapkom.tiketel.savedState",
  ]
end

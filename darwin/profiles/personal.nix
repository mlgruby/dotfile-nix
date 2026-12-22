# Personal profile Homebrew overrides.
#
# Keep this file focused on differences from common.nix. Shared packages belong
# in darwin/homebrew-packages/; personal-only additions or removals belong here.

(import ./lib.nix).mkProfile {
  extraCasks = [
    "antigravity"
    "steam"
    "whatsapp"
  ];
  masApps.Amphetamine = 937984704;
  # Example:
  # removeCasks = [ "microsoft-office" "slack" ];
}

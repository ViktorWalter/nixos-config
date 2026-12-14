{ config, pkgs, fresh-pkgs, ... }:
let
  teamsManifestUrl = "https://teams.cloud.microsoft/manifest.json";
  configFile = "${config.home.homeDirectory}/.local/share/firefoxpwa/config.json";
  runtimeDir = "${config.home.homeDirectory}/.local/share/firefoxpwa/runtime";

  # PWA Links (https://github.com/Onred/pwalinks) opens links that leave the
  # PWA's origin in the user's default browser instead of inside the PWA window.
  pwalinksExtensionId = "@pwalinks";
  pwalinksInstallUrl = "https://addons.mozilla.org/firefox/downloads/latest/pwa-links/latest.xpi";

  # Enterprise policy that force-installs the extension into every profile of
  # the firefoxpwa runtime. It lives inside the runtime directory itself, so it
  # has to be re-applied whenever the runtime is (re-)installed.
  pwalinksPolicy = pkgs.writeText "pwalinks-policies.json" (builtins.toJSON {
    policies.ExtensionSettings.${pwalinksExtensionId} = {
      installation_mode = "force_installed";
      install_url = pwalinksInstallUrl;
    };
  });

  # Native messaging host that the extension talks to in order to actually
  # open links in the system's default browser.
  pwalinksNativeApp = pkgs.writers.writePython3Bin "pwalinks" { } ''
    import struct
    import sys
    import webbrowser


    def parse_url(raw):
        # The message is sent as JSON, so strip the surrounding quotes.
        return raw[1:-1]


    while True:
        raw_length = sys.stdin.buffer.read(4)
        if len(raw_length) == 0:
            sys.exit(0)
        message_length = struct.unpack("@I", raw_length)[0]
        url = parse_url(sys.stdin.buffer.read(message_length).decode("utf-8"))
        webbrowser.open(url, new=0, autoraise=True)
  '';

  pwalinksNativeManifest = pkgs.writeText "pwalinks.json" (builtins.toJSON {
    name = "pwalinks";
    description = "Opens external links in your default browser.";
    path = "${pwalinksNativeApp}/bin/pwalinks";
    type = "stdio";
    allowed_extensions = [ pwalinksExtensionId ];
  });
in
{
  home.packages = [ fresh-pkgs.pkgs.firefoxpwa pkgs.jq ];

  programs.firefox = {
    enable = true;
    nativeMessagingHosts = [ fresh-pkgs.pkgs.firefoxpwa ];
  };

  # Native messaging host for the PWA Links extension. Firefox (and the
  # firefoxpwa runtime, which is a Firefox build) looks it up by user, not by
  # profile, so this is picked up regardless of which firefoxpwa profile runs.
  home.file.".mozilla/native-messaging-hosts/pwalinks.json".source = pwalinksNativeManifest;

  home.activation.setupTeamsPwa = config.lib.dag.entryAfter [ "writeBoundary" ] ''
    export PATH=${pkgs.firefoxpwa}/bin:${pkgs.jq}/bin:$PATH
    CONFIG_FILE="${configFile}"
    MANIFEST_URL="${teamsManifestUrl}"

    # 1. Runtime (skip if it already exists)
    if [ ! -d "${runtimeDir}" ]; then
      echo "Installing firefoxpwa runtime..."
      $DRY_RUN_CMD firefoxpwa runtime install || true
    fi

    # Force-install the PWA Links extension via an enterprise policy. This
    # file lives inside the runtime, so it must be rewritten on every
    # activation in case the runtime was reinstalled or updated in between.
    if [ -d "${runtimeDir}" ]; then
      $DRY_RUN_CMD mkdir -p "${runtimeDir}/distribution"
      $DRY_RUN_CMD cp -f "${pwalinksPolicy}" "${runtimeDir}/distribution/policies.json"
    fi

    if [ -f "$CONFIG_FILE" ]; then
      # 2. Find or create the "Teams" profile
      PROFILE_ID=$(jq -r '.profiles | to_entries[] | select(.value.name=="Teams") | .key' "$CONFIG_FILE" | head -n1)

      if [ -z "$PROFILE_ID" ]; then
        echo "Creating Teams profile..."
        OUT=$($DRY_RUN_CMD firefoxpwa profile create --name "Teams" 2>&1) || true
        echo "$OUT"
        PROFILE_ID=$(jq -r '.profiles | to_entries[] | select(.value.name=="Teams") | .key' "$CONFIG_FILE" | head -n1)
      fi

      if [ -n "$PROFILE_ID" ]; then
        # 3. Skip if a site is already installed in that profile
        SITE_EXISTS=$(jq -r --arg p "$PROFILE_ID" \
          '.sites | to_entries[] | select(.value.profile==$p) | .key' "$CONFIG_FILE" | head -n1)

        if [ -z "$SITE_EXISTS" ]; then
          echo "Installing Teams PWA from $MANIFEST_URL..."
          $DRY_RUN_CMD firefoxpwa site install "$MANIFEST_URL" --profile "$PROFILE_ID" --name "Microsoft Teams" || true
        fi
      fi
    fi
  '';
}

{
  flake.modules.nixos.mail =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      stalwart = config.services.stalwart;
      password = "${stalwart.dataDir}/admin-password";
      sessionSecret = "/var/lib/bulwark-secrets/session-secret";
      host = "winnow(strip_prefix(headers, 'host: '))[0]";

      generate = pkgs.writeShellApplication {
        name = "generate-secret";
        runtimeInputs = [
          pkgs.coreutils
          pkgs.openssl
        ];
        text = ''
          if [ -s "$1" ]; then exit 0; fi
          umask 077
          mkdir -p "$(dirname "$1")"
          tmp=$(mktemp "$1.XXXXXX")
          trap 'rm -f "$tmp"' EXIT
          openssl rand -base64 "$2" | tr -d '\n' > "$tmp"
          [ -s "$tmp" ]
          sync "$tmp"
          mv "$tmp" "$1"
          sync "$(dirname "$1")"
        '';
      };

      secret = description: unit: file: bytes: {
        inherit description;
        wantedBy = [ unit ];
        before = [ unit ];
        after = [ "systemd-tmpfiles-setup.service" ];
        serviceConfig = {
          Type = "oneshot";
          ExecStart = "${lib.getExe generate} ${file} ${toString bytes}";
        };
      };
    in
    {
      services.local-names = {
        stalwart.port = 8480;
        bulwark = {
          port = 8481;
          paths = {
            "/.well-known/jmap" = 8480;
            "/jmap/*" = 8480;
          };
        };
      };

      services.stalwart = {
        package = pkgs.stalwart_0_15;
        enable = true;
        stateVersion = "26.05";
        openFirewall = true;
        credentials.admin = password;
        settings = {
          server.hostname = "stalwart.local";
          server.listener = {
            http = {
              bind = [ "127.0.0.1:8480" ];
              protocol = "http";
            };
            smtp = {
              bind = [ "[::]:25" ];
              protocol = "smtp";
            };
            submission = {
              bind = [ "[::]:587" ];
              protocol = "smtp";
            };
            imaps = {
              bind = [ "[::]:993" ];
              protocol = "imap";
              tls.implicit = true;
            };
          };
          http = {
            url = [
              {
                "if" = "ends_with(${host}, '.trycloudflare.com')";
                "then" = "'https://' + ${host}";
              }
              { "else" = "'http://stalwart.local'"; }
            ];
            use-x-forwarded = true;
            permissive-cors = true;
          };
          authentication.fallback-admin = {
            user = "admin";
            secret = "%{file:/run/credentials/stalwart.service/admin}%";
          };
        };
      };

      services.bulwark = {
        enable = true;
        hostname = "127.0.0.1";
        port = 8481;
        updateCheck.enabled = false;
        settings = {
          jmapServerUrl = "http://bulwark.local";
          allowCustomJmapEndpoint = true;
          sessionSecretFile = "/run/credentials/bulwark.service/session-secret";
        };
      };

      systemd.services = {
        stalwart-admin-password =
          secret "Generate the Stalwart admin password" "stalwart.service" password
            24;
        bulwark-session-secret =
          secret "Generate the Bulwark session secret" "bulwark.service" sessionSecret
            32;
        bulwark.serviceConfig.LoadCredential = [ "session-secret:${sessionSecret}" ];
      };
    };
}

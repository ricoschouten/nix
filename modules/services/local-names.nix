{
  flake.modules.nixos.local-names =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      names = config.services.local-names;
      sorted = lib.attrNames names;
      tunnelPort = entry: entry.port + 10000;
      metricsPort = entry: entry.port + 20000;

      lan = {
        prelude = ''
          map {client_ip} {forwarded_ip} {
            127.0.0.1 192.0.2.1
            ::1 192.0.2.1
            default {client_ip}
          }
        '';
        clientIp = "{forwarded_ip}";
      };

      tunnel = {
        prelude = ''
          bind 127.0.0.1
        '';
        clientIp = "{http.request.header.Cf-Connecting-Ip}";
      };

      proxy = site: port: ''
        reverse_proxy 127.0.0.1:${toString port} {
          header_up -Forwarded
          header_up X-Forwarded-For ${site.clientIp}
        }
      '';

      routes =
        site: entry:
        site.prelude
        + lib.concatStrings (
          lib.mapAttrsToList (path: port: ''
            handle ${path} {
              ${proxy site port}
            }
          '') entry.paths
        )
        + ''
          handle {
            ${proxy site entry.port}
          }
        '';

      publish = pkgs.writeShellApplication {
        name = "publish-local-name";
        runtimeInputs = [
          pkgs.avahi
          pkgs.iproute2
          pkgs.gawk
          pkgs.coreutils
        ];
        text = ''
          address() { ip -4 route get 1.1.1.1 2>/dev/null | awk '{ for (i = 1; i < NF; i++) if ($i == "src") print $(i + 1) }'; }
          current=$(address)
          [ -n "$current" ] || exit 1
          avahi-publish --address --no-reverse "$1" "$current" &
          child=$!
          trap 'kill "$child" 2>/dev/null' EXIT
          while kill -0 "$child" 2>/dev/null; do
            sleep 30
            [ "$(address)" = "$current" ] || exit 1
          done
          exit 1
        '';
      };

      tunnels = pkgs.writeShellApplication {
        name = "local-tunnels";
        runtimeInputs = [
          pkgs.curl
          pkgs.jq
          pkgs.systemd
          pkgs.coreutils
        ];
        text = ''
          names=(${lib.concatStringsSep " " sorted})
          declare -A metrics=(${
            lib.concatStrings (lib.mapAttrsToList (n: e: "[${n}]=${toString (metricsPort e)} ") names)
          })

          url() {
            local host
            host=$(curl -fsS --max-time 2 "http://127.0.0.1:''${metrics[$1]}/quicktunnel" 2>/dev/null | jq -r '.hostname // empty' 2>/dev/null) || true
            [ -n "$host" ] && echo "https://''${host#https://}"
          }

          show() {
            local name link
            for name in "''${names[@]}"; do
              if link=$(url "$name"); then
                printf '%-10s %s\n' "$name" "$link"
              else
                printf '%-10s %s\n' "$name" "(not running)"
              fi
            done
          }

          case "''${1:-status}" in
            up)
              sudo systemctl start local-tunnels.target
              for _ in $(seq 60); do
                ready=1
                for name in "''${names[@]}"; do
                  curl -fsS --max-time 2 "http://127.0.0.1:''${metrics[$name]}/ready" >/dev/null 2>&1 || ready=0
                done
                [ "$ready" = 1 ] && break
                sleep 1
              done
              show
              ;;
            down)
              sudo systemctl stop local-tunnels.target
              ;;
            restart)
              sudo systemctl stop local-tunnels.target
              exec "$0" up
              ;;
            status)
              show
              ;;
            *)
              echo "usage: local-tunnels [up|down|restart|status]" >&2
              exit 2
              ;;
          esac
        '';
      };
    in
    {
      options.services.local-names = lib.mkOption {
        type = lib.types.attrsOf (
          lib.types.submodule {
            options = {
              port = lib.mkOption {
                type = lib.types.port;
                description = "Loopback port the name is proxied to.";
              };
              paths = lib.mkOption {
                type = lib.types.attrsOf lib.types.port;
                default = { };
                description = "Caddy path matchers sent to another loopback port instead.";
              };
            };
          }
        );
        default = { };
        description = "Names published as <name>.local over mDNS, proxied by Caddy, and reachable through on-demand Cloudflare quick tunnels.";
      };

      config = lib.mkIf (names != { }) {
        assertions = lib.mapAttrsToList (name: entry: {
          assertion = metricsPort entry <= 65535;
          message = "services.local-names.${name}.port must be at most 45535, so its tunnel and metrics ports (+10000, +20000) are valid.";
        }) names;

        services.avahi = {
          enable = true;
          nssmdns4 = true;
          settings.publish = {
            disable-publishing = false;
            publish-addresses = true;
            disable-user-service-publishing = false;
          };
        };

        networking.hosts."127.0.0.1" = map (name: "${name}.local") sorted;

        services.caddy = {
          enable = true;
          virtualHosts =
            lib.mapAttrs' (
              name: entry: lib.nameValuePair "http://${name}.local" { extraConfig = routes lan entry; }
            ) names
            // lib.mapAttrs' (
              name: entry:
              lib.nameValuePair "http://:${toString (tunnelPort entry)}" {
                extraConfig = routes tunnel entry;
              }
            ) names;
        };

        networking.firewall.allowedTCPPorts = [ 80 ];

        environment.systemPackages = [ tunnels ];

        systemd.targets.local-tunnels = {
          description = "Cloudflare quick tunnels for the .local names";
          wants = map (name: "local-tunnel-${name}.service") sorted;
        };

        systemd.services =
          lib.mapAttrs' (
            name: _:
            lib.nameValuePair "local-name-${name}" {
              description = "Publish ${name}.local over mDNS";
              wantedBy = [ "multi-user.target" ];
              requires = [ "avahi-daemon.service" ];
              after = [
                "avahi-daemon.service"
                "network-online.target"
              ];
              wants = [ "network-online.target" ];
              serviceConfig = {
                ExecStart = "${lib.getExe publish} ${name}.local";
                Restart = "always";
                RestartSec = 5;
                DynamicUser = true;
              };
            }
          ) names
          // lib.mapAttrs' (
            name: entry:
            lib.nameValuePair "local-tunnel-${name}" {
              description = "Cloudflare quick tunnel for ${name}.local";
              partOf = [ "local-tunnels.target" ];
              after = [
                "caddy.service"
                "network-online.target"
              ];
              wants = [ "network-online.target" ];
              serviceConfig = {
                ExecStart = lib.concatStringsSep " " [
                  (lib.getExe pkgs.cloudflared)
                  "tunnel --no-autoupdate"
                  "--url http://127.0.0.1:${toString (tunnelPort entry)}"
                  "--metrics 127.0.0.1:${toString (metricsPort entry)}"
                ];
                Restart = "on-failure";
                RestartSec = 5;
                DynamicUser = true;
              };
            }
          ) names;
      };
    };
}

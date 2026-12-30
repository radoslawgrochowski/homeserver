{ config, lib, ... }:

let
  cfg = config.homepage;
  port = 8085;

  # Internal keys are lowercase by convention; these are the displayed titles.
  groupTitles = {
    links = "Links";
    media = "Media";
    monitoring = "Monitoring";
    "smart home" = "Smart Home";
  };

  serviceType = lib.types.submodule {
    options = {
      title = lib.mkOption {
        type = lib.types.str;
        description = "Displayed service name (internal key is lowercase by convention)";
      };
      href = lib.mkOption {
        type = lib.types.str;
        description = "URL the service entry links to";
      };
      description = lib.mkOption {
        type = lib.types.str;
        description = "Short description shown under the service name";
      };
      icon = lib.mkOption {
        type = lib.types.nullOr lib.types.str;
        default = null;
        description = "Icon name from dashboard-icons, e.g. radarr.png";
      };
      siteMonitor = lib.mkOption {
        type = lib.types.nullOr lib.types.str;
        default = null;
        description = "URL monitored for availability (prefer a direct/internal URL)";
      };
      weight = lib.mkOption {
        type = lib.types.nullOr lib.types.int;
        default = null;
        description = "Sort order within the group (lower first)";
      };
      widget = lib.mkOption {
        type = lib.types.nullOr lib.types.attrs;
        default = null;
        description = "Homepage service widget configuration (freeform YAML)";
      };
    };
  };

  # Homepage drops all but the first group when a group name repeats in its
  # YAML list, so entries must be merged by group here, not appended per-file.
  toHomepageServices = lib.mapAttrsToList (group: entries: {
    ${groupTitles.${group} or group} = lib.mapAttrsToList (_name: entry: {
      ${entry.title} = lib.filterAttrs (_k: v: v != null) (builtins.removeAttrs entry [ "title" ]);
    }) entries;
  }) cfg.services;
in
{
  options.homepage.services = lib.mkOption {
    type = lib.types.attrsOf (lib.types.attrsOf serviceType);
    default = { };
    description = ''
      Homepage service entries, grouped: homepage.services.<group>.<service>.
      Internal keys are lowercase by convention; the displayed name comes from
      each entry's title, and the displayed group name from groupTitles in
      nimbus/homepage/default.nix.
    '';
    example = lib.literalExpression ''
      homepage.services.media.radarr = {
        title = "Radarr";
        href = "http://nimbus.fard.pl/radarr";
        icon = "radarr.png";
        description = "Movies";
      };
    '';
  };

  config = {
    services.homepage-dashboard = {
      enable = true;

      # 8082 (module default) is taken by Calibre-Web, 8083 by Zigbee2Mqtt, 8084 by Shelfmark.
      listenPort = port;
      openFirewall = false;
      allowedHosts = "nimbus.fard.pl,localhost:${toString port}";

      services = toHomepageServices;

      settings = {
        title = "Nimbus";
        layout = [
          { Links = { }; }
          { "Smart Home" = { }; }
          { Media = { }; }
          { Monitoring = { }; }
        ];
      };

      widgets = [
        {
          resources = {
            label = "System";
            cpu = true;
            memory = true;
            disk = "/";
          };
        }
        {
          resources = {
            label = "Media";
            disk = "/media";
          };
        }
        {
          resources = {
            label = "Tank";
            disk = "/tank";
          };
        }
      ];

      bookmarks = [
        {
          Links = [
            {
              GitHub = [
                {
                  abbr = "GH";
                  href = "https://github.com/radoslawgrochowski/homeserver";
                }
              ];
            }
          ];
        }
      ];
    };

    services.nginx.virtualHosts."nimbus.fard.pl" = {
      locations."/" = {
        proxyPass = "http://127.0.0.1:${toString port}";
        proxyWebsockets = true;
        recommendedProxySettings = true;
      };
    };
  };
}

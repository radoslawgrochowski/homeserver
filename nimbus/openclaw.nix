{
  config,
  inputs,
  pkgs,
  ...
}:
{
  imports = [ inputs.nix-openclaw.nixosModules.openclaw-gateway ];

  age.secrets.openclaw-environment = {
    file = ../secrets/openclaw-environment.age;
    owner = "openclaw";
    mode = "0400";
  };

  systemd.tmpfiles.rules = [
    "d /tank/openclaw/workspace 0750 openclaw openclaw - -"
    "d /tank/openclaw/workspace-coder 0750 openclaw openclaw - -"
  ];

  environment.systemPackages = [ pkgs.openclaw ];

  users.users.openclaw.packages = [
    pkgs.gh
    pkgs.opencode
  ];

  services.openclaw-gateway = {
    enable = true;
    stateDir = "/tank/openclaw";
    environmentFiles = [ config.age.secrets.openclaw-environment.path ];
    environment.OPENCLAW_NIX_MODE = "1";
    servicePath = [
      pkgs.gh
      pkgs.opencode
    ];

    config = {
      gateway = {
        mode = "local";
        bind = "loopback";
        auth.mode = "none";
        trustedProxies = [ "127.0.0.1" ];
        controlUi = {
          enabled = true;
          basePath = "/openclaw";
          allowedOrigins = [ "http://nimbus.fard.pl" ];
        };
      };

      agents = {
        ownership = "explicit";
        defaults = {
          systemAgent.agentId = "main";
          sandbox.mode = "off";
          models = {
            "opencode-go/deepseek-v4.1-flash".alias = "DeepSeek V4.1 Flash (chat, opencode-go)";
            "opencode-go/muse-ember-1.1".alias = "Muse Ember 1.1 (common coding, opencode-go)";
          };
        };
        entries = {
          main = {
            workspace = "/tank/openclaw/workspace";
            model.primary = "opencode-go/deepseek-v4.1-flash";
            subagents = {
              allowAgents = [ "coder" ];
              delegationMode = "prefer";
            };
          };
          coder = {
            name = "Coder";
            workspace = "/tank/openclaw/workspace-coder";
            model.primary = "opencode-go/muse-ember-1.1";
            tools.profile = "coding";
            sandbox.mode = "off";
            subagents.allowAgents = [ ];
          };
        };
      };

      skills.entries.coding-agent.enabled = true;
    };
  };

  services.nginx.virtualHosts."nimbus.fard.pl" = {
    locations."/openclaw" = {
      proxyPass = "http://127.0.0.1:18789";
      proxyWebsockets = true;
      recommendedProxySettings = false;
      extraConfig = ''
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_set_header X-Forwarded-For $remote_addr;
        proxy_set_header X-Forwarded-Proto $scheme;
        proxy_set_header X-Forwarded-Host $host;
        proxy_set_header X-Forwarded-Server $hostname;
      '';
    };
  };

  homepage.services.links.openclaw = {
    title = "OpenClaw";
    href = "http://nimbus.fard.pl/openclaw";
    icon = "mdi-robot-outline";
    description = "AI assistant";
  };
}

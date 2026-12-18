{
  config.flake.modules.nixos.tailscale = {config, ...}: {
    services.tailscale = {
      enable = true;
      openFirewall = true;
    };

    networking.firewall = {
      enable = true;
      trustedInterfaces = [config.services.tailscale.interfaceName];
    };
  };
}

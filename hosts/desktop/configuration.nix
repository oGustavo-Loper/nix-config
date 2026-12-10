{ config, pkgs, ... }:

{
  imports = [
    ../../modules/system
    ../../modules/desktop
    ../../modules/audio
    ../../modules/nvidia
    ../../modules/virtualization
    ../../modules/vmware
    ../../modules/users/gustavo

    ./hardware-configuration.nix
  ];

  networking.hostName = "desktop";

  programs.steam.enable = true;

  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;

  # Habblaud via portless (https://habblaud.localhost): proxy de usuário escuta na 443 sem root,
  # openssl para os certificados e a CA local do portless confiada pelo sistema.
  boot.kernel.sysctl."net.ipv4.ip_unprivileged_port_start" = 443;
  environment.systemPackages = [ pkgs.openssl ];
  security.pki.certificateFiles = [ ../../assets/portless-ca.pem ];
}

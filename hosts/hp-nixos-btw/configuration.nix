{
  config,
  lib,
  pkgs,
  ...
}: {
  imports = [
    ./hardware-configuration.nix
  ];

  boot.loader = {
    efi.canTouchEfiVariables = true;
    grub = {
      enable = true;
      efiSupport = true;
      device = "nodev";
      copyKernels = false;
      useOSProber = true;
      configurationLimit = 10;
      default = 2;
    };
  };

  networking.hostName = "hp-nixos-btw";

  boot.kernelModules = ["vmd" "snd-aloop"];
  boot.initrd.kernelModules = ["vmd"];

  # Intel Iris Xe (TigerLake-LP GT2) OpenCL: ocl-icd loader + NEO compute runtime
  # level-zero provides libze_loader.so.1 (Level Zero loader, needed by Strata's SYCL engine)
  hardware.graphics = {
    enable = true;
    extraPackages = with pkgs; [
      ocl-icd
      intel-compute-runtime
      level-zero
      intel-media-driver
      vpl-gpu-rt
    ];
  };
}

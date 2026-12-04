# Adaptado do PR patrickhaahr/nixos-config#41 (feito para Lanzaboote + flake-parts)
# para o boot.loader.limine do NixOS. NÃO TESTADO: construa com `nix build` antes.
#
# Importe como módulo comum do host:  imports = [ ./easy-anti-cheat ];
# Os arquivos default.nix, install-entry.sh e sources.json ficam na mesma pasta
# e precisam estar no git (git add), senão o flake não os enxerga.
{
  config,
  lib,
  pkgs,
  ...
}:
let
  specialisation = "eac";
  entry = "cachyos-eac.conf";

  sources = lib.importJSON ./sources.json;
  fetchCachyos =
    name:
    pkgs.fetchurl {
      url = "https://mirror.cachyos.org/repo/x86_64/cachyos/${sources.${name}.file}";
      inherit (sources.${name}) hash;
    };
  unpackCachyos =
    name:
    pkgs.runCommand "${name}-${sources.${name}.version}" { nativeBuildInputs = [ pkgs.zstd ]; } ''
      mkdir -p $out
      tar --zstd -xf ${fetchCachyos name} -C $out usr
    '';

  ca = "${unpackCachyos "cachyos-eac-signing-key"}/usr/share/cachyos-eac/cachyos-eac-ca";
  bootEfi = "${unpackCachyos "systemd-boot-cachyos-signed"}/usr/lib/systemd/boot/efi/systemd-bootx64.efi.signed";

  # Kernel binário do CachyOS, usado como está (assinaturas intactas).
  kernel = pkgs.stdenvNoCC.mkDerivation (finalAttrs: {
    pname = "linux-cachyos-eac";
    version = lib.head (lib.splitString "-" sources.linux-cachyos-eac.version);
    src = fetchCachyos "linux-cachyos-eac";
    nativeBuildInputs = [
      pkgs.zstd
      pkgs.kmod
    ];
    dontUnpack = true;
    dontFixup = true;
    installPhase = ''
      mkdir -p $out/lib/modules
      tar --zstd -xf $src -C $out/lib/modules --strip-components=3 usr/lib/modules
      depmod -b $out ${finalAttrs.passthru.modDirVersion}
      ln -s lib/modules/${finalAttrs.passthru.modDirVersion}/vmlinuz $out/bzImage
    '';
    passthru = {
      modDirVersion = "${sources.linux-cachyos-eac.version}-cachyos-eac";
      target = "bzImage";
      buildDTBs = false;
      kernelOlder = lib.versionOlder finalAttrs.version;
      kernelAtLeast = lib.versionAtLeast finalAttrs.version;
      configfile =
        pkgs.runCommand "linux-cachyos-eac-config"
          {
            nativeBuildInputs = [
              pkgs.zstd
              pkgs.gnugrep
            ];
          }
          ''
            tar --zstd -xOf ${finalAttrs.src} usr/lib/modules/${finalAttrs.passthru.modDirVersion}/vmlinuz > vmlinuz
            payload=$(LC_ALL=C grep -obUaP '\x28\xb5\x2f\xfd' vmlinuz | head -n1 | cut -d: -f1)
            tail -c +$((payload + 1)) vmlinuz | zstd -dcq > vmlinux || true
            ikconfig=$(LC_ALL=C grep -obUa IKCFG_ST vmlinux | head -n1 | cut -d: -f1)
            tail -c +$((ikconfig + 9)) vmlinux | gunzip -c > $out || true
            grep -q '^CONFIG_MODULES=y$' $out
          '';
      config = rec {
        isSet = name: name == "MODULES";
        isYes = isSet;
        isEnabled = isSet;
      };
      features = {
        efiBootStub = true;
        netfilterRPFilter = true;
        ia32Emulation = true;
      };
      override =
        args:
        let
          requested = if lib.isFunction args then args { } else args;
        in
        if (requested.kernelPatches or [ ]) != [ ] then
          throw "linux-cachyos-eac is CachyOS-signed and cannot take kernelPatches"
        else
          finalAttrs.finalPackage;
    };
    meta.sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
  });

  # Copia o systemd-boot, o kernel e o initrd para a ESP e cria a entrada.
  install-entry = pkgs.writeShellApplication {
    name = "install-eac-entry";
    runtimeInputs = with pkgs; [
      coreutils
      diffutils
      efibootmgr
      gnugrep
      sbsigntool
      util-linux
    ];
    runtimeEnv = {
      SPECIALISATION = specialisation;
      ESP = config.boot.loader.efi.efiSysMountPoint;
      CA = "${ca}.crt";
      BOOT_EFI = bootEfi;
      ENTRY = entry;
      TITLE = "Fortnite (CachyOS EAC)";
    };
    text = builtins.readFile ./install-entry.sh;
  };

  # Conveniência: marca a entrada do EAC com BootNext e reinicia (rode com sudo).
  eac-boot-once = pkgs.writeShellApplication {
    name = "eac-boot-once";
    runtimeInputs = with pkgs; [
      coreutils
      efibootmgr
      gnused
      config.systemd.package
    ];
    text = ''
      list=$(efibootmgr)
      num=$(sed -n 's/^Boot\([0-9A-Fa-f]\{4\}\)\*\{0,1\} CachyOS EAC.*/\1/p' <<<"$list")
      if [ -z "$num" ]; then
        echo "entrada de firmware 'CachyOS EAC' não encontrada; rode install-eac-entry antes" >&2
        exit 1
      fi
      efibootmgr --quiet --bootnext "$num"
      systemctl reboot
    '';
  };
in
{
  # Serviço do anti-cheat: a Epic instala units e binário nesses caminhos.
  systemd.tmpfiles.rules = [
    "d /usr/lib/systemd/system 0755 root root -"
    "d /usr/local/bin 0755 root root -"
  ];

  # Necessário para o helper da Epic (binário FHS) achar libsystemd.so.0.
  programs.nix-ld.enable = true;

  environment.systemPackages = [
    install-entry
    eac-boot-once
  ];

  # CA do CachyOS em DER, para enrolar no db do firmware (uma vez, à mão).
  environment.etc."easy-anti-cheat/cachyos-eac-ca.der".source = "${ca}.der";

  # Roda no fim da instalação do Limine (em switch e em boot).
  # Eu não sei se este gancho recebe o toplevel como argumento, então uso o perfil do sistema.
  boot.loader.limine.extraInstallCommands = ''
    ${lib.getExe install-entry} /nix/var/nix/profiles/system \
      || echo "warning: the CachyOS EAC boot entry was not updated" >&2
  '';

  specialisation.${specialisation}.configuration = {
    boot = {
      kernelPackages = lib.mkForce (
        lib.makeExtensible (_: {
          inherit kernel;
          inherit (pkgs) stdenv;
          inherit (kernel) kernelOlder kernelAtLeast;
        })
      );
      kernelPatches = lib.mkForce [ ];
      # DKMS/módulos externos não carregam com module.sig_enforce=1.
      extraModulePackages = lib.mkForce [ ];
      kernelParams = [
        "lockdown=integrity"
        "iommu.passthrough=0"
        "intel_iommu=on"
        "module.sig_enforce=1"
        "sysctl.kernel.kexec_load_disabled=1"
      ];
    };
    security.lsm = lib.mkForce [
      "landlock"
      "lockdown"
      "yama"
      "integrity"
      "bpf"
    ];
  };
}

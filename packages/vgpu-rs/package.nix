{
  lib,
  stdenv,
  linuxPackages,
  vgpu-rs-dkms,
}:
let
  inherit (linuxPackages) kernel kernelModuleMakeFlags;
in
stdenv.mkDerivation {
  name = "vgpu-rs-${kernel.modDirVersion}";

  src = vgpu-rs-dkms;

  nativeBuildInputs = kernel.moduleBuildDependencies;

  makeFlags = kernelModuleMakeFlags ++ [
    "-C"
    "${kernel.dev}/lib/modules/${kernel.modDirVersion}/build"
    "M=$(PWD)"
    "KCFLAGS=-I$(PWD)/include"
  ];

  buildFlags = [ "modules" ];
  installTargets = [ "modules_install" ];
  installFlags = [ "INSTALL_MOD_PATH=$(out)" ];

  postInstall = ''
    install -Dm755 scripts/vgpu-rs-ctl.sh $out/bin/vgpu-rs-ctl
  '';

  meta = {
    description = "vGPU kernel module that splits one NVIDIA GPU into VRAM slices for KVM guests";
    homepage = "https://github.com/luke/open-iov-rs";
    platforms = [ "x86_64-linux" ];
    mainProgram = "vgpu-rs-ctl";
  };
}

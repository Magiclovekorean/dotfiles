{ lib, stdenv, fetchurl, makeWrapper, bash, coreutils, curl, fuse3, glibc, openssl, pciutils, libglvnd }:

let
  version = "0.2.29";
in
stdenv.mkDerivation rec {
  pname = "strata-cli";
  inherit version;

  src = fetchurl {
    url = "https://github.com/Niko1221/Strata/releases/download/v${version}/Strata-${version}-linux-x86_64.AppImage";
    sha256 = "sha256-AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA=";
  };

  nativeBuildInputs = [ makeWrapper bash coreutils fuse3 ];
  buildInputs = [ glibc openssl libglvnd pciutils ];

  # AppImage extraction needs FUSE or --appimage-extract-and-run
  # We'll use the extract method
  buildPhase = ''
    chmod +x $src
    mkdir -p squashfs-root
    cd squashfs-root
    $src --appimage-extract
  '';

  installPhase = ''
    mkdir -p $out/bin
    mkdir -p $out/share/strata/components
    
    # Copy the CLI binary
    cp squashfs-root/usr/bin/strata $out/bin/strata
    chmod +x $out/bin/strata
    
    # Copy engine components (shared with GUI)
    cp -r squashfs-root/usr/share/strata/components/* $out/share/strata/components/
    
    # Wrap the binary to set STRATA_COMPONENTS_DIR
    wrapProgram $out/bin/strata \
      --set STRATA_COMPONENTS_DIR $out/share/strata/components \
      --prefix PATH : ${lib.makeBinPath [ bash coreutils curl fuse3 pciutils ]}
  '';

  meta = with lib; {
    description = "Strata LLM inference engine - CLI/Terminal";
    homepage = "https://github.com/Niko1221/Strata";
    license = licenses.mit;
    platforms = [ "x86_64-linux" ];
  };
}
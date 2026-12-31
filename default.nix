{ pkgs ? import <nixpkgs> {} }:
pkgs.stdenvNoCC.mkDerivation {
  pname = "omarchy-panel";
  version = "0.1.0";
  src = pkgs.lib.fileset.toSource {
    root = ./.;
    fileset = pkgs.lib.fileset.unions [ ./shell ./default ./bin ];
  };
  nativeBuildInputs = [ pkgs.makeWrapper ];
  dontBuild = true;
  installPhase = ''
    mkdir -p "$out/bin" "$out/share/omarchy"
    cp -r shell default bin "$out/share/omarchy/"
    patchShebangs "$out/share/omarchy/bin"
    makeWrapper ${pkgs.quickshell}/bin/qs "$out/bin/omarchy-panel" \
      --set OMARCHY_PATH "$out/share/omarchy" \
      --prefix PATH : "$out/share/omarchy/bin:${pkgs.lib.makeBinPath [ pkgs.bash pkgs.coreutils pkgs.fontconfig pkgs.imagemagick ]}" \
      --add-flags "-n -p $out/share/omarchy/shell"
  '';
}

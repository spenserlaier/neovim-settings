{ lib, pkgs, ... }:

let
  isLinux = pkgs.stdenv.hostPlatform.isLinux;

  # Sioyek draws with OpenGL. On Linux, Nix programs get Mesa through
  # targets.genericLinux.gpu, and Mesa cannot drive the proprietary Nvidia
  # driver. Use Mesa's CPU renderer there rather than pinning Nix's Nvidia
  # libraries to the host driver. MuPDF rasterizes pages on the CPU in any
  # case; OpenGL only composites the finished pages.
  linuxSioyek = pkgs.symlinkJoin {
    name = "sioyek-${pkgs.sioyek.version}";
    paths = [ pkgs.sioyek ];
    inherit (pkgs.sioyek) meta;
    nativeBuildInputs = [ pkgs.makeWrapper ];
    postBuild = ''
      wrapProgram "$out/bin/sioyek" \
        --run 'if [ -e /sys/module/nvidia ]; then export LIBGL_ALWAYS_SOFTWARE=1 __GLX_VENDOR_LIBRARY_NAME=mesa; fi'

      # Launch the wrapper by absolute path, since the desktop session's PATH
      # may not include the Nix profile. MuPDF also reads EPUB.
      desktop=share/applications/sioyek.desktop
      rm "$out/$desktop"
      sed \
        -e "s|^Exec=sioyek |Exec=$out/bin/sioyek |" \
        -e "s|^TryExec=.*|TryExec=$out/bin/sioyek|" \
        -e "s|^Icon=.*|Icon=$out/share/pixmaps/sioyek-icon-linux.png|" \
        -e "s|^MimeType=.*|MimeType=application/pdf;application/epub+zip;|" \
        "${pkgs.sioyek}/$desktop" > "$out/$desktop"
    '';
  };

  sioyek = if isLinux then linuxSioyek else pkgs.sioyek;
in
{
  # On macOS, Home Manager copies sioyek.app into ~/Applications/Home Manager Apps.
  home.packages = [ sioyek ];

  # Fedora's running desktop may not include the Nix profile in XDG_DATA_DIRS.
  xdg.dataFile."applications/sioyek.desktop" = lib.mkIf isLinux {
    source = "${sioyek}/share/applications/sioyek.desktop";
  };

  # Make Sioyek the system default, so `open` / `xdg-open` (Yazi, opi, Kitty
  # links) all reach it. The macOS bundle claims only PDF; EPUB keeps the
  # system default there. Failures warn rather than abort activation.
  home.activation.sioyekDefaultViewer =
    lib.hm.dag.entryAfter ([ "linkGeneration" ] ++ lib.optional (!isLinux) "copyApps")
      (
        if isLinux then
          ''
            run ${pkgs.xdg-utils}/bin/xdg-mime default sioyek.desktop \
              application/pdf application/epub+zip \
              || warnEcho "Could not make Sioyek the default PDF and EPUB viewer."
          ''
        else
          ''
            app="$HOME/Applications/Home Manager Apps/sioyek.app"
            if [[ -d "$app" ]]; then
              run /System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister -f "$app" \
                || warnEcho "Could not register $app with Launch Services."
            fi
            run ${lib.getExe pkgs.duti} -s info.sioyek.sioyek com.adobe.pdf all \
              || warnEcho "Could not make Sioyek the default PDF viewer."
          ''
      );
}

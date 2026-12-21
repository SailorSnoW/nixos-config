{
  pkgs,
  ...
}:
{
  fonts = {
    # Fallback Unicode & color emoji fonts for desktop apps
    packages = with pkgs; [
      noto-fonts
      noto-fonts-color-emoji
    ];

    # Crisp RGB subpixel rendering for 27" 1440p IPS (HP OMEN 27q) & 23" 1080p (HP 2311)
    fontconfig = {
      enable = true;
      antialias = true;
      hinting = {
        enable = true;
        style = "slight";
        autohint = false;
      };
      subpixel = {
        rgba = "rgb";
        lcdfilter = "default";
      };
      defaultFonts = {
        sansSerif = [
          "Inter"
          "Noto Sans"
        ];
        serif = [ "Noto Serif" ];
        monospace = [
          "FiraCode Nerd Font Mono Ret"
          "FiraCode Nerd Font Mono"
          "Noto Sans Mono"
        ];
        emoji = [ "Noto Color Emoji" ];
      };
      # Map SemiBold/Bold queries on "FiraCode Nerd Font Mono Ret" to the real SemiBold/Bold faces
      # (Retina only ships a single Regular-weight face under the "Ret" family name).
      # Two identical rules clear both an explicit "Ret" family and the weak fallback added by 52-nixos-default-fonts.conf.
      confPackages = [
        (pkgs.writeTextDir "etc/fonts/conf.d/53-fira-code-retina-bold.conf" ''
          <?xml version="1.0"?>
          <!DOCTYPE fontconfig SYSTEM "urn:fontconfig:fonts.dtd">
          <fontconfig>
            <match target="pattern">
              <test qual="any" name="family">
                <string>FiraCode Nerd Font Mono Ret</string>
              </test>
              <test name="weight" compare="more_eq">
                <const>semibold</const>
              </test>
              <edit name="family" mode="assign" binding="same">
                <string>FiraCode Nerd Font Mono</string>
              </edit>
            </match>
            <match target="pattern">
              <test qual="any" name="family">
                <string>FiraCode Nerd Font Mono Ret</string>
              </test>
              <test name="weight" compare="more_eq">
                <const>semibold</const>
              </test>
              <edit name="family" mode="assign" binding="same">
                <string>FiraCode Nerd Font Mono</string>
              </edit>
            </match>
          </fontconfig>
        '')
      ];
    };
  };
}

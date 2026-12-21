# Helpers shared by the Firefox and Thunderbird modules (not a Home Manager module itself)
{
  lib,
  outputs,
}:
let
  inherit (outputs.lib.constants.theme.palettes) dawn moon;

  # `--rp-<color>` custom properties that switch live with the system color scheme
  paletteCss = lib.concatStringsSep "\n" (
    lib.mapAttrsToList (name: light: "--rp-${name}: light-dark(${light}, ${moon.${name}});") dawn
  );
in
{
  # Read a stylesheet, expanding its palette marker into the Rosé Pine custom properties
  readTheme =
    path:
    builtins.replaceStrings [ "/* @rose-pine-palette@ */" ] [ paletteCss ] (builtins.readFile path);

  # Preferences identical in both applications
  settings = {
    # --- Theme & Live Darkman Switching (Rosé Pine Moon <-> Dawn) ---
    "toolkit.legacyUserProfileCustomizations.stylesheets" = true;
    "svg.context-properties.content.enabled" = true;
    "extensions.activeThemeID" = "default-theme@mozilla.org";
    "layout.css.prefers-color-scheme.content-override" = 2; # Follow OS / darkman portal scheme

    # --- Interaction & Privacy ---
    "browser.download.useDownloadDir" = true;
    "middlemouse.paste" = false;
    "general.autoScroll" = true;
    "privacy.globalprivacycontrol.enabled" = true;

    # --- Telemetry ---
    "datareporting.healthreport.uploadEnabled" = false;
    "datareporting.policy.dataSubmissionEnabled" = false;
    "datareporting.usage.uploadEnabled" = false;
    "toolkit.telemetry.enabled" = false;
    "toolkit.telemetry.unified" = false;
    "toolkit.telemetry.archive.enabled" = false;
    "breakpad.reportURL" = "";

    # --- Wayland, GPU WebRender & Smooth Scrolling (great on 165Hz DP-1) ---
    "gfx.webrender.all" = true;
    "widget.dmabuf.force-enabled" = true;
    "general.smoothScroll" = true;
    "general.smoothScroll.msdPhysics.enabled" = true;

    # Native Nautilus FileChooser, link handoff & darkman color-scheme via XDG Desktop Portals
    "widget.use-xdg-desktop-portal.file-picker" = 1;
    "widget.use-xdg-desktop-portal.mime-handler" = 1;
    "widget.use-xdg-desktop-portal.settings" = 1;

    # --- System Typography & French Locale ---
    "font.default.x-western" = "sans-serif";
    "font.name.sans-serif.x-western" = "Inter";
    "font.name.serif.x-western" = "Noto Serif";
    "font.name.monospace.x-western" = "FiraCode Nerd Font Mono Ret";
    "font.size.monospace.x-western" = 13;
    "intl.locale.requested" = "fr,en-US";
    "intl.accept_languages" = "fr-fr,fr,en-us,en";
    "spellchecker.dictionary" = "fr";
  };
}

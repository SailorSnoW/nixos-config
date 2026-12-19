{
  pkgs,
  ...
}:
{
  security.rtkit.enable = true;

  services = {
    pulseaudio.enable = false;
    pipewire = {
      enable = true;
      alsa = {
        enable = true;
        support32Bit = true;
      };
      pulse.enable = true;

      # Low-latency PipeWire tuning (osu! / Focusrite Scarlett Solo 4th Gen):
      # - Keep clock locked at 48 kHz so mixing 44.1 kHz (osu!, Spotify) and 48 kHz (Discord, Firefox)
      #   never triggers a Scarlett DAC sample-rate resync click/mute.
      # - Lower default quantum from 1024 (~21.3 ms) to 128 (~2.67 ms), with 32..1024 dynamic range.
      extraConfig = {
        pipewire."92-low-latency" = {
          "context.properties" = {
            "clock.power-of-two-quantum" = true;
            "default.clock.rate" = 48000;
            "default.clock.allowed-rates" = [ 48000 ];
            "default.clock.quantum" = 128;
            "default.clock.min-quantum" = 32;
            "default.clock.max-quantum" = 1024;
          };
        };

        pipewire-pulse."92-low-latency" = {
          "pulse.properties" = {
            "pulse.min.req" = "128/48000";
            "pulse.default.req" = "256/48000";
            "pulse.min.frag" = "128/48000";
            "pulse.min.quantum" = "128/48000";
          };
        };

        # Discord Phoenix (`soundshare/src/linux.rs`, PulseAudio client `discord_capture`)
        # passes `attr = NULL` to `pa_stream_connect_record` on PipeWire, causing `pipewire-pulse`
        # to fall back to `pulse.default.frag = 96000/48000` (2 s bursts of 200 x 10 ms blocks)
        # that overflow Discord's bounded soundshare ringbuffer (~30% dropped blocks / cyclic cuts).
        # Clamp its default record fragment to 20 ms (1 Opus frame = 2 x 10 ms blocks).
        pipewire-pulse."93-discord-soundshare" = {
          "pulse.rules" = [
            {
              matches = [
                { "application.name" = "discord_capture"; }
                { "application.process.binary" = "discord_media"; }
              ];
              actions.update-props = {
                "pulse.default.frag" = "960/48000";
              };
            }
          ];
        };

        # Non-FHS ALSA/PipeWire osu! clients (e.g. Wine/osu! stable); osu-lazer-bin runs in a
        # buildFHSEnv sandbox that does not mount /etc/pipewire and is wrapped in gaming.nix.
        client."92-low-latency" = {
          "stream.rules" = [
            {
              matches = [
                { "node.name" = "alsa_playback.osu!"; }
                { "application.name" = "~.*osu!.*"; }
              ];
              actions.update-props = {
                "node.latency" = "64/48000";
              };
            }
          ];
        };
      };

      # Focusrite Scarlett Solo 4th Gen (USB1235:8218, High-Speed 125 us UAC2):
      # Keep the default ALSA UCM HiFi profile (preserving the split mono XLR Mic1 source for Discord),
      # shrink the USB batch ALSA period-size (default 1024 -> 512 period / 512 headroom / ~27 ms total
      # kernel delay) to 128, and disable playback idle-suspend to prevent wake-up pops/latency spikes.
      wireplumber.extraConfig."51-scarlett-low-latency" = {
        "monitor.alsa.rules" = [
          {
            matches = [
              {
                "alsa.components" = "USB1235:8218";
                "media.class" = "Audio/Sink";
              }
            ];
            actions.update-props = {
              "api.alsa.period-size" = 128;
              "api.alsa.headroom" = 0;
              "session.suspend-timeout-seconds" = 0;
            };
          }
          {
            matches = [
              {
                "alsa.components" = "USB1235:8218";
                "node.name" = "~alsa_input\\..*";
              }
            ];
            actions.update-props = {
              "api.alsa.period-size" = 128;
              "api.alsa.headroom" = 0;
            };
          }
        ];
      };
    };
  };

  # Provides the `pw-jack` wrapper without the deprecated global LD_LIBRARY_PATH impurity
  environment.systemPackages = [ pkgs.pipewire.jack ];

  hardware.bluetooth = {
    enable = true;
    # Keep Bluetooth radio off at boot to minimize RF proximity attack surface
    # (toggle on demand from Noctalia Control Center when needed).
    powerOnBoot = false;
  };
}

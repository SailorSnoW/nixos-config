{
  # macOS system defaults - optimized for development
  system.defaults = {
    NSGlobalDomain = {
      # Keyboard
      AppleKeyboardUIMode = 3; # Full keyboard control
      ApplePressAndHoldEnabled = false; # Key repeat instead of accents
      InitialKeyRepeat = 15; # Faster initial key repeat
      KeyRepeat = 2; # Faster key repeat rate
      NSAutomaticCapitalizationEnabled = false;
      NSAutomaticDashSubstitutionEnabled = false;
      NSAutomaticPeriodSubstitutionEnabled = false;
      NSAutomaticQuoteSubstitutionEnabled = false;
      NSAutomaticSpellingCorrectionEnabled = false;

      # Mouse/Trackpad
      AppleShowScrollBars = "WhenScrolling";
      NSScrollAnimationEnabled = true;
      "com.apple.swipescrolldirection" = false; # Natural scrolling disabled
      "com.apple.trackpad.forceClick" = true;
      "com.apple.trackpad.scaling" = 0.875;

      # All apps (open/save panels)
      AppleShowAllExtensions = true;
      AppleShowAllFiles = true;

      # UI
      NSDocumentSaveNewDocumentsToCloud = false;
      NSNavPanelExpandedStateForSaveMode = true;
      NSNavPanelExpandedStateForSaveMode2 = true;
      PMPrintingExpandedStateForPrint = true;
      PMPrintingExpandedStateForPrint2 = true;
      NSWindowResizeTime = 0.001; # Faster window resize
      _HIHideMenuBar = false;
    };

    dock = {
      autohide = true;
      autohide-delay = 0.0;
      autohide-time-modifier = 0.4;
      expose-animation-duration = 0.1;
      tilesize = 48;
      launchanim = false;
      static-only = false;
      show-recents = false;
      show-process-indicators = true;
      orientation = "bottom";
      mru-spaces = false; # Don't rearrange spaces based on recent use
    };

    finder = {
      AppleShowAllExtensions = true;
      AppleShowAllFiles = true;
      ShowStatusBar = true;
      ShowPathbar = true;
      FXDefaultSearchScope = "SCcf"; # Search current folder
      FXEnableExtensionChangeWarning = false;
      FXPreferredViewStyle = "Nlsv"; # List view
      _FXShowPosixPathInTitle = true;
      _FXSortFoldersFirst = true;
    };

    trackpad = {
      Clicking = false; # Tap to click disabled
      TrackpadRightClick = true; # Secondary click with two fingers
      TrackpadThreeFingerDrag = true;
      FirstClickThreshold = 1; # 0=light, 1=medium, 2=firm
      SecondClickThreshold = 1; # Force click threshold: medium
      ActuationStrength = 1; # Haptic feedback strength
    };

    screencapture = {
      location = "~/Pictures/Screenshots";
      type = "png";
      disable-shadow = true;
    };

    spaces = {
      spans-displays = false;
    };

    loginwindow = {
      GuestEnabled = false;
      DisableConsoleAccess = true;
    };

    menuExtraClock = {
      Show24Hour = true;
      ShowSeconds = false;
    };

    CustomUserPreferences = {
      # Xcode - Show build duration
      "com.apple.dt.Xcode" = {
        ShowBuildOperationDuration = true;
      };

      # Terminal - Secure Keyboard Entry
      "com.apple.terminal" = {
        SecureKeyboardEntry = true;
      };

      # Activity Monitor - Show All Processes
      "com.apple.ActivityMonitor" = {
        OpenMainWindow = true;
        IconType = 5;
        ShowCategory = 0;
      };

      # Trackpad advanced settings
      "com.apple.AppleMultitouchTrackpad" = {
        ActuateDetents = 1; # Haptic feedback enabled
        ForceSuppressed = 0; # Force click enabled
      };

      # Prevent .DS_Store on network/USB volumes
      "com.apple.desktopservices" = {
        DSDontWriteNetworkStores = true;
        DSDontWriteUSBStores = true;
      };
    };
  };
}

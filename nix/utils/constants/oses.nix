{
  macos = "macos";
  ios = "ios";
  iossimulator = "iossimulator";
  # tvOS (SuperViewer): cross files are cross-files/tvos*-arm64.ini.
  # Not in nix/utils/targets yet, so nothing builds for tvOS until it's added.
  tvos = "tvos";
  tvossimulator = "tvossimulator";
}

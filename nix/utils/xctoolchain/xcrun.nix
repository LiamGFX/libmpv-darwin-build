{
  pkgs ? import ../default/pkgs.nix,
}:

# A stand-in for Apple's xcrun inside the Nix sandbox, for mpv's Swift build
# on macOS (SuperViewer, sv9). mpv's meson.build asks xcrun three things and
# nothing else: where swiftc is ("-find swiftc"), and through
# TOOLS/macos-sdk-version.py the macOS SDK's path and version. The real
# xcrun isn't reachable in the sandbox, so this answers from the Xcode the
# build uses (pkgs.darwin.xcode, see nix/overlays/xcode.nix). Anything else
# fails loudly, so a new question from a newer mpv shows in the log.

let
  developer = "${pkgs.darwin.xcode}/Contents/Developer";
  toolchain = "${developer}/Toolchains/XcodeDefault.xctoolchain/usr/bin";
  sdk = "${developer}/Platforms/MacOSX.platform/Developer/SDKs/MacOSX.sdk";
in

pkgs.writeShellScriptBin "xcrun" ''
  case "$*" in
    "-find swiftc" | "--find swiftc") echo "${toolchain}/swiftc" ;;
    "-find swift" | "--find swift") echo "${toolchain}/swift" ;;
    "--sdk macosx --show-sdk-path") echo "${sdk}" ;;
    "--sdk macosx --show-sdk-version")
      # SDKSettings.json's "Version" (e.g. 15.1), the same value xcrun gives.
      ${pkgs.python3}/bin/python3 -c 'import json,sys; print(json.load(open(sys.argv[1]))["Version"])' \
        "${sdk}/SDKSettings.json"
      ;;
    *)
      echo "xcrun stand-in (nix/utils/xctoolchain/xcrun.nix): unsupported: $*" >&2
      exit 1
      ;;
  esac
''

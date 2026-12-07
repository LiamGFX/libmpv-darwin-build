{
  pkgs ? import ../../utils/default/pkgs.nix,
  os ? import ../../utils/default/os.nix,
  arch ? pkgs.callPackage ../../utils/default/arch.nix { },
  variant ? import ../../utils/default/variant.nix,
  flavor ? import ../../utils/default/flavor.nix,
}:

let
  name = "xcframeworks";
  version = import ../../utils/version/default.nix { inherit pkgs; };
  pname = import ../../utils/name/output.nix name;
  oses = import ../../utils/constants/oses.nix;
  archs = import ../../utils/constants/archs.nix;
  callPackage = pkgs.lib.callPackageWith {
    inherit
      pkgs
      arch
      variant
      flavor
      ;
  };
  xctoolchainXcodebuild = callPackage ../../utils/xctoolchain/xcodebuild.nix { };
  frameworks =
    if os == oses.ios then
      [
        (callPackage ../mk-out-frameworks/default.nix { os = oses.ios; })
        (callPackage ../mk-out-frameworks/default.nix { os = oses.iossimulator; })
      ]
    # tvOS (SuperViewer): device + simulator, like iOS.
    else if os == oses.tvos then
      [
        (callPackage ../mk-out-frameworks/default.nix { os = oses.tvos; })
        (callPackage ../mk-out-frameworks/default.nix { os = oses.tvossimulator; })
      ]
    else if os == oses.macos then
      [
        (callPackage ../mk-out-frameworks/default.nix { os = oses.macos; })
      ]
    else
      abort "Os ${os} is not supported";

  # SuperViewer (Dec 6): FFmpeg's public headers next to the xcframeworks
  # (include/), so app code can call libavfilter directly (HRIR on AVPlayer,
  # SuperViewer2's sv_avplayer pod); the frameworks carry no headers of their
  # own (see mk-out-frameworks' TODO). From the device build, arm64 for
  # universal, as mpv's headers are: the public API is the same in every
  # slice. The same FFmpeg derivation the libraries come from, so headers
  # and libraries always match.
  ffmpeg = callPackage ../mk-pkg-ffmpeg/default.nix {
    inherit os;
    arch = if arch == archs.universal then archs.arm64 else arch;
  };
in

pkgs.stdenvNoCC.mkDerivation {
  name = "${pname}-${os}-${arch}-${variant}-${flavor}-${version}";
  pname = pname;
  inherit version;
  enableParallelBuilding = true;
  nativeBuildInputs = [
    xctoolchainXcodebuild
  ];
  dontUnpack = true;
  buildPhase = ''
    mkdir ./build

    FRAMEWORKS="${pkgs.lib.concatStringsSep " " frameworks}"
    echo $FRAMEWORKS
    read -a FRAMEWORKS <<< "$FRAMEWORKS"

    for FRAMEWORK in ''${FRAMEWORKS[0]}/*.framework; do
      FRAMEWORK_NAME=$(basename $FRAMEWORK)
      FRAMEWORK_BASENAME=$(basename $FRAMEWORK .framework)
      echo $FRAMEWORK_NAME

      XCODEBUILD_CMD="xcodebuild -verbose -create-xcframework"

      for FRAMEWORKS_DIR in ''${FRAMEWORKS[@]}; do
        if [ -d $FRAMEWORKS_DIR/$FRAMEWORK_NAME ]; then
          XCODEBUILD_CMD+=" -framework $FRAMEWORKS_DIR/$FRAMEWORK_NAME"
        else
          echo "Error: $FRAMEWORK_NAME not found in $FRAMEWORKS_DIR" 2> /dev/stderr
          exit 1
        fi
      done

      XCODEBUILD_CMD+=" -output ./build/$FRAMEWORK_BASENAME.xcframework"

      echo $XCODEBUILD_CMD
      eval "$XCODEBUILD_CMD"
    done

    mkdir -p ./build/include
    cp -r ${ffmpeg}/include/. ./build/include/
  '';
  installPhase = ''
    cp -r ./build $out
  '';
}

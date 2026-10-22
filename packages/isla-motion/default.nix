# isla-motion: the Isla.Motion QML module, the C++ engine of shell/ui/Spring.qml.
# NativeSpring is a C++ plugin so the springs step without JavaScript.
# flake.nix builds it with Isla's Qt scope for Quickshell's wrapper and with
# the consumer's Qt for qmllint, which only reads its qmldir and qmltypes.
{
  lib,
  stdenv,
  cmake,
  ninja,
  qt6,
}:

stdenv.mkDerivation {
  pname = "isla-motion";
  version = "1.0";

  src = lib.fileset.toSource {
    root = ./.;
    fileset = lib.fileset.unions [
      ./CMakeLists.txt
      ./src
    ];
  };

  nativeBuildInputs = [
    cmake
    ninja
  ];
  buildInputs = [
    qt6.qtbase
    qt6.qtdeclarative
  ];
  dontWrapQtApps = true;

  cmakeFlags = [ (lib.cmakeFeature "QML_INSTALL_DIR" qt6.qtbase.qtQmlPrefix) ];
}

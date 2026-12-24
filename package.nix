{
  lib,
  stdenv,
  fetchFromGitHub,
  meson,
  ninja,
  pkg-config,
  glib,
  gusb,
  libusb1,
  mbedtls,
  opencv,
  openssl,
  zlib,
}:

stdenv.mkDerivation {
  pname = "libfprint-goodix-5125";
  version = "0-unstable-2026-12-20";

  src = fetchFromGitHub {
    owner = "Rockytkg";
    repo = "goodix-linux-27c6-5125";
    rev = "594ef2f99ab3c3ad038e453c46eece36d6dca107";
    hash = "sha256-DbwkmP0rpxnbaAwqh2LgFbxOdCvd6ogm16MBwxMLtsU=";
  };

  patches = [
    ./patches/psk-write-opt-in.patch
    ./patches/psk-preserve-windows-record.patch
  ];

  # Without this header the driver compiles out its erase/flash code and only
  # compares firmware versions (see src/goodix_fwupdate.c).
  postPatch = ''
    rm include/goodix_fw.h firmware/st411sec_app.bin
  '';

  nativeBuildInputs = [
    glib # glib-mkenums
    meson
    ninja
    pkg-config
  ];

  buildInputs = [
    glib
    gusb
    libusb1
    mbedtls
    opencv
    openssl
    zlib
  ];

  # Upstream's offline tests: image processing, capture, framing, geometry.
  doCheck = true;
  checkPhase = ''
    runHook preCheck
    make -C .. check
    runHook postCheck
  '';

  # Upstream's meson.build has no install rules.
  installPhase = ''
    runHook preInstall
    install -Dm755 libfprint-2.so.2 -t $out/lib
    runHook postInstall
  '';

  # Fail the build if a future bump brings the flashing code back.
  doInstallCheck = true;
  installCheckPhase = ''
    runHook preInstallCheck
    if grep -q "refusing to flash" $out/lib/libfprint-2.so.2; then
      echo "firmware flashing code is present in the build" >&2
      exit 1
    fi
    grep -q GOODIX_ALLOW_PSK_WRITE $out/lib/libfprint-2.so.2
    runHook postInstallCheck
  '';

  meta = {
    description = "Private libfprint build for the Goodix 27c6:5125 fingerprint reader, without firmware flashing";
    homepage = "https://github.com/Rockytkg/goodix-linux-27c6-5125";
    license = with lib.licenses; [
      gpl2Plus
      lgpl21Plus
    ];
    platforms = [ "x86_64-linux" ];
  };
}

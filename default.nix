{
  lib,
  stdenv,
  fetchFromGitHub,
  pkg-config,
  cmake,
  ninja,
  python311,
  qtshadertools,
  rustPlatform,
  cargo,
  rustc,
  tdlib,
  tg_owt,
  qtbase,
  qtsvg,
  qtwayland,
  kcoreaddons,
  lz4,
  xxhash,
  ffmpeg,
  protobuf,
  openal-soft,
  minizip-ng-compat,
  range-v3,
  tl-expected,
  hunspell,
  gobject-introspection,
  rnnoise,
  microsoft-gsl,
  boost,
  ada,
  pango,
  libpulseaudio,
  enchant_2,
  tlottie,
  tinyasr,
  tinylid,
  tmath,
  tmarkdown,
  libfido2,
  libavif ? null,
  libheif ? null,
  libjxl ? null,
  libicns ? null,
  wallet-engine,
  apple-sdk_15 ? null,
  swift ? null,
  nix-update-script,
  git,
  qtimageformats,
  kimageformats,
  wrapGAppsHook3 ? null,
  wrapQtAppsHook,
  geoclue2 ? null,
  glib-networking ? null,
  webkitgtk_4_1 ? null,
  withWebkit ? stdenv.hostPlatform.isLinux,
}:

let
  # Python 3.11 packages in recent nixpkgs may be marked broken through their
  # test/doc-only dependencies (e.g. sphinx), so skip checks and docs for the
  # runtime environment packages.
  pythonPkgs = python311.override {
    self = pythonPkgs;
    packageOverrides =
      pyfinal: pyprev:
      lib.mapAttrs (
        name: pkg:
        if lib.isDerivation pkg && pkg ? overrideAttrs then
          pkg.overrideAttrs (old: {
            doCheck = false;
            doInstallCheck = false;
            checkInputs = [ ];
            nativeCheckInputs = [ ];
            installCheckInputs = [ ];
            nativeInstallCheckInputs = [ ];
            nativeBuildInputs = lib.filter (x: !(lib.hasInfix "sphinx" (x.name or ""))) (
              old.nativeBuildInputs or [ ]
            );
            outputs = lib.remove "doc" (old.outputs or [ "out" ]);
          })
        else
          pkg
      ) pyprev;
  };

  pythonEnv = pythonPkgs.withPackages (
    ps: with ps; [
      beautifulsoup4
      certifi
      h2
      httpx
      lxml
      packaging
      pillow
      pyyaml
      requests
    ]
  );
  pythonSitePackages = "${pythonEnv}/lib/${pythonEnv.libPrefix}/site-packages";

  installPythonRuntime = src: runtimeDir: ''
    mkdir -p ${runtimeDir}/python/extera ${runtimeDir}/python/tgws
    cp -r --no-preserve=mode ${src}/Telegram/SourceFiles/exd/python/. ${runtimeDir}/python/extera/
    cp -r --no-preserve=mode ${src}/Telegram/SourceFiles/exd/tgws/. ${runtimeDir}/python/tgws/
    chmod -R u+w ${runtimeDir}/python/extera ${runtimeDir}/python/tgws
    ln -s ${pythonEnv}/bin ${runtimeDir}/python/bin
    ln -s ${pythonSitePackages} ${runtimeDir}/python/site-packages
    ln -s ${pythonSitePackages} ${runtimeDir}/python/tgws/lib
    mkdir -p ${runtimeDir}/python311
    ln -s ${pythonEnv}/lib ${runtimeDir}/python311/lib
  '';

  unwrapped = stdenv.mkDerivation (finalAttrs: {
    pname = "exDesktop-unwrapped";
    version = "7.5.3.1";

    src = fetchFromGitHub {
      owner = "metawka";
      repo = "exDesktop";
      rev = "6f975dd42b03b012fa8c62be7e5ca176c907331a";
      hash = "sha256-nFVggAP4Np5MoulEjXTgefxyjteLggKRzpTWRyvQZKM=";
      fetchSubmodules = true;
    };

    cargoRoot = "Telegram/ThirdParty/twidget/rust";

    cargoDeps = rustPlatform.fetchCargoVendor {
      inherit (finalAttrs)
        pname
        version
        src
        cargoRoot
        ;
      hash = "sha256-NAjFvRuwebJ3sWVNhnEfyzBa3i8MTFG3lHJ7f3Keqb4=";
    };

    nativeBuildInputs = [
      pkg-config
      cargo
      rustc
      rustPlatform.cargoSetupHook
      cmake
      ninja
      pythonPkgs
      qtshadertools
      git
    ]
    ++ lib.optionals stdenv.hostPlatform.isLinux [
      gobject-introspection
    ]
    ++ lib.optionals stdenv.hostPlatform.isDarwin [
      swift
    ];

    buildInputs = [
      pythonPkgs
      qtbase
      qtsvg
      lz4
      xxhash
      ffmpeg
      openal-soft
      minizip-ng-compat
      range-v3
      tl-expected
      rnnoise
      tg_owt
      microsoft-gsl
      boost
      ada
      libfido2
      (tdlib.override { tde2eOnly = true; })
      tlottie
      tinyasr
      tinylid
      tmath
      tmarkdown
      wallet-engine
    ]
    ++ lib.optionals stdenv.hostPlatform.isLinux [
      protobuf
      qtwayland
      kcoreaddons
      hunspell
      pango
      libpulseaudio
    ]
    ++ lib.optionals stdenv.hostPlatform.isDarwin [
      apple-sdk_15
      libicns
      libavif
      libheif
      libjxl
    ];

    dontWrapQtApps = true;

    cmakeFlags = [
      # We're allowed to use the API ID of the Snap package:
      (lib.cmakeFeature "TDESKTOP_API_ID" "611335")
      (lib.cmakeFeature "TDESKTOP_API_HASH" "d524b414d21f4d37f08684c1df41ac9c")
      (lib.cmakeFeature "DESKTOP_APP_USE_PACKAGED" "ON")
      (lib.cmakeFeature "DESKTOP_APP_DISABLE_AUTOUPDATE" "ON")
      (lib.cmakeFeature "DESKTOP_APP_DISABLE_CRASH_REPORTS" "ON")
    ]
    ++ lib.optionals stdenv.hostPlatform.isDarwin [
      (lib.cmakeFeature "CMAKE_Swift_COMPILER_TARGET" stdenv.hostPlatform.swift.triple)
    ];

    installPhase = lib.optionalString stdenv.hostPlatform.isDarwin ''
      runHook preInstall

      mkdir -p $out/Applications
      cp -r ${finalAttrs.meta.mainProgram}.app $out/Applications
      ln -sr $out/{Applications/${finalAttrs.meta.mainProgram}.app/Contents/MacOS,bin}

      runHook postInstall
    '';

    postInstall =
      lib.optionalString stdenv.hostPlatform.isLinux (installPythonRuntime finalAttrs.src "$out/bin")
      + lib.optionalString stdenv.hostPlatform.isDarwin (
        installPythonRuntime finalAttrs.src "$out/Applications/${finalAttrs.meta.mainProgram}.app/Contents/MacOS"
      );

    passthru = {
      inherit tg_owt;
      updateScript = nix-update-script { };
    };

    meta = {
      description = "Modified cross-platform Telegram Desktop client with Material Design 3, plugins, and AyuGram features";
      longDescription = ''
        exDesktop is a modified cross-platform Telegram Desktop client with
        extended customization, Material Design 3, a compatible plugin system,
        and AyuGram features.
      '';
      homepage = "https://github.com/metawka/exDesktop";
      changelog = "https://github.com/metawka/exDesktop/blob/${finalAttrs.src.rev}/changelog.txt";
      license = lib.licenses.gpl3Only;
      maintainers = with lib.maintainers; [ ];
      platforms = lib.platforms.linux;
      mainProgram = "Telegram";
    };
  });
in
stdenv.mkDerivation (finalAttrs: {
  pname = "exDesktop";
  inherit (unwrapped) version meta passthru;
  inherit unwrapped;

  nativeBuildInputs = [
    wrapQtAppsHook
  ]
  ++ lib.optionals withWebkit [
    wrapGAppsHook3
  ];

  buildInputs = [
    qtbase
    qtimageformats
    qtsvg
  ]
  ++ lib.optionals stdenv.hostPlatform.isLinux [
    kimageformats
    qtwayland
  ]
  ++ lib.optionals withWebkit [
    glib-networking
  ];

  qtWrapperArgs = lib.optionals stdenv.hostPlatform.isLinux [
    "--prefix"
    "LD_LIBRARY_PATH"
    ":"
    (lib.makeLibraryPath (
      [
        geoclue2
        enchant_2
        libpulseaudio
      ]
      ++ lib.optionals withWebkit [
        webkitgtk_4_1
      ]
    ))
  ];

  dontUnpack = true;
  dontWrapGApps = true;
  dontWrapQtApps = true;

  installPhase = ''
    runHook preInstall
    cp -r "$unwrapped" "$out"
    runHook postInstall
  '';

  preFixup = lib.optionalString (stdenv.hostPlatform.isLinux && withWebkit) ''
    qtWrapperArgs+=("''${gappsWrapperArgs[@]}")
  '';

  postFixup =
    lib.optionalString stdenv.hostPlatform.isDarwin ''
      wrapQtApp "$out/Applications/${finalAttrs.meta.mainProgram}.app/Contents/MacOS/${finalAttrs.meta.mainProgram}"
    ''
    + lib.optionalString stdenv.hostPlatform.isLinux ''
      wrapQtApp "$out/bin/${finalAttrs.meta.mainProgram}"
      substituteInPlace $out/share/dbus-1/services/* \
        --replace-fail "$unwrapped" "$out"
    '';
})

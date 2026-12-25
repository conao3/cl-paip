{
  description = "A flake for paip";
  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixpkgs-unstable";
    flake-parts.url = "github:hercules-ci/flake-parts";
  };
  outputs = inputs@{ flake-parts, ... }:
    flake-parts.lib.mkFlake { inherit inputs; } {
      imports = [ flake-parts.flakeModules.easyOverlay ];
      systems = [ "x86_64-linux" "aarch64-darwin" ];
      perSystem = { config, final, pkgs, lib, system, ... }:
        let
          ############ Settings ############
          ## Project name
          pname = "paip";
          ## Source directory
          src = ./.;
          ## Dependencies
          lispLibs = lisp: with lisp.pkgs; [ fiveam ];
          ## Non-Lisp dependencies
          nativeLibs = with pkgs; [ ];
          ## Supported Lisp implementations
          lispImpls = [
            "abcl"
            "sbcl"
            "ecl"
            "ccl"
            "clisp"
            "cmucl_binary"
            "clasp-common-lisp"
          ];
          ##################################
          systems = let
            asd = builtins.readFile (src + "/${pname}.asd");
            res = builtins.split ''defsystem[[:space:]]*([^[:space:]]*)'' asd;
            odd = n: lib.trivial.mod n 2 == 1;
            sys1 = lib.lists.flatten (lib.lists.ifilter0 (i: v: odd i) res);
            sys2 = builtins.map (s: builtins.replaceStrings [''"'' "#:" ":"] ["" "" ""] s) sys1;
          in sys2;
          versions = let
            asd = builtins.readFile (src + "/${pname}.asd");
            res = builtins.split '':version[[:space:]]*([^[:space:]]*)'' asd;
            odd = n: lib.trivial.mod n 2 == 1;
            ver1 = lib.lists.flatten (lib.lists.ifilter0 (i: v: odd i) res);
            ver2 = builtins.map (s: builtins.replaceStrings [''"''] [""] s) ver1;
          in ver2;
          version = builtins.head versions;
          isAvailable = impl:
            let lisp = pkgs.${impl};
            in (builtins.tryEval lisp).success
            && (builtins.elem system lisp.meta.platforms)
            && (!lisp.meta.broken);
          availableLispImpls = builtins.filter isAvailable lispImpls;
          LD_LIBRARY_PATH = pkgs.lib.makeLibraryPath nativeLibs;
          unbundledPackage = { lisp, evalFlag, extraArgs }: rec {
            mainLib = lisp.buildASDFSystem {
              inherit pname version src systems nativeLibs;
              lispLibs = lispLibs lisp;
            };
            lisp' = lisp.withPackages (ps: [ mainLib ]) // {
              inherit (lisp) meta;
            };
            mainExe = pkgs.writeShellScriptBin pname ''
              export LD_LIBRARY_PATH=${LD_LIBRARY_PATH}
              ${lisp'}/bin/${lisp'.meta.mainProgram} ${extraArgs} ${evalFlag} '(require "asdf")' ${evalFlag} "$(cat <<EOF
                (let* ((component (progn (asdf:load-system :${pname})
                                         (asdf:find-system :${pname})))
                       (entry-point (asdf/system:component-entry-point component))
                       (function (uiop:ensure-function entry-point)))
                  (funcall function)
                  (quit))
              EOF
              )" -- "$@"
            '';
            testExe = pkgs.writeShellScriptBin "${pname}-test" ''
              export LD_LIBRARY_PATH=${LD_LIBRARY_PATH}
              ${lisp'}/bin/${lisp'.meta.mainProgram} ${extraArgs} ${evalFlag} '(require "asdf")' ${evalFlag} "$(cat <<EOF
                (uiop:quit
                  (handler-case (progn (asdf:test-system :${pname}) 0)
                    (error (c)
                      (format *error-output* "~a~%" c)
                      1)))
              EOF
              )" -- "$@"
            '';
          };
          bundledPackage = { lisp, evalFlag, extraArgs }: rec {
            mainLib = lisp.buildASDFSystem {
              inherit pname version src systems nativeLibs;
              lispLibs = lispLibs lisp;
            };
            lisp' = lisp.withPackages (ps: [ mainLib ]) // {
              inherit (lisp) meta;
            };
            mainRaw = pkgs.stdenv.mkDerivation {
              inherit pname version src;
              meta.mainProgram = pname;
              dontStrip = true;
              installPhase = ''
                export HOME=$TMPDIR
                export LD_LIBRARY_PATH=${LD_LIBRARY_PATH}
                ${lisp'}/bin/${lisp'.meta.mainProgram} ${extraArgs} ${evalFlag} '(require "asdf")' ${evalFlag} "$(cat <<EOF
                  (let ((system (asdf:find-system :${pname})))
                    (setf (asdf/system:component-build-pathname system) #p"$out/bin/${pname}")
                    (asdf:make :${pname})
                    (quit))
                EOF
                )" -- "$@"
              '';
            };
            mainExe = pkgs.writeShellScriptBin pname ''
              export LD_LIBRARY_PATH=${LD_LIBRARY_PATH}
              exec ${mainRaw}/bin/${pname} "$@"
            '';
            testExe = pkgs.writeShellScriptBin "${pname}-test" ''
              export LD_LIBRARY_PATH=${LD_LIBRARY_PATH}
              ${lisp'}/bin/${lisp'.meta.mainProgram} ${extraArgs} ${evalFlag} '(require "asdf")' ${evalFlag} "$(cat <<EOF
                (uiop:quit
                  (handler-case (progn (asdf:test-system :${pname}) 0)
                    (error (c)
                      (format *error-output* "~a~%" c)
                      1)))
              EOF
              )" -- "$@"
            '';
          };
          coverage-sbcl = let
            lisp = pkgs.sbcl.withPackages (ps: lispLibs pkgs.sbcl) // {
              inherit (pkgs.sbcl) meta;
            };
            program = pkgs.writeShellScriptBin "${pname}-coverage" ''
              export CL_SOURCE_REGISTRY=$PWD
              # An empty cache makes ASDF compile every project file with coverage
              # and keeps instrumented files out of the user cache.
              XDG_CACHE_HOME=$(mktemp -d) || exit 1
              export XDG_CACHE_HOME
              trap 'rm -rf "$XDG_CACHE_HOME"' EXIT
              ${lisp}/bin/${lisp.meta.mainProgram} --noinform --disable-debugger <<EOF
                (require "asdf")
                (require :sb-cover)
                (declaim (optimize sb-cover:store-coverage-data))
                (asdf:load-system :${pname})
                (declaim (optimize (sb-cover:store-coverage-data 0)))
                (asdf:test-system :${pname})
                (sb-cover:report "coverage/")
              EOF
            '';
          in {
            type = "app";
            meta.description = "Run the ${pname} tests with sbcl and write the coverage report to coverage/";
            inherit program;
          };
          recipe = {
            sbcl = bundledPackage {
              lisp = pkgs.sbcl;
              evalFlag = "--eval";
              extraArgs = "--noinform --disable-debugger";
            };
            ccl = bundledPackage {
              lisp = pkgs.ccl;
              evalFlag = "--eval";
              extraArgs = "--quiet";
            };
            clisp = unbundledPackage {
              lisp = pkgs.clisp;
              evalFlag = "-x";
              extraArgs = "--quiet";
            };
            ecl = unbundledPackage {
              lisp = pkgs.ecl;
              evalFlag = "--eval";
              extraArgs = "";
            };
            cmucl_binary = unbundledPackage {
              lisp = pkgs.cmucl_binary;
              evalFlag = "-eval";
              extraArgs = "-quiet";
            };
            abcl = unbundledPackage {
              lisp = pkgs.abcl;
              evalFlag = "--eval";
              extraArgs = "--noinform";
            };
            clasp-common-lisp = unbundledPackage {
              lisp = pkgs.clasp-common-lisp;
              evalFlag = "--eval";
              extraArgs = "--noinform";
            };
          };
          apps = impl: [
            {
              name = "main-" + impl;
              value = {
                type = "app";
                meta.description = "Run ${pname} with ${impl}";
                program = recipe.${impl}.mainExe;
              };
            }
            {
              name = "test-" + impl;
              value = {
                type = "app";
                meta.description = "Run the ${pname} tests with ${impl}";
                program = recipe.${impl}.testExe;
              };
            }
          ];
          packages = impl: [
            {
              name = "main-" + impl;
              value = recipe.${impl}.mainExe;
            }
            {
              name = "lib-" + impl;
              value = recipe.${impl}.mainLib;
            }
          ];
          devPackages = impl:
            pkgs.${impl}.withPackages (ps: lispLibs pkgs.${impl});
          overlays = impl: {
            ${impl} = if isAvailable impl then
              pkgs.${impl}.withOverrides
              (self: super: { ${pname} = config.packages."lib-${impl}"; })
            else
              pkgs.${impl};
            "${pname}-${impl}" = config.packages."main-${impl}" or (throw
              "${pname}: ${impl} is not available on ${system}");
          };
        in {
          # The attribute names must not depend on pkgs: Nixpkgs needs them to
          # evaluate any package, including the Lisp implementations.
          overlayAttrs = lib.mergeAttrsList (builtins.map overlays lispImpls);
          checks = lib.optionalAttrs (isAvailable "sbcl") {
            overlay-sbcl = let
              lisp = final.sbcl.withPackages (ps: [ ps.${pname} ]);
            in pkgs.runCommand "${pname}-overlay-sbcl" { } ''
              export HOME=$TMPDIR
              ${final."${pname}-sbcl"}/bin/${pname} 10 > actual
              ${lisp}/bin/sbcl --noinform --non-interactive \
                --eval '(require "asdf")' \
                --eval '(asdf:load-system :${pname})' \
                --eval '(format t "~&lib: ~a~%" (uiop:symbol-call :${pname} :fib 10))' \
                >> actual
              grep -qxF 'fib(10) = 55' actual
              grep -qxF 'lib: 55' actual
              touch $out
            '';
          };
          devShells.default = pkgs.mkShell {
            inherit LD_LIBRARY_PATH;
            shellHook = ''
              export CL_SOURCE_REGISTRY=$PWD
            '';
            packages = builtins.map devPackages availableLispImpls;
          };
          packages = builtins.listToAttrs
            (builtins.concatMap packages availableLispImpls);
          apps =
            builtins.listToAttrs (builtins.concatMap apps availableLispImpls)
            // lib.optionalAttrs (isAvailable "sbcl") {
              coverage-sbcl = coverage-sbcl;
            };
        };
    };
}

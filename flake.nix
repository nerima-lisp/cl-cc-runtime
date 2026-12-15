{
  description = "cl-cc runtime library: rt-* primitives, GC, heap, frame, value codec, and concurrency";

  inputs = {
    # nixos-unstable, not nixpkgs-unstable: it advances only after the NixOS
    # release tests pass, so it is less likely to land a broken build.
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

    # The org's shared Nix/ASDF-derivation library. One `mkPackageFlake` call
    # below generates this repository's whole packages/checks/apps/devShells/
    # formatter/overlays output table, so it cannot drift from the other 20
    # repositories the way the ~320-line hand-rolled version of this file
    # used to.
    cl-nix-forge = {
      url = "github:nerima-lisp/cl-nix-forge/v0.8.0";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.orgsite.follows = "orgsite";
    };

    # Renders docs/ into the site that `packages.docs` builds.
    orgsite = {
      url = "github:nerima-lisp/orgsite/v0.1.0";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Every sibling is pinned to a release tag. A bare
    # `github:nerima-lisp/cl-log-kit` follows that repository's default branch,
    # so an upstream push to main would break this repository's CI without
    # anything changing here.
    #
    # `inputs.nixpkgs.follows` is on every input: without it each one locks its
    # own nixpkgs, which inflates flake.lock and rebuilds SBCL once per copy.
    # `inputs.cl-nix-forge.follows` is on every sibling that itself takes a
    # cl-nix-forge input: without it, two different cl-nix-forge revisions'
    # `ancestry` shapes can disagree and the dependency walk in
    # `lib/core/dedup.nix` fails with "attribute 'ancestry' missing" trying to
    # merge a subtree built by the other one.
    # cl-weave, cl-log-kit and cl-observability-kit are the exception: their
    # tags still pass the pre-orgsite `docs` arguments to
    # `mkPackageFlake`, which this repository's cl-nix-forge v0.8.0 rejects, so
    # each keeps its own pin.
    #
    # cl-boundary-kit is NOT listed here even though cl-process-kit's own
    # `.asd` depends on it: cl-process-kit's own package output already
    # carries its build of cl-boundary-kit in its dependency closure
    # (`ancestry`), and `lispDerivation`'s registry walk is transitive, so
    # listing cl-process-kit as a `lispDependencies` entry below is
    # sufficient -- see cl-process-kit's own flake.nix, where cl-boundary-kit
    # is built once and threaded through, never re-derived by a downstream
    # consumer.
    cl-weave = {
      url = "github:nerima-lisp/cl-weave/v1.7.0";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    cl-log-kit = {
      url = "github:nerima-lisp/cl-log-kit/v2.2.0";
      inputs.nixpkgs.follows = "nixpkgs";
      # Both ASDF dependencies must resolve the same system name.
      inputs.cl-concurrent-kit.follows = "cl-observability-kit/cl-concurrent-kit";
      # Same reason: cl-log-kit's own pin is cl-date-kit v0.3.0, but
      # cl-resilience-kit requires 1.0.0, and ASDF takes whichever copy the
      # registry lists first.
      inputs.cl-date-kit.follows = "cl-observability-kit/cl-date-kit";
    };
    cl-json-kit = {
      url = "github:nerima-lisp/cl-json-kit/v1.2.0";
      inputs.nixpkgs.follows = "nixpkgs";
      # No `cl-nix-forge.follows`: this tag predates cl-json-kit's own
      # migration to mkPackageFlake, so its flake.nix declares no
      # cl-nix-forge input of its own to redirect.
    };
    cl-process-kit = {
      url = "github:nerima-lisp/cl-process-kit/v3.4.4";
      inputs.cl-concurrent-kit.follows = "cl-resilience-kit/cl-concurrent-kit";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.cl-nix-forge.follows = "cl-nix-forge";
    };

    # The 2026-08-01 uiop->cl-host-kit org migration's real (non-test)
    # dependency. Already on mkPackageFlake upstream, so this follows the
    # same `packages.${system}` shape as cl-log-kit/cl-process-kit above
    # rather than cl-json-kit's fromDerivation leaf-wrapping.
    cl-host-kit = {
      url = "github:nerima-lisp/cl-host-kit/v0.3.1";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.cl-nix-forge.follows = "cl-nix-forge";
    };

    cl-observability-kit = {
      url = "github:nerima-lisp/cl-observability-kit/v1.1.0";
      inputs.cl-concurrent-kit.follows = "cl-resilience-kit/cl-concurrent-kit";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.cl-weave.follows = "cl-weave";
      inputs.cl-log-kit.follows = "cl-log-kit";
      inputs.treefmt-nix.follows = "treefmt-nix";
    };
    cl-deflate-kit = {
      url = "github:nerima-lisp/cl-deflate-kit/v0.5.0";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.cl-weave.follows = "cl-weave";
    };
    cl-crypto-kit = {
      url = "github:nerima-lisp/cl-crypto-kit/v0.2.1";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.cl-weave.follows = "cl-weave";
    };
    cl-resilience-kit = {
      url = "github:nerima-lisp/cl-resilience-kit/v2.0.0";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.cl-nix-forge.follows = "cl-nix-forge";
      inputs.cl-weave.follows = "cl-weave";
      inputs.treefmt-nix.follows = "treefmt-nix";
    };

    treefmt-nix = {
      url = "github:numtide/treefmt-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs =
    {
      self,
      nixpkgs,
      cl-nix-forge,
      orgsite,
      cl-weave,
      cl-log-kit,
      cl-json-kit,
      cl-process-kit,
      cl-host-kit,
      cl-observability-kit,
      cl-deflate-kit,
      cl-crypto-kit,
      cl-resilience-kit,
      treefmt-nix,
    }:
    let
      systems = [
        "x86_64-linux"
        "aarch64-darwin"
      ];
    in
    # `mkPackageFlake` spans systems -- it obtains a `pkgs` and its own
    # cl-nix-forge instance per entry in `systems` -- so the per-system `lib`
    # this function is taken from contributes nothing but the function itself.
    cl-nix-forge.lib.${builtins.head systems}.mkPackageFlake {
      inherit self systems nixpkgs;

      pname = "cl-cc-runtime";

      # Single source of truth for the version: the `:version` form in
      # cl-cc-runtime.asd. A release edits that one line and the packages, the
      # docs site and release.yml's tag check all follow. There is
      # deliberately no `version` argument to pass.
      asd = ./cl-cc-runtime.asd;

      # Spelled out rather than left to the documented default of `self`,
      # because that default does not evaluate: a flake's `self` is an
      # attrset carrying an `outPath`, and `lib.fileset` refuses a
      # string-like value for its root. `./.` is the same directory as a
      # path literal.
      root = ./.;
      sourceInclude = [
        ./t/export-surface.txt
        ./include/cl-cc.h
      ];

      meta = {
        description = "cl-cc runtime library: rt-* primitives, GC, heap, frame, value codec, and concurrency";
        homepage = "https://github.com/nerima-lisp/cl-cc-runtime";
        license = nixpkgs.lib.licenses.mit;
        platforms = nixpkgs.lib.platforms.unix;
      };

      # Real runtime dependencies (see cl-cc-runtime.asd's `:depends-on`):
      # each sibling's own flake builds its ASDF system, so this is an
      # ordinary `lispDependencies` entry rather than a hand-rolled registry
      # string.
      #
      # cl-log-kit v2.0.0 and cl-process-kit v2.0.0 already build themselves
      # with cl-nix-forge (`mkPackageFlake` and `lispDerivation` respectively),
      # so their package outputs carry cl-nix-forge's own dependency-ancestry
      # metadata as-is. cl-json-kit v1.0.1 still predates its own migration,
      # so it needs `fromDerivation` leaf-wrapping until a `mkPackageFlake`
      # release is tagged upstream -- without it, `dedup.nix` cannot merge its
      # ancestry-less output into this package's own dependency tree; drop
      # the wrapping once a migrated cl-json-kit release is tagged.
      #
      # cl-process-kit v2.0.0 itself still pins cl-boundary-kit at v1.0.0 and
      # cl-log-kit at v1.0.0 as ITS OWN inputs (see its flake.nix) -- that
      # choice is baked into its released package output and this flake
      # cannot override it. That means the resolved CL_SOURCE_REGISTRY below
      # carries two different cl-log-kit source trees: this flake's own
      # direct v2.0.0 pin, and the v1.0.0 copy embedded in cl-process-kit's
      # closure. `lib/core/dedup.nix` only collapses dependencies that share
      # a source-tree identity, so the two do NOT merge, and ASDF resolves
      # the duplicate system name by registry order -- which this preset
      # builds from Nix attrset iteration and is therefore not something a
      # flake author controls. This is safe here specifically because
      # cl-log-kit v2.0.0's changelog states no exported symbol from v1.0.0
      # was removed, cl-cc-runtime's own `:import-from` list (verified
      # against v2.0.0's `package.lisp`) only names symbols present in both,
      # and cl-cc-runtime does not call `rotating-file-handler`, the one
      # symbol whose behaviour changed. Whichever copy ASDF picks, the build
      # and test suite are unaffected. Revisit if cl-process-kit ever bumps
      # its own cl-log-kit pin, at which point this whole paragraph -- and
      # the duplicate -- disappears.
      lispDependencies =
        ctx:
        let
          observability = cl-observability-kit.packages.${ctx.system}.cl-observability-kit;
          # Its default package prebuilds the main ASDF system only. Compile
          # the optional adapters into the same source-tree derivation so
          # consumers never try writing FASLs into the immutable package output.
          observabilityAdapters = ctx.cl.lispDerivation (
            observability.args
            // {
              lispSystem = null;
              lispSystems = [
                "cl-observability-kit/prometheus"
                "cl-observability-kit/otlp"
              ];
            }
          );
          # These input flakes install source only; compile their ASDF systems
          # here so consumers never write FASLs into immutable store outputs.
          deflate = ctx.cl.lispDerivation {
            pname = "cl-deflate-kit";
            version = "0.3.0";
            src = cl-deflate-kit.outPath;
            lispSystem = "cl-deflate-kit";
          };
          crypto = ctx.cl.lispDerivation {
            pname = "cl-crypto-kit";
            version = "0.2.1";
            src = cl-crypto-kit.outPath;
            lispSystem = "cl-crypto-kit";
          };
        in
        [
          cl-log-kit.packages.${ctx.system}.cl-log-kit
          cl-process-kit.packages.${ctx.system}.cl-process-kit
          (ctx.cl.fromDerivation { drv = cl-json-kit.packages.${ctx.system}.cl-json-kit; })
          cl-host-kit.packages.${ctx.system}.cl-host-kit
          observability
          observabilityAdapters
          deflate
          crypto
          cl-resilience-kit.packages.${ctx.system}.cl-resilience-kit
        ];

      # cl-weave is a dependency of cl-cc-runtime/test and of nothing else
      # (see cl-cc-runtime.asd), so it is a CHECK dependency: it must not
      # enter the library's own closure or the overlay's `pkgs.cl-cc-runtime`.
      # cl-weave v1.1.0 already builds itself with `mkPackageFlake`, so its
      # package output carries cl-nix-forge's ancestry metadata as-is and
      # needs no `fromDerivation` wrapping.
      lispCheckDependencies = ctx: [
        cl-weave.packages.${ctx.system}.cl-weave
      ];

      # Drives BOTH `checks.default` and `apps.test`, from this one number, so
      # the command a contributor runs by hand and the gate CI runs cannot
      # drift apart. 600s, not the preset's own 600s default left implicit:
      # spelled out because it is a deliberate choice, not an accident of the
      # default -- this suite starts real threads for the lock-free, STM, and
      # scheduler tests, so it is not a pure-library suite and a shorter budget
      # would make CI flaky under load.
      timeoutSeconds = 600;

      # `orgsite build` fails on a broken link, a page missing from the nav in
      # docs/orgsite.org, or unsupported Org syntax.
      docs = {
        root = ./docs;
        fileset = nixpkgs.lib.fileset.unions [
          ./docs/orgsite.org
          ./docs/src
        ];
        inherit orgsite;
      };

      # ONE treefmt evaluation drives both `nix fmt` and the
      # `checks.formatting` gate, so the formatter and CI cannot disagree
      # about what "formatted" means. `evalModule` is passed in rather than
      # closed over so this repository picks its own treefmt-nix version.
      # Scope stays the preset's default of Nix only: nixfmt is a low-diff,
      # zero-footgun formatter, whereas a YAML formatter mangles the GitHub
      # Actions `on:` key and reformatting Org would churn the whole
      # docs tree.
      treefmt.evalModule = treefmt-nix.lib.evalModule;

      extraOutputs = ctx: {
        checks.feature-lint = ctx.cl.mkFeatureLintCheck {
          src = ./.;
          featureDefinitions = "nix/feature-dependencies.sexp";
          glossary = "docs/src/reference/glossary.org";
          glossaryHeadingPrefix = "* ";
          exportSurface = "t/export-surface.txt";
          mode = "strict";
          legacyInternalRefs = "t/legacy-internal-refs.sexp";
          forbiddenNames = [
            "phases"
            "misc"
            "utils"
            "helpers"
          ];
          numberedPrefixes = [
            "FR-"
            "W"
          ];
          packagePrefix = "cl-cc/runtime/";
          infraSuffix = "/infra";
        };

        checks.orphan-tests = ctx.cl.mkOrphanTestCheck {
          src = ./.;
          testRoots = [
            "t/memory"
            "t/values"
            "t/images"
            "t/concurrency"
            "t/clos"
            "t/conditions"
            "t/dynamic-binding"
            "t/execution"
            "t/os"
            "t/profiling"
            "t/observability"
            "t/serialization"
            "t/cryptography"
            "t/compression"
            "t/resilience"
          ];
          testSystems = [
            "cl-cc-runtime/test"
          ];
        };
      };
    };
}

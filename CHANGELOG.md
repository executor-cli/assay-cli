# [1.3.2](https://github.com/executor-cli/assay-cli/compare/1.3.1...1.3.2) (2026-12-03)


## Bug Fixes


* fix lipo -verify_arch in the macOS release build (#28) ([3e38e05](https://github.com/executor-cli/assay-cli/commit/3e38e05ff5be25d6264ecb6f04019fefb4b73920))


# [1.3.1](https://github.com/executor-cli/assay-cli/compare/1.3.0...1.3.1) (2026-12-02)


## Bug Fixes


* package macOS runtime libraries in releases (#27) ([d158506](https://github.com/executor-cli/assay-cli/commit/d1585063c2a35aea78fc32d70ad052410774f573))


# [1.3.0](https://github.com/executor-cli/assay-cli/compare/1.2.0...1.3.0) (2026-12-01)


## Features


* report with swift-report-kit on the console, GitHub summary and PR/MR comments (#25) ([d5d5fd3](https://github.com/executor-cli/assay-cli/commit/d5d5fd30d242ca2a54b138afeb5d9572bc185f27))


## Bug Fixes


* apply the built-in SwiftLint config when --config-file is not passed (#24) ([f726025](https://github.com/executor-cli/assay-cli/commit/f7260254e21ae16bac1e9967e7099e64c8079a78))


# [1.2.0](https://github.com/executor-cli/assay-cli/compare/1.1.6...1.2.0) (2026-12-01)


## Features


* add the macOS-only deadcode command (#8) ([e109674](https://github.com/executor-cli/assay-cli/commit/e109674af6ca57699bc39dfb6466cd41740a3b0f))


## Bug Fixes


* bump AppVersion and README on each release with RELEASE_TOKEN (#23) ([5a24d21](https://github.com/executor-cli/assay-cli/commit/5a24d21e7401821f6ce9b4a93993c3f34b7e52a6))


# [1.1.6](https://github.com/executor-cli/assay-cli/compare/1.1.5...1.1.6) (2026-11-29)


## Bug Fixes


* embed SwiftLint configurations in the binary (#14) ([5932670](https://github.com/executor-cli/assay-cli/commit/593267009696adbbf05a5abbd359dd843f2964e8))


# [1.1.5](https://github.com/executor-cli/assay-cli/compare/1.1.4...1.1.5) (2026-11-29)


## Bug Fixes


* build darwin-amd64 natively and skip mise cache in release builds (#13) ([fbb6694](https://github.com/executor-cli/assay-cli/commit/fbb66949d0867a25d7e8e393298ac1e8a15908de))


# [1.1.4](https://github.com/executor-cli/assay-cli/compare/1.1.3...1.1.4) (2026-11-28)


## Bug Fixes


* ship LinterKit resource bundle in release binaries (#12) ([7ae3219](https://github.com/executor-cli/assay-cli/commit/7ae32195ae0879f04f90b83cff0ee847f36bf3af))


# [1.1.3](https://github.com/executor-cli/assay-cli/compare/1.1.2...1.1.3) (2026-11-27)


## Bug Fixes


* install git in the Docker image (#11) ([92e2e55](https://github.com/executor-cli/assay-cli/commit/92e2e55f88af089e31f8333b4edb2f6b5bca3a7e))
* filter generated documentation to keep only assay (#10) ([3156da4](https://github.com/executor-cli/assay-cli/commit/3156da4d9c68a22fa39f99475cca5b3d35ed6acf))


# [1.1.2](https://github.com/executor-cli/assay-cli/compare/1.1.1...1.1.2) (2026-11-17)


## Bug Fixes


* make the image job fit on the runner and shrink the image to 434 MB (#5) ([a1ae4e6](https://github.com/executor-cli/assay-cli/commit/a1ae4e656b69ab6dc6db48e0a99e25dda3b43f37))


# [1.1.1](https://github.com/executor-cli/assay-cli/compare/1.1.0...1.1.1) (2026-11-16)


## Bug Fixes


* provide libxml2.so.2 for executor on Ubuntu 26.04 runners (#4) ([fc1d489](https://github.com/executor-cli/assay-cli/commit/fc1d489de53066becdad2c3ee93fe99bbd384581))
* install libcurl dev package before static Linux link ([e140d8c](https://github.com/executor-cli/assay-cli/commit/e140d8c76e670c0383a34acaf1a060cc6a9f3e1c))


# [1.1.0](https://github.com/executor-cli/assay-cli/compare/1.0.0...1.1.0) (2026-10-10)


## Features


* add DocC documentation catalog and GitHub Pages publishing (#2) ([b9ec3d2](https://github.com/executor-cli/assay-cli/commit/b9ec3d21b7cb0384f4b1eb7353b12c1791f531b5))
* support layered YAML/JSON config files with XDG user location ([adfbf93](https://github.com/executor-cli/assay-cli/commit/adfbf93179e0d475c5c82f7d269b6ff3b80d21c1))


## Bug Fixes


* scope executor-cli tool to the tasks that need it ([5a07da1](https://github.com/executor-cli/assay-cli/commit/5a07da1d699b11b382c3599119e88a24e71d7910))
* generate binaries on all machines fail (#3) ([c3655ab](https://github.com/executor-cli/assay-cli/commit/c3655ab402fe3e70332df97de49e8bed97451030))
* bump shared CI workflow to 1.1.1 ([81f82fc](https://github.com/executor-cli/assay-cli/commit/81f82fc58915b0d9e133ebcc729d93eeaa6e6035))


# 1.0.0 (2026-10-10)


## Features


* add floating semver tags to Docker manifest for stable releases ([002c56c](https://github.com/executor-cli/assay-cli/commit/002c56c40de9fe989ac9266a08366707a0df78f1))
* add CI and release-binaries workflows with multi-arch image ([836fc0a](https://github.com/executor-cli/assay-cli/commit/836fc0a7190f8af65ad4a7afd690d0b3c4abee33))
* add multi-stage Dockerfile to build and run assay CLI ([2da4b93](https://github.com/executor-cli/assay-cli/commit/2da4b93d56be8ff8d36bc4be0b8d4f1f3f4f7a4a))
* add linter command with documentation and code subcommands ([02fa3ec](https://github.com/executor-cli/assay-cli/commit/02fa3ecedda62d6844242b3d706864eb073329d4))
* add format command backed by configurable FormatterService ([229487f](https://github.com/executor-cli/assay-cli/commit/229487f82e72adb82728d2b9dd08d7d2ab248d7a))
* bootstrap assay CLI package with linter, formatter and app scaffolding ([84e3c6a](https://github.com/executor-cli/assay-cli/commit/84e3c6a1b0fa1528f8210df5184b1c2ad848f747))


## Bug Fixes


* bump Swift toolchain from 6.1.1 to 6.3.3 ([c3d43a6](https://github.com/executor-cli/assay-cli/commit/c3d43a6180974defa42fc229c5b15b328219e4d4))
* force HTTP/1.1 for git to avoid HTTP/2 stream cancels ([b138d7e](https://github.com/executor-cli/assay-cli/commit/b138d7e852f6aecd5818f6d359a2077632b78f23))
* exclude build and dependency folders from SwiftLint runs ([16fe692](https://github.com/executor-cli/assay-cli/commit/16fe6929ab274aff9b010c459bd9698a45b9f71b))



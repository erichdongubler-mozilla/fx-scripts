# Generate the contents of a `mozconfig` entry with the given configuration.
#
# Generally, you'll be writing this command's output into a file, i.e., `mozconfig generate o>
# mozconfig`.
export def "generate" [
  --as-milestone: string@"nu-complete generate as-milestone" = "nightly",
  # Build as a specific release train. Specifying `nightly` emits no option, as it's the default.
  --optimize = true,
  # Enable optimization of compiled code.
  --enable-debug = true,
  # Enables debug symbols for compiled code.
  --enable-clang-plugin = true,
  # Enables `moz-clang-plugin` as a source of diagnostics for compiled code.
  --with-ccache: oneof<string, nothing>@["sccache"] = null,
  # Enables intermediate build artifact caching via the provided binary.
  --build-hook: oneof<path, nothing> = null,
  --windows-rs-dir: oneof<directory, nothing> = null,
  # Hook a Python script into the handling of each `moz.build` file by setting
  # `MOZ_BUILD_HOOK=<path>`. Canonicalizes the provided path, and replaces backslashes with forward
  # slash.
  --windows-temp-dir: oneof<path, nothing> = null,
  # Point `TEMP` and `TMP` for build subprocesses at this directory, e.g., one on a Dev Drive to
  # avoid synchronous Defender scans. Uses `mk_add_options "export …"`, which reaches configure and
  # every sub-make's children (but not the top-level `make` that `mach` starts). The directory must
  # already exist. Windows-only: *nix tools mostly read `TMPDIR` instead.
  --disable-sandbox,
  --without-wasm-sandboxed-libraries,
]: nothing -> string {
  const SCRIPT_PATH = path self

  mut options = []

  if not $optimize {
    $options = $options | append 'ac_add_options --disable-optimize'
  }

  if $with_ccache != null {
    $options = $options | append $'ac_add_options --with-ccache=($with_ccache)'
  }

  if $enable_debug {
    $options = $options | append 'ac_add_options --enable-debug'
  }

  if $enable_clang_plugin {
    $options = $options | append 'ac_add_options --enable-clang-plugin'
  }

  if $disable_sandbox {
    $options = $options | append 'ac_add_options --disable-sandbox'
  }

  if $without_wasm_sandboxed_libraries {
    $options = $options | append 'ac_add_options --without-wasm-sandboxed-libraries'
  }

  if $as_milestone != "nightly" {
    let valid_values = nu-complete generate as-milestone
    if $as_milestone not-in $valid_values {
      error make {
        msg: $"`--as-milestone` cannot be assigned `($as_milestone)`"
        label: {
          text: $"expected one of ($valid_values | each { to nuon })"
          span: (metadata $as_milestone).span
        }
      }
    }
    $options = $options | append $'ac_add_options --as-milestone=($as_milestone)'
  }

  if $build_hook != null {
      let hook_script_path = $build_hook
        | path expand
        | str replace '\' '/' --all # `mach build` doesn't handle native Windows hook script paths. >:(
      $options = $options | append $'ac_add_options MOZ_BUILD_HOOK=($hook_script_path)'
  }

  if $windows_rs_dir != null {
      let hook_script_path = $windows_rs_dir
        | path expand
        | str replace '\' '/' --all # `mach build` doesn't handle native Windows hook script paths. >:(
      $options = $options | append $'ac_add_options MOZ_WINDOWS_RS_DIR=($hook_script_path)'
  }

  if $windows_temp_dir != null {
    if $nu.os-info.name != 'windows' {
      error make {
        msg: '`--windows-temp-dir` is only supported on Windows'
        label: {
          text: ''
          span: (metadata $windows_temp_dir).span
        }
        help: 'You can set `TMPDIR` if you really need to on *nixes.'
      }
    }
    if ($windows_temp_dir | path expand | path type) != 'dir' {
      error make {
        msg: '`--windows-temp-dir` must be an existing directory'
        label: {
          text: 'no directory here'
          span: (metadata $windows_temp_dir).span
          hint: ''
        }
        help: $'Confirm the path is right, and run `mkdir ($windows_temp_dir)`'
      }
    }
    let dir = $windows_temp_dir
      | path expand
      | str replace '\' '/' --all # `mach build` doesn't handle native Windows hook script paths. >:(
    $options = $options | append [
      $'mk_add_options "export TEMP=($dir)"'
      $'mk_add_options "export TMP=($dir)"'
    ]
  }

  $options | append '' | str join "\n"
}

def "nu-complete generate as-milestone" [] {
  [
    "nightly"
    "release"
    "early-beta"
    "late-beta"
  ]
}

def "nu-complete generate optimize" [] {
  [
    "enable"
    "disable-webgpu"
    "disable"
  ]
}

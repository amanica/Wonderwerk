#!/usr/bin/env bash
# Builds dist/wonderwerk-linux-<machine>.run: one file that plays on computers without Julia.
set -euo pipefail

cd "$(dirname "$0")/.."
read -ra julia <<< "${JULIA:-julia +1.13}"
dist="$PWD/dist"
app="$dist/wonderwerk"
game="$dist/wonderwerk-linux-$(uname -m).run"

run_julia() {
    "${julia[@]}" --startup-file=no --project=packaging "$@"
}

compile() {
    # "generic" because the other computer may have an older processor.
    (cd "$dist" && JULIA_PROJECT='' "${julia[@]}" --startup-file=no --project=../packaging \
        -e 'using JuliaC; JuliaC.main(ARGS)' -- \
        --output-exe wonderwerk-program --project ../packaging \
        --trim=safe --experimental --cpu-target generic ../packaging/main.jl)
    mv "$dist/wonderwerk-program" "$app/lib/wonderwerk"
}

copy_game_libraries() {
    # shellcheck disable=SC2016 # the dollar sign is Julia's
    run_julia -e '
        using Raylib_jll, Chipmunk_jll, GLFW_jll
        into = ARGS[1]
        for (name, path) in (
            "libraylib.so.600" => Raylib_jll.libraylib_path,
            "libchipmunk.so.7" => Chipmunk_jll.libchipmunk_path,
            "libglfw.so.3" => GLFW_jll.libglfw_path,
        )
            cp(realpath(path), joinpath(into, "lib", name))
        end
        for package in (Raylib_jll, Chipmunk_jll, GLFW_jll)
            licences = joinpath(package.artifact_dir, "share", "licenses")
            isdir(licences) || error("no licence found for $package")
            for name in readdir(licences)
                cp(joinpath(licences, name), joinpath(into, "licences", name); force=true)
            end
        end' "$app"
}

copy_julia_runtime() {
    local root name
    root=$(run_julia -e 'print(dirname(Sys.BINDIR))')
    cp -L "$root"/lib/libjulia.so.1.?? "$app/lib/"
    # Everything Julia loads at startup, measured with LD_DEBUG=files; most are not linked directly.
    for name in libjulia-internal.so.1.?? libgcc_s.so.1 libopenlibm.so libstdc++.so.6 \
        libunwind.so.8 libz.so.1 libzstd.so.1 libatomic.so.1 libpcre2-8.so libgmp.so.10 \
        libmpfr.so.6 libopenblas64_.so libblastrampoline.so.5 libgfortran.so.5 libquadmath.so.0; do
        # shellcheck disable=SC2086 # the pattern has to expand
        cp -L "$root"/lib/julia/$name "$app/lib/julia/"
    done
    cp "$root/LICENSE.md" "$app/licences/julia.md"
}

write_launcher() {
    cat > "$app/wonderwerk" << 'LAUNCHER'
#!/bin/sh
here=$(dirname "$(readlink -f "$0")")
export LD_LIBRARY_PATH="$here/lib:$here/lib/julia"
code=0
"$here/lib/wonderwerk" "$@" || code=$?
[ "$code" -eq 3 ] || exit "$code"
# Older graphics cards have no OpenGL 3.3, but Mesa can draw on the processor instead.
echo "No window. Trying again without the graphics card; the game may be slower."
unset MESA_GL_VERSION_OVERRIDE
export LIBGL_ALWAYS_SOFTWARE=1 __GLX_VENDOR_LIBRARY_NAME=mesa
exec "$here/lib/wonderwerk" "$@"
LAUNCHER
    chmod +x "$app/wonderwerk"
}

# The unpacking script with the packed game right behind it.
write_single_file() {
    local archive="$dist/game.tar.gz" script=packaging/unpack-and-play.sh version first_line
    tar -C "$dist" -czf "$archive" wonderwerk
    version=$(sha256sum "$archive" | cut -c1-12)
    first_line=$(($(wc -l < "$script") + 1))
    sed -e "s/@VERSION@/$version/" -e "s/@FIRST_LINE@/$first_line/" "$script" > "$game"
    cat "$archive" >> "$game"
    chmod +x "$game"
    rm "$archive"
}

rm -rf "$app" "$dist"/wonderwerk-linux-*
mkdir -p "$app/lib/julia" "$app/licences"
run_julia -e 'using Pkg; Pkg.instantiate()'
compile
copy_game_libraries
copy_julia_runtime
write_launcher
cp LICENSE "$app/"
cp packaging/THIRD-PARTY.md "$app/licences/"
write_single_file
echo "Made $game"

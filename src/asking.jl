# Asks a web server with libcurl, a little in every frame, so that the game never waits.
# Downloads and HTTP.jl cannot be trimmed yet (see docs/src/10-architecture.md); then use one of them.

const CURLOPT_WRITEDATA = 10001
const CURLOPT_URL = 10002
const CURLOPT_USERAGENT = 10018
const CURLOPT_CAINFO = 10065
const CURLOPT_WRITEFUNCTION = 20011
const CURLOPT_TIMEOUT = 13
const CURLOPT_NOSIGNAL = 99
const CURLINFO_RESPONSE_CODE = 0x200002
# Seconds before giving up on an answer.
const ASKING_PATIENCE = 10
# Where Linux keeps the certificates that tell whether the server is really GitHub.
const CERTIFICATES = (
    "/etc/ssl/certs/ca-certificates.crt",
    "/etc/pki/tls/certs/ca-bundle.crt",
    "/etc/ssl/ca-bundle.pem",
    "/etc/ssl/cert.pem",
)

mutable struct Asking
    multi::Ptr{Cvoid}
    easy::Ptr{Cvoid}
    answer::Vector{UInt8}
end

const ASKING = Ref{Union{Nothing,Asking}}(nothing)
const NEWEST = Ref("")

function take_bytes(data::Ptr{UInt8}, size::Csize_t, count::Csize_t, into::Ptr{Cvoid})
    bytes = unsafe_pointer_to_objref(into)::Vector{UInt8}
    length = size * count
    append!(bytes, unsafe_wrap(Array, data, length))
    return length
end

set_option(easy::Ptr{Cvoid}, option::Integer, value::Clong) =
    @ccall libcurl.curl_easy_setopt(easy::Ptr{Cvoid}, option::Cint; value::Clong)::Cint
set_option(easy::Ptr{Cvoid}, option::Integer, value::Ptr) =
    @ccall libcurl.curl_easy_setopt(easy::Ptr{Cvoid}, option::Cint; value::Ptr{Cvoid})::Cint
set_option(easy::Ptr{Cvoid}, option::Integer, value::String) =
    @ccall libcurl.curl_easy_setopt(easy::Ptr{Cvoid}, option::Cint; value::Cstring)::Cint

is_asking() = ASKING[] !== nothing

# Windows' own libcurl knows the certificates already.
function trust_certificates!(easy::Ptr{Cvoid})
    Sys.iswindows() && return nothing
    # The packaged game carries Julia's, beside libcurl, in a folder next to the program.
    carried = joinpath(dirname(readlink("/proc/self/exe")), "julia", "cert.pem")
    for certificates in (CERTIFICATES..., carried)
        isfile(certificates) || continue
        set_option(easy, CURLOPT_CAINFO, certificates)
        break
    end
    return nothing
end

"    start_asking!(url)\n\nStart asking for `url`, unless a question is under way. `keep_asking!` brings it further."
function start_asking!(url::String)
    is_asking() && return nothing
    easy = @ccall libcurl.curl_easy_init()::Ptr{Cvoid}
    multi = @ccall libcurl.curl_multi_init()::Ptr{Cvoid}
    (easy == C_NULL || multi == C_NULL) && return nothing
    asking = Asking(multi, easy, UInt8[])
    # Kept in ASKING, so that the answer is not collected as garbage while libcurl writes to it.
    ASKING[] = asking
    set_option(easy, CURLOPT_URL, url)
    set_option(easy, CURLOPT_USERAGENT, "Wonderwerk")
    set_option(easy, CURLOPT_TIMEOUT, Clong(ASKING_PATIENCE))
    set_option(easy, CURLOPT_NOSIGNAL, Clong(1))
    taking = @cfunction(take_bytes, Csize_t, (Ptr{UInt8}, Csize_t, Csize_t, Ptr{Cvoid}))
    set_option(easy, CURLOPT_WRITEFUNCTION, taking)
    set_option(easy, CURLOPT_WRITEDATA, pointer_from_objref(asking.answer))
    trust_certificates!(easy)
    @ccall libcurl.curl_multi_add_handle(multi::Ptr{Cvoid}, easy::Ptr{Cvoid})::Cint
    return nothing
end

"    keep_asking!()\n\nBring the question further without waiting. Once answered, NEWEST has the newest commit."
function keep_asking!()
    asking = ASKING[]
    asking === nothing && return nothing
    running = Ref{Cint}(0)
    @ccall libcurl.curl_multi_perform(asking.multi::Ptr{Cvoid}, running::Ptr{Cint})::Cint
    running[] > 0 && return nothing
    code = Ref{Clong}(0)
    @ccall libcurl.curl_easy_getinfo(
        asking.easy::Ptr{Cvoid}, CURLINFO_RESPONSE_CODE::Cint; code::Ptr{Clong}
    )::Cint
    code[] == 200 && (NEWEST[] = newest_commit(String(copy(asking.answer))))
    @ccall libcurl.curl_multi_remove_handle(asking.multi::Ptr{Cvoid}, asking.easy::Ptr{Cvoid})::Cint
    @ccall libcurl.curl_easy_cleanup(asking.easy::Ptr{Cvoid})::Cvoid
    @ccall libcurl.curl_multi_cleanup(asking.multi::Ptr{Cvoid})::Cint
    ASKING[] = nothing
    return nothing
end

# The packaged game updates itself: it downloads the newest build while the player goes on, and then
# closes so that it is installed. See docs/src/10-architecture.md.

const LINUX_BUILD = "https://github.com/amanica/Wonderwerk/releases/download/latest/wonderwerk-linux-x86_64.run"
const WINDOWS_BUILD = "https://github.com/amanica/Wonderwerk/releases/download/latest/wonderwerk-windows-x86_64-setup.exe"
const CURLOPT_FOLLOWLOCATION = 52
const CURLINFO_SIZE_DOWNLOAD_T = 0x600008
const CURLINFO_CONTENT_LENGTH_DOWNLOAD_T = 0x60000f
# Seconds a download may take; a build is tens of megabytes.
const DOWNLOAD_PATIENCE = 1800
# The launcher on Linux looks for this code, and then installs the update.
const UPDATING = 75

@enum UpdateStage NOT_UPDATING DOWNLOADING DOWNLOADED UPDATE_FAILED

mutable struct Download
    multi::Ptr{Cvoid}
    easy::Ptr{Cvoid}
    file::IOStream
    # Renamed to the update file once complete, so that half a download is never installed.
    part::String
    into::String
end

const DOWNLOAD = Ref{Union{Nothing,Download}}(nothing)
const UPDATE_STAGE = Ref(NOT_UPDATING)
const UPDATE_SHARE = Ref(0.0)

"""
    update_file(env, is_windows)

Where the game puts an update it downloads: the launcher on Linux says where, and installs it from
there; on Windows the game starts it itself. Empty when the game cannot update itself.
"""
update_file(env::AbstractDict, is_windows::Bool) =
    is_windows ? joinpath(tempdir(), basename(WINDOWS_BUILD)) : get(env, "WONDERWERK_UPDATE_FILE", "")

"    update_build(is_windows)\n\nWhere the newest build for this kind of computer is downloaded from."
update_build(is_windows::Bool) = is_windows ? WINDOWS_BUILD : LINUX_BUILD

can_update_itself() = is_packaged() && !isempty(update_file(ENV, Sys.iswindows()))

"""
    update_text(is_packaged, can_update=false, stage=NOT_UPDATING, share=0.0)

What the puzzle list says when a newer build is there, and how far updating to it is.
"""
function update_text(is_packaged::Bool, can_update::Bool=false, stage::UpdateStage=NOT_UPDATING, share::Real=0.0)
    is_packaged || return "New update landed! Restart to get it"
    stage == DOWNLOADING && return "Downloading the update: $(floor(Int, 100 * share))%"
    stage == DOWNLOADED && return "Update downloaded. Restarting"
    stage == UPDATE_FAILED && return "The update failed. Click to download it yourself"
    return can_update ? "New update landed! Click to update" : "New update landed! Click to download"
end

update_text() = update_text(is_packaged(), can_update_itself(), UPDATE_STAGE[], UPDATE_SHARE[])

"    should_restart(game, stage)\n\nWhether to close for the update: once it is downloaded, and not in the middle of a puzzle."
should_restart(game::Game, stage::UpdateStage) = stage == DOWNLOADED && game.workbench === nothing

"    click_update!()\n\nWhat a click on the news of an update does: update, or open the download page."
function click_update!()
    stage = UPDATE_STAGE[]
    if can_update_itself() && stage == NOT_UPDATING
        start_download!(update_build(Sys.iswindows()), update_file(ENV, Sys.iswindows()))
    elseif stage != DOWNLOADING && stage != DOWNLOADED
        Raylib.open_url(DOWNLOAD_PAGE)
    end
    return nothing
end

function take_into_file(data::Ptr{UInt8}, size::Csize_t, count::Csize_t, into::Ptr{Cvoid})
    file = unsafe_pointer_to_objref(into)::IOStream
    return Csize_t(unsafe_write(file, data, size * count))
end

function start_download!(url::String, into::String)
    DOWNLOAD[] === nothing || return nothing
    easy = @ccall libcurl.curl_easy_init()::Ptr{Cvoid}
    multi = @ccall libcurl.curl_multi_init()::Ptr{Cvoid}
    if easy == C_NULL || multi == C_NULL
        UPDATE_STAGE[] = UPDATE_FAILED
        return nothing
    end
    mkpath(dirname(into))
    part = into * ".part"
    download = Download(multi, easy, open(part, "w"), part, into)
    # Kept in DOWNLOAD, so that the file is not collected as garbage while libcurl writes to it.
    DOWNLOAD[] = download
    set_option(easy, CURLOPT_URL, url)
    set_option(easy, CURLOPT_USERAGENT, "Wonderwerk")
    set_option(easy, CURLOPT_TIMEOUT, Clong(DOWNLOAD_PATIENCE))
    set_option(easy, CURLOPT_NOSIGNAL, Clong(1))
    # GitHub sends a release's files from elsewhere.
    set_option(easy, CURLOPT_FOLLOWLOCATION, Clong(1))
    taking = @cfunction(take_into_file, Csize_t, (Ptr{UInt8}, Csize_t, Csize_t, Ptr{Cvoid}))
    set_option(easy, CURLOPT_WRITEFUNCTION, taking)
    set_option(easy, CURLOPT_WRITEDATA, pointer_from_objref(download.file))
    trust_certificates!(easy)
    @ccall libcurl.curl_multi_add_handle(multi::Ptr{Cvoid}, easy::Ptr{Cvoid})::Cint
    UPDATE_STAGE[], UPDATE_SHARE[] = DOWNLOADING, 0.0
    return nothing
end

function download_info(easy::Ptr{Cvoid}, info::Integer)
    value = Ref{Int64}(0)
    @ccall libcurl.curl_easy_getinfo(easy::Ptr{Cvoid}, info::Cint; value::Ptr{Int64})::Cint
    return value[]
end

"    keep_downloading!()\n\nBring the download of an update further without waiting."
function keep_downloading!()
    download = DOWNLOAD[]
    download === nothing && return nothing
    running = Ref{Cint}(0)
    @ccall libcurl.curl_multi_perform(download.multi::Ptr{Cvoid}, running::Ptr{Cint})::Cint
    whole = download_info(download.easy, CURLINFO_CONTENT_LENGTH_DOWNLOAD_T)
    whole > 0 && (UPDATE_SHARE[] = download_info(download.easy, CURLINFO_SIZE_DOWNLOAD_T) / whole)
    running[] > 0 && return nothing
    code = Ref{Clong}(0)
    @ccall libcurl.curl_easy_getinfo(
        download.easy::Ptr{Cvoid}, CURLINFO_RESPONSE_CODE::Cint; code::Ptr{Clong}
    )::Cint
    close(download.file)
    if code[] == 200 && filesize(download.part) > 0
        mv(download.part, download.into; force=true)
        UPDATE_STAGE[] = DOWNLOADED
    else
        rm(download.part; force=true)
        UPDATE_STAGE[] = UPDATE_FAILED
    end
    @ccall libcurl.curl_multi_remove_handle(download.multi::Ptr{Cvoid}, download.easy::Ptr{Cvoid})::Cint
    @ccall libcurl.curl_easy_cleanup(download.easy::Ptr{Cvoid})::Cvoid
    @ccall libcurl.curl_multi_cleanup(download.multi::Ptr{Cvoid})::Cint
    DOWNLOAD[] = nothing
    return nothing
end

# Windows cannot replace a program while it runs: the setup program waits a moment, installs quietly
# with a bar to show how far it is, and starts the new version.
function start_setup(file::String)
    Sys.iswindows() || return nothing
    wide(words::String) = push!(transcode(UInt16, words), 0x0000)
    verb, program = wide("open"), wide(file)
    options = wide("/SILENT /SUPPRESSMSGBOXES /NORESTART /CURRENTUSER /UPDATE=yes")
    @ccall "shell32".ShellExecuteW(
        C_NULL::Ptr{Cvoid}, verb::Ptr{UInt16}, program::Ptr{UInt16}, options::Ptr{UInt16}, C_NULL::Ptr{Cvoid}, 1::Cint
    )::Ptr{Cvoid}
    return nothing
end

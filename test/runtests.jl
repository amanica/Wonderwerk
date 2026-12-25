using Test
using Wonderwerk

include("physics/physics_tests.jl")
include("machine/machine_tests.jl")
include("machine/basket_tests.jl")
include("machine/brick_tests.jl")
include("machine/wedge_tests.jl")
include("machine/rubble_tests.jl")
include("machine/balloon_tests.jl")
include("machine/prop_tests.jl")
include("workbench/arranging_tests.jl")
include("workbench/inventory_tests.jl")
include("workbench/resizing_tests.jl")
include("workbench/hidden_controls_tests.jl")
include("workbench/minimap_tests.jl")
include("workbench/following_tests.jl")
include("workbench/edge_scroll_tests.jl")
include("workbench/scroll_bar_tests.jl")
include("workbench/smooth_scrolling_tests.jl")
include("workbench/control_tests.jl")
include("workbench/touch_tests.jl")
include("workbench/speed_tests.jl")
include("workbench/hint_tests.jl")
include("workbench/brick_handling_tests.jl")
include("workbench/overlap_tests.jl")
include("workbench/dialog_tests.jl")
include("puzzles/puzzle_tests.jl")
include("puzzles/rating_tests.jl")
include("puzzles/toml_reader_tests.jl")
include("progress_tests.jl")
include("game_tests.jl")
include("preview_tests.jl")
include("play_log_tests.jl")
include("help_tests.jl")
include("bonus_tests.jl")
include("workbench/view_tests.jl")
include("editor_tests.jl")
include("selecting_tests.jl")
include("editor_undo_tests.jl")
include("saves_tests.jl")

const ALL_TESTS = [
    physics_tests
    machine_tests
    basket_tests
    brick_tests
    wedge_tests
    rubble_tests
    balloon_tests
    prop_tests
    arranging_tests
    inventory_tests
    resizing_tests
    hidden_controls_tests
    minimap_tests
    following_tests
    edge_scroll_tests
    scroll_bar_tests
    smooth_scrolling_tests
    control_tests
    touch_tests
    speed_tests
    hint_tests
    brick_handling_tests
    overlap_tests
    dialog_tests
    puzzle_tests
    rating_tests
    toml_reader_tests
    progress_tests
    game_tests
    preview_tests
    play_log_tests
    help_tests
    bonus_tests
    view_tests
    editor_tests
    selecting_tests
    editor_undo_tests
    saves_tests
]

@testset "Wonderwerk" begin
    @testset "$test" for test in ALL_TESTS
        test()
    end
end

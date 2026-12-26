module Wonderwerk

export Point, middle_of
export WOOD, STEEL
export Part, Floor, Ball, Ramp, Seesaw, Brick, Basket, Balloon, Opening, Spikes, Prop, Machine
export advance!, balls, balloons, popped, seesaws, bricks, rubble, is_solved, is_at_rest, take_sounds!
export Sound, KNOCK, CHIME, CLACK, CRUMBLE, POP, DISK
export Puzzle, Adventure, Hint, Solution, Step, MOVE, TURN, TAKE, RESIZE
export adventures, read_puzzle, problems, wiggle_room, difficulty, out_of_order
export Workbench, start_over!, start!, pause!, stop!, is_running, is_paused, is_finished, visible_parts, inventory
export inventory_boxes, shown_boxes, scroll_panel!, panel_scroll, from_panel, end_handles
export grab!, drag!, release!, turn!, put_back!, hover!, click!, tooltip, hint
export action_spots, TURN_ANTICLOCKWISE, PUT_BACK, TURN_CLOCKWISE
export PLAY_BUTTON, RESET_BUTTON, START_OVER_BUTTON, NEXT_BUTTON
export CLOSE_BUTTON, SPEED_SLIDER, speed, is_close_highlighted
export zoom_button, ZOOM_OUT, SHOW_ALL, ZOOM_IN
export minimap_area, map_panel, minimap_frame, explore!, follow!, scroll_smoothly!, up_bar, across_bar
export View, board, panel, to_screen, to_world, scroll!, wheel_scroll, zoom!, fit!, wheel_zoom
export puzzle_hash, Game, is_choosing, is_done, is_unlocked, puzzle_card, confetti, is_next_highlighted

include("native_libraries.jl")

include("physics/point.jl")
include("physics/interface.jl")
include("physics/chipmunk.jl")

include("machine/parts.jl")
include("machine/outlines.jl")
include("machine/machine.jl")

include("puzzles/puzzle.jl")
include("puzzles/toml_reader.jl")
include("puzzles/files.jl")
include("pictures.jl")

include("workbench/areas.jl")
include("workbench/view.jl")
include("workbench/workbench.jl")
include("workbench/speed.jl")
include("workbench/running.jl")
include("workbench/fitting.jl")
include("workbench/arranging.jl")
include("workbench/resizing.jl")
include("workbench/minimap.jl")
include("workbench/scroll_bars.jl")
include("workbench/view_tools.jl")
include("workbench/following.jl")
include("workbench/edge_scrolling.jl")
include("workbench/inventory.jl")
include("workbench/pointing.jl")
include("workbench/hints.jl")
include("workbench/dialog.jl")

include("puzzles/fairness.jl")
include("puzzles/rating.jl")
include("editor.jl")
include("progress.jl")
include("saved_layout.jl")
include("asking.jl")
include("game.jl")
include("help.jl")
include("editing.jl")
include("updating.jl")
include("play_log.jl")
include("saves.jl")
include("players.jl")
include("preview.jl")
include("celebration.jl")

include("screen/raylib.jl")
include("screen/sounds.jl")
include("screen/colours.jl")
include("screen/textures.jl")
include("screen/draw_parts.jl")
include("screen/draw_actions.jl")
include("screen/draw_buttons.jl")
include("screen/draw_celebration.jl")
include("screen/draw_minimap.jl")
include("screen/draw_screens.jl")
include("screen/draw_help.jl")
include("screen/draw_editor.jl")
include("screen/draw_saves.jl")
include("screen/draw_players.jl")
include("screen/input.jl")
include("screen/window.jl")

include("self_test.jl")
include("command.jl")

end

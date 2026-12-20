# The physics interface. An engine is a World that implements every function below.
# Bodies are known by number, so nothing of an engine's own leaks out.
# `y` points up, and positive angles are anticlockwise.

"A place where bodies move and collide."
abstract type World end

"    add_surface!(world, from, to, is_hard=true)\n\nAdd a fixed, solid line. Being hard changes no motion; `contacts` tells it."
function add_surface! end

"    add_ball!(world, at, angle, radius)\n\nAdd a ball and return its body number."
function add_ball! end

"    add_plank!(world, at, angle, length)\n\nAdd a plank that turns around its middle; return its body number."
function add_plank! end

"    add_brick!(world, at, angle, width, height, grip)\n\nAdd a loose, heavy block; return its body number. With less `grip` it slides more easily."
function add_brick! end

"    remove_brick!(world, body)\n\nTake a block away. Its number is not used again."
function remove_brick! end

"    set_velocity!(world, body, velocity)\n\nLet a body go on with this velocity."
function set_velocity! end

"    step!(world)\n\nMove everything on by `STEP` seconds."
function step! end

"    position(world, body)"
function position end

"    angle(world, body)"
function angle end

"    velocity(world, body)"
function velocity end

"A place where a body touches another, and whether that other one is hard."
struct Contact
    at::Point
    is_hard::Bool
end

"    contacts(world, body)\n\nWhere a body touched others in the last step."
function contacts end

const STEP = 1 / 240
const GRAVITY = 900.0
const THICKNESS = 12.0
const PLANK_TILT = 0.45
# The part of its weight that holds a rolling ball back.
const ROLLING_RESISTANCE = 0.06
# The torque that holds a plank back at its hinge: what a small ball does 2 pixels from the middle.
const HINGE_FRICTION = 2000.0

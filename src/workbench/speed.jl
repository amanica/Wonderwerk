# The slider in the panel. Each quarter of it is twice as fast as the one before.

const FASTEST_STEP = 3

"    speed(workbench)\n\nHow many times faster than usual the machine runs."
speed(workbench::Workbench) = workbench.speed

is_on_slider(workbench::Workbench, at::Point) =
    has_control(workbench, SPEEDING) && contains(SPEED_SLIDER, to_panel(workbench.view, at))

function slide_speed!(workbench::Workbench, at::Point)
    part = (to_panel(workbench.view, at).x - SPEED_SLIDER.x) / SPEED_SLIDER.width
    workbench.speed = 2^clamp(floor(Int, part * (FASTEST_STEP + 1)), 0, FASTEST_STEP)
    workbench.speed > 1 && achieve!(workbench, SPED_UP)
    return nothing
end

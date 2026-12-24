# Tries a puzzle file without a window, for laying out and tuning puzzles. See docs/src/35-developing.md.
using Wonderwerk
const W = Wonderwerk

const USAGE = """
Usage:
  bin/puzzle.sh check FILE...
      the problems the tests would find, how hard it is, and how each solution does
  bin/puzzle.sh trace FILE [SOLUTION] [SECONDS]
      where each ball, brick and balloon is every half second, after carrying out solution
      number SOLUTION (0, the default, carries out none)
  bin/puzzle.sh sweep FILE SOLUTION PART XS YS [TURNS]
      carries out the solution without its steps for PART, then puts PART at each x and y, turned
      each number of clicks (clockwise is positive), and lists where it solves the puzzle;
      XS, YS and TURNS are a number or a range such as 600:20:800 or -2:2, TURNS 0 if left out;
      a * after a place means it also earns the bonus
"""

function read_file(file::String)
    puzzle = W.read_puzzle(read(file, String))
    # Pictures are named after the adventure whose folder the file is in.
    return W.owned_pictures(puzzle, basename(dirname(abspath(file))))
end

function numbers(text::String)
    parts = parse.(Float64, split(text, ':'))
    length(parts) == 1 && return parts
    length(parts) == 2 && return collect(parts[1]:parts[2])
    length(parts) == 3 && return collect(parts[1]:parts[2]:parts[3])
    return error("not a number or a range: $text")
end

where(p) = "($(round(Int, p.x)),$(round(Int, p.y)))"

"Runs it the way the fairness checks do, and says how long it took to solve, or `nothing`."
function seconds_to_solve(workbench)
    W.start!(workbench)
    seconds = 0.0
    while seconds < W.SOLVING_SECONDS
        W.advance!(workbench, W.LOOK_SECONDS)
        seconds += W.LOOK_SECONDS
        W.is_solved(workbench) && return seconds
        W.is_finished(workbench) && return nothing
    end
    return nothing
end

function check(files)
    for file in files
        puzzle = read_file(file)
        println(file, ": \"", puzzle.title, "\", ", round(Int, W.difficulty(puzzle)), "%", puzzle.is_draft ? ", draft" : "")
        found = W.problems(puzzle)
        println(isempty(found) ? "  no problems" : join("  problem: " .* found, "\n"))
        for solution in puzzle.solutions
            workbench = W.Workbench(puzzle)
            if !W.carry_out!(workbench, solution)
                println("  \"", solution.title, "\": cannot be carried out")
                continue
            end
            seconds = seconds_to_solve(workbench)
            bonus = puzzle.bonus === nothing ? "" : W.has_earned_bonus(workbench) ? ", earns the bonus" : ", no bonus"
            println("  \"", solution.title, "\": ", seconds === nothing ? "does not solve it" : "solves it in $(seconds)s", bonus)
        end
    end
    return nothing
end

function trace(file, number=0, seconds=8.0)
    puzzle = read_file(file)
    workbench = W.Workbench(puzzle)
    number > 0 && (W.carry_out!(workbench, puzzle.solutions[number]) || println("cannot carry out solution $number"))
    W.start!(workbench)
    steps = round(Int, seconds * 60)
    for step in 1:steps
        W.advance!(workbench, 1 / 60)
        parts = workbench.machine.parts
        if step % 30 == 0 || W.is_solved(workbench)
            balls = join(where.(W.middle.(parts.balls)), " ")
            bricks = join(["$(where(W.middle(b)))@$(round(Int, rad2deg(b.angle)))" for b in parts.bricks], " ")
            balloons = join(where.(W.middle.(parts.balloons)), " ")
            println(rpad("$(round(step / 60; digits=1))s", 6), "balls ", balls, isempty(bricks) ? "" : " | bricks " * bricks,
                isempty(balloons) ? "" : " | balloons " * balloons)
        end
        W.is_solved(workbench) && (println("solved at $(round(step / 60; digits=2))s"); return nothing)
    end
    println("not solved after $(seconds)s")
    return nothing
end

function sweep(file, number, part, xs, ys, turns)
    puzzle = read_file(file)
    solution = puzzle.solutions[number]
    kept = filter(step -> step.part != part, solution.steps)
    is_taken = any(named -> named.name == part, W.Workbench(puzzle).inventory)
    found = String[]
    for x in xs, y in ys, turn in turns
        steps = vcat(kept, W.Step(is_taken ? W.TAKE : W.MOVE, part; to=W.Point(x, y)))
        turn == 0 || push!(steps, W.Step(W.TURN, part; turns=round(Int, turn)))
        workbench = W.Workbench(puzzle)
        W.carry_out!(workbench, W.Solution("sweep", steps)) || continue
        seconds_to_solve(workbench) === nothing && continue
        crown = puzzle.bonus !== nothing && W.has_earned_bonus(workbench) ? "*" : ""
        push!(found, "($(round(Int, x)),$(round(Int, y)),$(round(Int, turn)))" * crown)
    end
    println(length(found), " of ", length(xs) * length(ys) * length(turns), " places solve it, as (x,y,turns): ", join(found, " "))
    return nothing
end

function main(args)
    isempty(args) && (print(USAGE); return 1)
    command, rest = args[1], args[2:end]
    if command == "check" && !isempty(rest)
        check(rest)
    elseif command == "trace" && 1 <= length(rest) <= 3
        trace(rest[1], length(rest) >= 2 ? parse(Int, rest[2]) : 0, length(rest) >= 3 ? parse(Float64, rest[3]) : 8.0)
    elseif command == "sweep" && 5 <= length(rest) <= 6
        sweep(rest[1], parse(Int, rest[2]), rest[3], numbers(rest[4]), numbers(rest[5]), length(rest) == 6 ? numbers(rest[6]) : [0.0])
    else
        print(USAGE)
        return 1
    end
    return 0
end

exit(main(ARGS))

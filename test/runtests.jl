using Test
using Wonderwerk

include("machine_tests.jl")
include("puzzle_tests.jl")
include("workbench_tests.jl")
include("inventory_tests.jl")
include("control_tests.jl")
include("quest_tests.jl")

const ALL_TESTS = [
    machine_tests; puzzle_tests; workbench_tests; inventory_tests; control_tests; quest_tests
]

@testset "Wonderwerk" begin
    @testset "$test" for test in ALL_TESTS
        test()
    end
end

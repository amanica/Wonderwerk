# Downloads and compiles what the game needs before it starts, and says so: the first time takes minutes.
using Pkg

wonderwerk = Base.identify_package("Wonderwerk")
if wonderwerk === nothing || !Base.isprecompiled(wonderwerk)
    println("Getting Wonderwerk ready. The first time, and after an update, it downloads and compiles")
    println("for a few minutes; Julia shows how far it is. The game opens when it is done.")
end
Pkg.instantiate()
Pkg.precompile()

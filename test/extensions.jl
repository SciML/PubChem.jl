using Test
using PubChem
using SymbolicUtils
using Symbolics
using Catalyst
using JLArrays

@testset "Offline extraction and fallback" begin
    sample = Dict(
        "PC_Compounds" => [
            Dict(
                "charge" => 0,
                "props" => [
                    Dict(
                        "urn" => Dict("label" => "IUPAC Name", "name" => "Preferred"),
                        "value" => Dict("sval" => "oxidane"),
                    ),
                    Dict(
                        "urn" => Dict("label" => "IUPAC Name", "name" => "Traditional"),
                        "value" => Dict("sval" => "water"),
                    ),
                    Dict(
                        "urn" => Dict("label" => "Molecular Weight", "name" => ""),
                        "value" => Dict("sval" => "18.015"),
                    ),
                    Dict(
                        "urn" => Dict("label" => "Molecular Formula", "name" => ""),
                        "value" => Dict("sval" => "H2O"),
                    ),
                    Dict(
                        "urn" => Dict("label" => "Mass", "name" => "Exact"),
                        "value" => Dict("sval" => "18.010564683"),
                    ),
                    Dict(
                        "urn" => Dict("label" => "SMILES", "name" => "Connectivity"),
                        "value" => Dict("sval" => "O"),
                    ),
                ],
            ),
        ],
    )
    props = extract_properties(sample)
    @test props isa Dict{Any, Any}
    @test props["IUPAC_Name_Preferred"] == "oxidane"
    @test props["IUPAC_Name_Traditional"] == "water"
    @test props["Molecular_weight"] == 18.015
    @test props["Molecular_formula"] == "H2O"
    @test props["Molecular_mass"] == 18.010564683
    @test props["Smiles"] == "O"
    @test props["Charge"] == 0

    props[:custom] = 1
    @test props[:custom] == 1
    delete!(props, :custom)

    err = try
        PubChem._set_compound_properties(1, props)
        nothing
    catch e
        e
    end
    @test err isa ArgumentError
    @test err.msg isa LazyString
    @test !occursin("ModelingToolkit", String(err.msg))
end

@testset "SymbolicUtils extension" begin
    @test Base.get_extension(PubChem, :PubChemSymbolicUtilsExt) !== nothing
    props = Dict{String, Any}(
        "Molecular_weight" => 18.015,
        "Molecular_formula" => "H2O",
        "Charge" => 0,
    )
    SymbolicUtils.@syms s
    s = PubChem._set_compound_properties(s, props)
    @test chemical_properties(s) == props
    @test molecular_weight(s) == 18.015
    @test charge(s) == 0
end

@testset "Symbolics extension" begin
    @test Base.get_extension(PubChem, :PubChemSymbolicsExt) !== nothing
    props = Dict{String, Any}(
        "Molecular_weight" => 18.015,
        "Molecular_formula" => "H2O",
        "Charge" => 0,
    )
    Symbolics.@variables w [properties = props]
    @test chemical_properties(w) == props
    @test molecular_weight(w) == 18.015
    @test molecular_formula(w) == "H2O"
    @test charge(w) == 0
    @test moles_by_mass(w, 18.015) == 1.0

    Symbolics.@variables y
    y = PubChem._set_compound_properties(y, props)
    @test chemical_properties(y) == props
    @test molecular_weight(y) == 18.015
end

@testset "Catalyst extension" begin
    @test Base.get_extension(PubChem, :PubChemCatalystExt) !== nothing
    @variables t
    @species Al(t) Cl2(t) AlCl3(t)
    Al = PubChem._set_compound_properties(
        Al,
        Dict{String, Any}("Molecular_weight" => 26.982, "Molecular_formula" => "Al", "Charge" => 0),
    )
    Cl2 = PubChem._set_compound_properties(
        Cl2,
        Dict{String, Any}("Molecular_weight" => 70.9, "Molecular_formula" => "Cl2", "Charge" => 0),
    )
    AlCl3 = PubChem._set_compound_properties(
        AlCl3,
        Dict{String, Any}("Molecular_weight" => 133.34, "Molecular_formula" => "AlCl3", "Charge" => 0),
    )
    rx = Reaction(1.0, [Al, Cl2], [AlCl3], [2, 3], [2])
    @test molar_ratio(rx, Al, Cl2) == 2 // 3
    lr, moles = limiting_reagent(rx, [2.8, 4.15])
    @test isequal(lr, Cl2)
    @test isapprox(moles, 4.15 / 70.9; rtol = 1.0e-12)
    @test isapprox(theoretical_yield(rx, [2.8, 4.15], AlCl3), (4.15 / 70.9) * (2 // 3) * 133.34; rtol = 1.0e-12)

    @species H2O(t)
    @test_throws ErrorException molar_ratio(rx, Al, H2O)

    masses_jl = JLArray([2.8, 4.15])
    @test_throws ArgumentError limiting_reagent(rx, masses_jl)
    @test_throws ArgumentError theoretical_yield(rx, masses_jl, AlCl3)
end

module PubChemSymbolicsExt

using PrecompileTools: @compile_workload, @setup_workload
using PubChem: PubChem, CompoundProperties, charge, chemical_properties,
    molecular_formula, molecular_weight, moles_by_mass
using SymbolicUtils: SymbolicUtils
using Symbolics: Symbolics, Num

Symbolics.option_to_metadata_type(::Val{:properties}) = CompoundProperties

function PubChem._set_compound_properties(x::Num, properties)
    return SymbolicUtils.setmetadata(x, CompoundProperties, properties)
end

PubChem.chemical_properties(s::Num) = chemical_properties(Symbolics.value(s))
PubChem.charge(s::Num) = charge(Symbolics.value(s))

@setup_workload begin
    props = Dict{String, Any}(
        "Molecular_weight" => 18.015,
        "Molecular_formula" => "H2O",
        "Charge" => 0,
    )
    @compile_workload begin
        Symbolics.@variables x
        x = PubChem._set_compound_properties(x, props)
        molecular_weight(x)
        molecular_formula(x)
        charge(x)
        moles_by_mass(x, 18.015)
    end
end

end

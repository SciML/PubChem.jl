module PubChem
using Downloads: Downloads
using JSON: JSON
using PrecompileTools: @compile_workload, @setup_workload

include("JSON_data.jl")
include("Chemistry_functions.jl")
include("Retrieve.jl")

export get_compound
export extract_properties
export @attach_metadata

export molar_ratio, moles_by_mass, moles_by_volume
export limiting_reagent, theoretical_yield

export chemical_properties, molecular_weight
export molecular_formula, molecular_mass
export IUPAC_Name_Preferred, IUPAC_Name_Traditional
export smiles, charge

@setup_workload begin
    sample_json = """
    {"PC_Compounds":[{"charge":0,"props":[
        {"urn":{"label":"IUPAC Name","name":"Preferred"},"value":{"sval":"oxidane"}},
        {"urn":{"label":"IUPAC Name","name":"Traditional"},"value":{"sval":"water"}},
        {"urn":{"label":"Molecular Weight","name":""},"value":{"sval":"18.015"}},
        {"urn":{"label":"Molecular Formula","name":""},"value":{"sval":"H2O"}},
        {"urn":{"label":"Mass","name":"Exact"},"value":{"sval":"18.010564683"}},
        {"urn":{"label":"SMILES","name":"Connectivity"},"value":{"sval":"O"}}
    ]}]}
    """
    @compile_workload begin
        data = JSON.parse(sample_json)
        extract_properties(data)
        moles_by_volume(0.4, 0.3)
    end
end

end

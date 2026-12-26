module PubChemSymbolicUtilsExt

using PubChem: PubChem, CompoundProperties
using SymbolicUtils: SymbolicUtils, BasicSymbolic

function PubChem._set_compound_properties(x::BasicSymbolic, properties)
    return SymbolicUtils.setmetadata(x, CompoundProperties, properties)
end

function PubChem.chemical_properties(s::BasicSymbolic)
    return SymbolicUtils.getmetadata(s, CompoundProperties)
end

end

module PubChemCatalystExt

using ArrayInterface: ArrayInterface
using Catalyst: Reaction
using PubChem: PubChem, limiting_reagent, molar_ratio, molecular_weight
using Symbolics: Num

function find_coefficient(reaction::Reaction, species)
    index = findfirst(isequal(species), reaction.substrates)
    if index !== nothing
        return reaction.substoich[index]
    end
    index = findfirst(isequal(species), reaction.products)
    if index !== nothing
        return reaction.prodstoich[index]
    end
    error("Species not found in reaction.")
end

function PubChem.molar_ratio(reaction::Reaction, species1, species2)
    coeff1 = find_coefficient(reaction, species1)
    coeff2 = find_coefficient(reaction, species2)
    return Rational(coeff1, coeff2)
end

function PubChem.limiting_reagent(reaction::Reaction, masses::AbstractVector)
    if !ArrayInterface.fast_scalar_indexing(masses)
        throw(
            ArgumentError(
                "limiting_reagent requires arrays with fast scalar indexing. " *
                    "GPU arrays are not supported for this operation. " *
                    "Use `Array(masses)` to convert to a CPU array first."
            )
        )
    end
    substrates = reaction.substrates
    n = length(substrates)
    @inbounds begin
        min_moles = masses[1] / molecular_weight(substrates[1])
        min_idx = 1
        for i in 2:n
            moles = masses[i] / molecular_weight(substrates[i])
            if moles < min_moles
                min_moles = moles
                min_idx = i
            end
        end
        return substrates[min_idx], min_moles
    end
end

function PubChem.theoretical_yield(reaction::Reaction, masses::AbstractVector, product::Num)
    lr, m = limiting_reagent(reaction, masses)
    return m * molar_ratio(reaction, product, lr) * molecular_weight(product)
end

end

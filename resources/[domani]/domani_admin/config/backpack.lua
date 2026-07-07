return {
    --- ACE verificada via IsPlayerAceAllowed(source, acePermission)
    acePermission = 'mochilastaff',

    --- Fallback: cargo staff com level >= minStaffLevel (master = 4, coo = 5, ceo = 6)
    minStaffLevel = 4,

    --- Limite da mochila staff (ox_inventory usa gramas internamente)
    maxWeightKg = 25000,
    maxWeightGrams = 25000000,
}

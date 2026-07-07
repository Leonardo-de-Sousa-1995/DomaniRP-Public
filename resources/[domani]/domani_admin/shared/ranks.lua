---@class DomaniRankInfo
---@field level integer
---@field label string

--- Hierarquia oficial Domani RP
---@type table<string, DomaniRankInfo>
DomaniRanks = {
    junior = { level = 1, label = 'Junior' },
    pleno = { level = 2, label = 'Pleno' },
    senior = { level = 3, label = 'Senior' },
    master = { level = 4, label = 'Master' },
    coo = { level = 5, label = 'COO' },
    ceo = { level = 6, label = 'CEO' },
}

--- Maior para menor
DomaniRankOrder = { 'ceo', 'coo', 'master', 'senior', 'pleno', 'junior' }

DomaniStaffRankKeys = {
    'junior', 'pleno', 'senior', 'master', 'coo', 'ceo',
}

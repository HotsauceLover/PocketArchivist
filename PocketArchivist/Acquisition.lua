local _, archive = ...

-- Selected Forever products, keyed by output ID. A profession is an
-- additional way to get an item, never a spawn, route or drop report.
-- Reference notes and links are in README.txt.
local methods = {}
local function record(label, ids)
    for _, id in ipairs(ids) do methods[id] = label end
end

record("Caught by fishing", {
    6291,6289,6303,6308,6317,6361,6362,4603,8365,6358,6359,6522,
    13422,13754,13755,13756,13758,13759,13760,13888,13889,13890,13893,
    21071,21153,251524,
})
record("Prepared with Cooking", {
    6290,4592,4593,5095,8364,6887,6657,13928,13929,13930,13932,13934,
})
record("Crafted with Tailoring", {
    2996,2997,4305,4339,14048,4238,4240,4241,4245,5762,5763,10050,10051,14046,
    253664,253667,253973,254035,254079,254133,254139,
})
record("Made with First Aid", {1251,2581,3530,3531,6450,6451,8544,8545,14529,14530})
record("Brewed with Alchemy", {
    6370,6371,13423,2455,2458,3383,3385,3827,5997,6149,8949,9154,13443,241650,247755,
})
record("Gathered with Mining", {2770,2771,2772,2775,2776,3858,7911,10620,248815})
record("Smelted with Mining", {
    2840,3576,2841,2842,3575,3577,3859,3860,6037,11371,12359,251291,249726,
})
record("Gathered with Herbalism", {
    765,2447,2449,785,2450,2453,3355,3369,3356,3357,3818,3820,3819,4625,
    8831,8836,8838,8839,8845,8846,13463,13464,13465,13466,13467,13468,248821,248822,248823,
})
record("Gathered with Skinning", {2934,783,4232,4235,8169,8171,249427,249428,249429})
record("Gathered with Skinning or made with Leatherworking", {2318,2319,4234,4304,8170})
record("Crafted with Leatherworking", {2304,4231,4236,8173,15564})
record("Crafted with Engineering", {
    4357,4359,4360,4364,4365,4371,4375,4382,4384,4404,4406,10498,
    10505,10559,10560,10561,10562,15992,15994,16000,
})
record("Crafted with Blacksmithing", {2862,2871,3470,7071,12643,15869,15872})
record("Made with Enchanting", {6218,6339,11130,11145,16207,20747})

function archive.Acquisition(id)
    return methods[id]
end

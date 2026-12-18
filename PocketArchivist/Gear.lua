local _, archive = ...

local search = {
    brackets = {19, 29, 39, 49, 60},
    classes = {
        {id = "DRUID", name = "Druid", specs = {balance = "Balance", feral = "Feral", restoration = "Restoration"}},
        {id = "HUNTER", name = "Hunter", specs = {beast_mastery = "Beast Mastery", marksmanship = "Marksmanship", survival = "Survival"}},
        {id = "MAGE", name = "Mage", specs = {arcane = "Arcane", fire = "Fire", frost = "Frost"}},
        {id = "PALADIN", name = "Paladin", specs = {holy = "Holy", protection = "Protection", retribution = "Retribution"}},
        {id = "PRIEST", name = "Priest", specs = {discipline = "Discipline", holy = "Holy", shadow = "Shadow"}},
        {id = "ROGUE", name = "Rogue", specs = {assassination = "Assassination", combat = "Combat", subtlety = "Subtlety"}},
        {id = "SHAMAN", name = "Shaman", specs = {elemental = "Elemental", enhancement = "Enhancement", restoration = "Restoration"}},
        {id = "WARLOCK", name = "Warlock", specs = {affliction = "Affliction", demonology = "Demonology", destruction = "Destruction"}},
        {id = "WARRIOR", name = "Warrior", specs = {arms = "Arms", fury = "Fury", protection = "Protection"}},
    },
}
archive.GearSearch = search

function search.Query(class, spec, mode, target)
    local specialization = class.specs[spec]
    local subject = specialization and (specialization .. " " .. class.name) or class.name
    local activity = mode == "pvp" and "PvP" or "PvE"
    return ("WoW Forever %s level %d %s BiS gear"):format(subject, target, activity)
end

-- Recommendations live here. Item names, levels and acquisition records come
-- from QuestieDB. Each item page already links to its live Forever Wowhead entry.
archive.GearGuides = {
    pve = {
        title = "Warlock · Early dungeons",
        reference = "Checked against Wowhead Forever for 1.60.1.",
        picks = {
            {id = 11288, text = "Wand · Level 13. Ask an enchanter to make this if you want to save mana between spells."},
            {id = 5198, text = "Wand · The Deadmines. Cookie’s wand fires faster and deals more damage per second than the Greater Magic Wand. The crafted wand can serve you until this drops."},
            {id = 5201, text = "Weapon · The Deadmines. The extra Stamina gives you room to use Life Tap between pulls."},
            {id = 6324, text = "Chest · Level 23. These robes give you Stamina and spell damage. Look for them on your next Shadowfang Keep run."},
        },
    },
    pvp = {
        title = "Warlock · Level 19 PvP",
        reference = "Checked against Wowhead Forever for 1.60.1.",
        picks = {
            {id = 4385, text = "Head · These goggles give you Stamina. Check that you have 150 Engineering before you buy or make them."},
            {id = 5201, text = "Weapon · If opponents often focus on you, the extra Stamina gives you more time to react."},
            {id = 1156, text = "Ring · Gilnid drops this in the Deadmines. Intellect gives you more mana. If you’re often the first target, you may prefer a ring with Stamina."},
        },
    },
    hybrid = {
        title = "Warlock · Hybrid 20–29",
        reference = "Alliance route. Checked against live Wowhead Forever for 1.60.1 on December 18, 2026.",
        picks = {
            {id = 2933, text = "Ring · Level 20 · PvE and PvP. For more health and mana, follow the Alliance quest chain from The Unsent Letter to An Audience with the King. The ring is a quest reward."},
            {id = 7001, text = "Wand · Level 20 · PvE and PvP. The wand costs no mana to fire, and its Shadow damage bonus helps your Affliction spells. Pick up In Search of Thaelrid in Darnassus before Blackfathom Deeps. Choose the wand as your reward for Blackfathom Villainy."},
            {id = 6324, text = "Chest · Level 23 · PvE and PvP. If you’re headed to Shadowfang Keep, look for these robes from Archmage Arugal. They give you both Stamina and spell damage."},
            {id = 3748, text = "Shoulders · Level 23 · PvE. Running Shadowfang Keep? Watch for these from Wolf Master Nandos. Intellect and spell damage help while leveling. Keep a pair with Stamina handy if opponents often focus on you."},
            {id = 9454, text = "Feet · Level 27 · PvE. Viscous Fallout in Gnomeregan drops these boots. They offer Intellect and spell damage. If you’re close to 30, compare them with your own before making the trip."},
        },
    },
}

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
            {id = 11288, text = "Ranged · Crafted starter. Ask an enchanter for this wand at level 13 if you want a damage option that spends no mana."},
            {id = 5198, text = "Ranged · Deadmines upgrade. Cookie's wand attacks faster and does more damage per second than Greater Magic Wand. The crafted wand is an option while you wait for the drop."},
            {id = 5201, text = "Weapon · Deadmines target. The Stamina helps when you take damage between pulls or trade health for mana with Life Tap."},
            {id = 6324, text = "Chest · Shadowfang Keep target from level 23. Consider the robe for its Stamina and spell damage when you reach this dungeon."},
        },
    },
    pvp = {
        title = "Warlock · Level 19 PvP",
        reference = "Checked against Wowhead Forever for 1.60.1.",
        picks = {
            {id = 4385, text = "Head · Stamina pick if you train Engineering to 150. Check the profession requirement before buying or crafting the goggles."},
            {id = 5201, text = "Weapon · Stamina pick. Consider it if you want a larger health pool when opponents focus you."},
            {id = 1156, text = "Ring · Mana option from Gilnid. Consider the Intellect if you want a larger mana pool. A Stamina ring may suit you better when survival is the concern."},
        },
    },
    hybrid = {
        title = "Warlock · Hybrid 20–29",
        reference = "Alliance route. Checked against live Wowhead Forever for 1.60.1 on December 18, 2026.",
        picks = {
            {id = 2933, text = "Ring · Start here at 20. Both: Stamina and Intellect give you more room to take hits and cast. Follow the Alliance Deadmines chain from The Unsent Letter to An Audience with the King. The ring is a quest reward."},
            {id = 7001, text = "Wand · Start here at 20. Both: the wand gives you an attack that costs no mana, and its Shadow damage bonus helps your Affliction spells. Start In Search of Thaelrid in Darnassus before Blackfathom Deeps and choose the wand from Blackfathom Villainy."},
            {id = 6324, text = "Chest · Wear from 23. Both: consider these robes for Stamina and spell damage. Look for them from Archmage Arugal if your group is already running Shadowfang Keep."},
            {id = 3748, text = "Shoulders · Wear from 23. PvE lean: Intellect and spell damage are useful for a caster while leveling. Look for these from Wolf Master Nandos on the same Shadowfang Keep run. For a PvP-heavy evening, consider keeping Stamina shoulders if you are often focused."},
            {id = 9454, text = "Feet · Wear from 27. PvE lean: Intellect and spell damage make these worth a look during a Gnomeregan run. They drop from Viscous Fallout. Keep your current boots if they serve you better in battlegrounds or if you're about to move on from the bracket."},
        },
    },
}

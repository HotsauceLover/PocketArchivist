local _, archive = ...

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
}

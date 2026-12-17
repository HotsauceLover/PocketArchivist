# Designing for Pocket Archivist

Run the [developer Test Bench](testbench/README.md) before changing the
addon. GitHub Actions runs the same offline checks on each update.

Use these four questions when proposing or reviewing a change. They apply to every volume and release.

| Principle | Review question |
| --- | --- |
| Discovery | Can a player get a hint and still have something to work out? |
| Agency | Can they ask for more help on this entry without changing their usual preferences or Blizzard’s settings? |
| Individuality | Can they keep their own notes and discoveries private, carry them through updates, and use the archive without contributing data? |
| Fellowship | Does the feature leave room for players to ask, answer, and get to know one another? |

## Fellowship in practice

Someone asking “Am I on the right shore?” might appreciate a simple “Yes, keep heading north.” Someone asking “Where exactly is Bingles?” might want coordinates. The person answering can hear that difference. Neither player’s saved guidance level can tell us what this conversation needs.

For any future sharing feature, keep the exchange in the players’ hands.

- Let the sender select a single detail, a fuller explanation, or a personal note they explicitly choose. Keep all other notes private.
- Make a private whisper as easy to choose as a public reply. Show the destination and editable message before the player sends it.
- Leave room for the sender’s own words. Never monitor chat for questions, answer automatically, or append an addon advertisement.
- Make the answer useful in ordinary game chat even if the recipient has never installed Pocket Archivist.
- Leave the recipient’s notes, map, and preferences untouched.

When testing a sharing proposal, try answering both questions above with the same character. Then cancel a draft. Nothing should have been sent until the player chose to send it.

## Bookmarked sister-addon ideas

- Auctionator for on-demand price estimates.
- SkillUp Forever for optional recipe and profession references.
- Forever Nodes for gathering comparisons and possible supplementary records.
- ALL THE THINGS for potential collection and acquisition references.

These are future research topics. Revisit each provider's API, data origin and
redistribution terms before using code or data. QuestieDB supplies the core
reference data. The Tradesman's Ledger reads the player's explicit recipe
selection from the game.

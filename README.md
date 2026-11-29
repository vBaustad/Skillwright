# Skillwright (WoW: Forever)

Profession leveling for WoW: Forever. Instead of a hand-written guide, Skillwright plans the route itself from
the game's own recipe data (skill-up colours, reagents, tools, stations) and your prices:

- **Cheapest**: the least gold per skill point, from Auctionator, TSM or its own auction house scan.
- **Fastest**: the fewest crafts per skill point.

Recipes whose materials you can buy from a vendor come first, and tools like enchanting rods are planned in as
their own steps.

It opens beside the profession window with the recipe to make now, how many more, your materials (have/need,
bank included) and a Craft button, plus Route and Shopping tabs for the rest of the way. At a vendor it buys
what you're short of (with a confirmation), at a trainer it learns the recipes on your route. For enchanting
you can pick the item to enchant. Where trainer recipes stop giving skill, it lists the recipes that would
carry you on.

In the profession window's own recipe list, a gold `*` marks every recipe you could make once you buy the
vendor materials: everything else it needs is already in your bags.

## Using it

- Open your profession window, or click the Skillwright icon on the minimap (grouped behind the YippYapp
  button when you use several YippYapp addons), or type `/skw` (also `/skillwright`).
- `/skw cheap` / `/skw fast` switch the route mode, `/skw prices` shows where prices come from.
- Settings: right-click the icon or `/skw config` (the guide's Settings tab), or
  Options > AddOns > YippYapp > Skillwright (`/skw options`). The minimap and launcher buttons are on the
  shared YippYapp page.

## Part of YippYapp

Skillwright works fully on its own. With **Guildhall** you can ask a guildie to craft the steps you'd rather
skip, or post the materials your route still needs.

## Data

`Data/Recipes.lua` and `Data/Items.lua` are generated from the datamined client by
`forever-data/tools/gen_skillwright_data.py`; don't edit them by hand.

The client doesn't carry the skill a trainer asks for a recipe, so Skillwright ships it in its data for nearly
every trainer recipe; the few it lacks are estimated and marked as an estimate until you've seen a trainer teach
them. A plan, pattern or recipe a vendor sells for gold to your faction, with no reputation needed, is planned
from the start like a trainer recipe, and the route says where to buy it. With Cheapest, a plan no vendor sells
is used when the auction house has it, if that makes the route more than 1g cheaper (turn off Plans from the
auction house to use vendors only). Every plan the route counts on buying is on the Shopping tab. Recipes you
have to find otherwise - behind reputation, or not on the auction house - are used once you know them, or once
you've seen a trainer teach them, and the Route tab's Find the recipe list says who sells each one, which quest
gives it or what drops it.

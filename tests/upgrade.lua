local client=dofile("tests/support/client.lua")
local toc=assert(io.open("PocketArchivist/PocketArchivist.toc")):read("*a")
local version=assert(toc:match("## Version: ([^\r\n]+)"))
for _,prior in ipairs({"1.0.0","1.1.1","1.1.2-beta.7","1.1.2-beta.10","1.1.2","1.1.3-beta.8","1.1.3-beta.9"}) do
    PocketArchivistGuide={seenVersion=prior,level=3,autoUpdates=true,
        banners={Alliance=true},greetingVoices={Gnome=true,Human=true},bookSounds=false}
    PocketArchivistNotebook={["Item:4306"]={kind="Item",id=4306,title="Silk Cloth",note="For bags",bookmarked=true}}
    PocketArchivistPosition={x=.15,y=-.12}
    PocketArchivistRecent={{kind="Item",id=4306,title="Silk Cloth"}}
    PocketArchivistMaterials={[4306]={title="Silk Cloth",goal=20}}
    PocketArchivistRecipes={[3839]={recipeID=3839,name="Bolt of Silk Cloth",
        reagentSlotSchematics={{quantityRequired=4,reagents={{itemID=4306}}}}}}
    local sim=client()
    local a=sim.archive
    sim:login()
    local b=PocketArchivistBook
    assert(b.guidePage:IsVisible() and b.guidePage.view=="updates",prior)
    local notes = a.Guide.ReleaseText(true)
    assert(notes:find(version.." — ",1,true))
    if prior == "1.1.2" or prior:find("1.1.3-beta.",1,true) then
        assert(notes:find("1.1.3 — Hunting Grounds",1,true) == 1)
        assert(not notes:find("1.1.3-beta.",1,true))
    end
    sim:click(b.guidePage.accept)
    assert(PocketArchivistGuide.seenVersion==version and a.Guide.Level()==3)
    assert(PocketArchivistGuide.bookSounds==false and PocketArchivistGuide.greetingVoices.Human)
    assert(a.SavedPage("Item",4306).bookmarked and a.SavedPage("Item",4306).note=="For bags")
    assert(PocketArchivistPosition.x==.15 and PocketArchivistPosition.y==-.12)
    assert(a.NotebookPages("Recent")[1].id==4306)
    assert(a.Recipes.UsedIn(4306)[1].recipeID==3839 and a.Ledger.Entries()[1].goal==20)
    PocketArchivistRecent,PocketArchivistMaterials,PocketArchivistRecipes=nil,nil,nil
    assert(#a.NotebookPages("Recent")==0 and #a.Ledger.Entries()==0 and #a.Recipes.UsedIn(4306)==0)
    assert(a.SavedPage("Item",4306).note=="For bags")
end
print("Seven upgrade fixtures retained settings, placement, bookmarks, notes, recent entries, goals and recipes")

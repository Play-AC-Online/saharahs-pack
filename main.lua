-- Saharah's Pack: trade carpets with Saharah, read the letter she sends, and
-- wear her old pack. D-pad left and right switch tools while it is on. D-pad
-- up in the Able Sisters' shop paints it.

local PAINT_PRICE = 350 -- what Mabel asks for a design

---------------------------------------------------------------- wearing it

local wearer -- the name of the player with the pack on

local function has_pack_on()
  local player = game.player()
  return player ~= nil and player.name == wearer
end

local function wear()
  if cmd.set_back("saharah_pack", store.player.get("design")) then
    wearer = game.player().name
  end
end

-- The game forgets the pack when it restarts. store.player is empty away from
-- home, and nothing is set then, so the pack stays as it was.
on("scene_entered", function(e)
  if settings.get("start_with_pack") and not has_pack_on() then
    store.player.set("pack", true)
  end
  if store.player.get("pack") then wear() end

  if e.name == "able_sisters" and store.player.get("pack") and not store.player.get("told_paint") then
    store.player.set("told_paint", true)
    cmd.show_line("Press up on the D-pad in here to have your pack painted.")
  end
end)

--------------------------------------------------------------- getting it

-- Her trade is a carpet of yours and some Bells for one of hers.
on("item_bought", function(e)
  if e.shop == "saharah" and not store.player.get("pack") then
    cmd.send_letter({ template = "pack" })
  end
end)

on("letter_read", function(e)
  if e.letter ~= "playac.saharahs-pack:pack" or store.player.get("pack") then return end
  store.player.set("pack", true)
  wear()
  cmd.show_line("You put on Saharah's old pack!")
end)

--------------------------------------------------------- switching tools

local ORDER = { "shovel", "net", "rod", "axe", "umbrella" }

local function switch_tool(step)
  local in_hand = game.player().tool
  local have = {}
  if in_hand then have[in_hand] = true end
  for _, item in ipairs(game.pockets()) do
    if item.tool then have[item.tool] = true end
  end

  local tools, current = {}, 0
  for _, tool in ipairs(ORDER) do
    if have[tool] then
      tools[#tools + 1] = tool
      if tool == in_hand then current = #tools end
    end
  end
  if #tools == 0 then return end

  -- Slot 0 is empty hands, so tools[0] is nil and puts the tool away.
  local _, _, code = cmd.hold_tool(tools[(current + step) % (#tools + 1)])

  -- No empty pocket to put it in: carry on to the other end.
  if code == "command-no-room" then
    cmd.hold_tool(step > 0 and tools[1] or tools[#tools])
  end
end

------------------------------------------------------------- painting it

local question, asking_for -- the open question's id, and its first design
local payment, design      -- the open payment's id, and the design it buys

local function ask(text, choices, first)
  question, asking_for = cmd.ask({ text = text, choices = choices }), first
end

on("question_answered", function(e)
  if e.id ~= question or not e.choice then return end
  if asking_for then
    design = asking_for + e.choice - 1
    local id, _, code = cmd.take_bells({ amount = PAINT_PRICE })
    payment = id
    if code == "command-not-held" then cmd.show_line("Painting costs " .. PAINT_PRICE .. " Bells.") end
  elseif e.choice <= 2 then
    local first = e.choice == 1 and 1 or 5
    local choices = {}
    for i = 1, 4 do choices[i] = "Design " .. first + i - 1 end
    ask("Which of your designs?", choices, first)
  elseif e.choice == 3 and store.player.get("design") then
    store.player.set("design", nil)
    wear()
    cmd.show_line("Your pack is plain leather again.")
  end
end)

on("command_finished", function(e)
  if e.command == "take_bells" and e.id == payment and e.ok then
    store.player.set("design", design)
    wear()
  end
end)

----------------------------------------------------------------- buttons

on("button_pressed", function(e)
  if not has_pack_on() then return end
  if e.button == "dpad_up" then
    if game.place().name == "able_sisters" and store.player.get("pack") then
      local choices = { "Designs 1 to 4", "Designs 5 to 8", "Never mind" }
      if store.player.get("design") then table.insert(choices, 3, "Leather again") end
      ask("Paint your pack?", choices)
    end
  elseif not remote.version("playac.quick-tools") then -- it switches tools already
    if e.button == "dpad_right" then
      switch_tool(1)
    elseif e.button == "dpad_left" then
      switch_tool(-1)
    end
  end
end)

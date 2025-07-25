function hide_app()
    local thisapp = hs.application.frontmostApplication()
    if thisapp then
        hs.application.hide(thisapp)
    end
end

-- global variable, toggle between quarter-size and maximized
windowsize = 1
function resize()
    local ctx = getWindowContext()
    if not ctx then return end
    
    if windowsize == 0 then
        -- Quarter size (top-left)
        local cell = Cell(0, 0, 0.5 * ctx.screenGrid.w, 0.5 * ctx.screenGrid.h)
        grid.set(ctx.window, cell, ctx.screen)
    elseif windowsize == 1 then
        -- Maximized
        local cell = Cell(0, 0, ctx.screenGrid.w, ctx.screenGrid.h)
        grid.set(ctx.window, cell, ctx.screen)
    end
    windowsize = (windowsize + 1) % 2
end


function snap_window(dir)
    local ctx = getWindowContext()
    if not ctx then return end
    
    local currentCell = ctx.windowGrid
    
    if dir == 'left' then
        currentCell.x = 0
    elseif dir == 'right' then
        currentCell.x = ctx.screenGrid.w - currentCell.w
    elseif dir == 'up' then
        currentCell.y = 0
    elseif dir == 'down' then
        currentCell.y = ctx.screenGrid.h - currentCell.h
    end
    
    grid.set(ctx.window, currentCell, ctx.screen)
end

function call_app(app_name)
    local app = hs.application.get(app_name)
    if app then
        app:activate()
    else
        hs.application.launchOrFocus(app_name)
    end
end

local ch = {"cmd", "ctrl"}
local cah = {"cmd", "alt", "ctrl"}
local cahs = {"cmd", "alt", "ctrl", "shift"}


-- Stolen from: https://github.com/S1ngS1ng/HammerSpoon/blob/master/init.lua
hs.window.animationDuration = 0

grid = require "hs.grid"
grid.setMargins('0, 0')

local screenwatcher = hs.screen.watcher.new(function()
      -- Reinitialize grids when screens change
      for index,screen in pairs(hs.screen.allScreens()) do
        if screen:frame().w / screen:frame().h > 2 then
          grid.setGrid('10 * 4', screen)
        else
          if screen:frame().w < screen:frame().h then
            grid.setGrid('4 * 8', screen)
          else
            grid.setGrid('8 * 4', screen)
          end
        end
      end
  end)
  screenwatcher:start()
-- Set screen grid depending on resolution
  -- TODO: set grid according to pixels
for index,screen in pairs(hs.screen.allScreens()) do
  if screen:frame().w / screen:frame().h > 2 then
    -- 10 * 4 for ultra wide screen
    grid.setGrid('10 * 4', screen)
  else
    if screen:frame().w < screen:frame().h then
      -- 4 * 8 for vertically aligned screen
      grid.setGrid('4 * 8', screen)
    else
      -- 8 * 4 for normal screen
      grid.setGrid('8 * 4', screen)
    end
  end
end
function Cell(x, y, w, h)
  return hs.geometry(x, y, w, h)
end

-- Simplified window context helper
function getWindowContext()
  local win = hs.window.focusedWindow()
  if not win then return nil end
  
  local screen = win:screen()
  if not screen then return nil end
  
  return {
    window = win,
    screen = screen,
    screenGrid = grid.getGrid(screen),
    windowGrid = grid.get(win)
  }
end

local function throwLeft()
  local ctx = getWindowContext()
  if ctx then
    ctx.window:moveOneScreenWest()
  end
end

local function throwRight()
  local ctx = getWindowContext()
  if ctx then
    ctx.window:moveOneScreenEast()
  end
end

local function leftHalf()
  local ctx = getWindowContext()
  if ctx then
    local cell = Cell(0, 0, 0.5 * ctx.screenGrid.w, ctx.screenGrid.h)
    grid.set(ctx.window, cell, ctx.screen)
  end
end

local function rightHalf()
  local ctx = getWindowContext()
  if ctx then
    local cell = Cell(0.5 * ctx.screenGrid.w, 0, 0.5 * ctx.screenGrid.w, ctx.screenGrid.h)
    grid.set(ctx.window, cell, ctx.screen)
  end
end

local function topHalf()
  local ctx = getWindowContext()
  if ctx then
    local cell = Cell(0, 0, ctx.screenGrid.w, 0.5 * ctx.screenGrid.h)
    grid.set(ctx.window, cell, ctx.screen)
  end
end

local function bottomHalf()
  local ctx = getWindowContext()
  if ctx then
    local cell = Cell(0, 0.5 * ctx.screenGrid.h, ctx.screenGrid.w, 0.5 * ctx.screenGrid.h)
    grid.set(ctx.window, cell, ctx.screen)
  end
end

hs.hotkey.bind(ch, "H", function()
    leftHalf()
end)
hs.hotkey.bind(ch, "J", function()
    bottomHalf()
end)
hs.hotkey.bind(ch, "K", function()
    topHalf()
end)
hs.hotkey.bind(ch, "L", function()
    rightHalf()
end)

hs.hotkey.bind(cah, "H", function() throwLeft() end)
hs.hotkey.bind(cah, "L", function() throwRight() end)

-- Reload hammerspoon config
hs.hotkey.bind(ch,"Q", function () hs.reload() end)

----- Call specific applications
hs.hotkey.bind(ch,"Y", function() call_app("firefox") end)
hs.hotkey.bind(ch,"C", function() call_app("chrome") end)
hs.hotkey.bind(ch,"I", function() call_app("iTerm2") end)
hs.hotkey.bind(ch,"O", function() call_app("MacVim") end)
hs.hotkey.bind(ch,"E", function() call_app("Evernote") end)
hs.hotkey.bind(ch,"F", function() call_app("Finder") end)
hs.hotkey.bind(ch,"P", function() call_app("Preview") end)
hs.hotkey.bind(ch,"U", function() call_app("Spotify") end)
hs.hotkey.bind(ch,";", function() call_app("Microsoft Outlook") end)
-----

hs.hotkey.bind(ch, "M", function() hide_app() end)
hs.hotkey.bind(ch,"R", function() resize() end)


----- Spotify -----
-- play/pause spotify
hs.hotkey.bind(ch, "Space", function()
    if hs.spotify.isRunning() then
        hs.spotify.playpause()
    end
end)

hs.hotkey.bind(ch, "Right", function()
    if hs.spotify.isRunning() then
        hs.spotify.next()
    end
end)

hs.hotkey.bind(ch, "Left", function()
    if hs.spotify.isRunning() then
        hs.spotify.previous()
    end
end)
-----



hs.notify.new({title="Hammerspoon", informativeText="Config loaded"}):send()

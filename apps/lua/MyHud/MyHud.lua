-- MyHud • Assetto Corsa + CSP
local fmt, floor, min, max, abs = string.format, math.floor, math.min, math.max, math.abs
local function limit(x, a, b) return max(a, min(x,b)) end
local function valid(t) return t and t > 0 and t < 86400000 end
local function lapTime(t)
  if not valid(t) then return '-:--.---' end
  return fmt('%d:%02d.%03d',floor(t/60000),floor(t/1000)%60,t%1000)
end

-- id, reserved, default x/y (%), width, height in 1920x1080 design units.
local panels = {
  {'timing',false, 2.7,4.7, 382,128},
  {'session',false, 50,0, 372,42},
  {'tyres',false, 77,99, 148,198},
  {'dash',false, 99.3,99, 368,225},
  {'board',false, 50,53, 1700,844},
  {'map',false, 2.7,30, 278,246},
  {'mfd',false, 98,48, 410,282},
  {'leds',false, 50,91, 314,38},
  {'radar',false, 50,19, 184,156}
}
local layout = {language="en", translateMFD=true, enabled=true, pcClock=true, noFrost=true, zoom=100, hold=false, pedals=true, fuel=true, aids=true,
  delta=true, times=true, position=true, timer=true, temps=false, pressure=true, psiDelta=true, clock=true,
  fixedMap=false, headingUp=true, multiColors=true, mapColors="", mapModels="", record=true, radarRed=.8, radarTransparency=96, radarGridOpacity=20, radius=175, rotation=180, opacity=65, tyreFree=false, flipClutch=false,
  gt=false,backGT=0,backRound=0,sidesGT=0,sidesRound=0,
  rel=true, overall=true, electronics=true, pit=true}
local defs = {}
for _,p in ipairs(panels) do
  local id = p[1]
  defs[id] = p
  -- A negative value follows the existing shared setting. Keep the saved radar
  -- transparency as the single source of truth for that panel.
  if id~='radar' then layout[id..'Dim']=-1 end
  layout[id],layout[id..'X'],layout[id..'Y'],layout[id..'Scale'] = true,p[3],p[4],100
end
-- Keep both sets in CSP's persistent app storage. Never write AC's controls.ini.
local actions={
  {'board',false,84},{'page',false,78},{'hud',false,85},
  {'cycle',false,77},{'previous',false,nil},{'close',false,79},
  {'up',false,73},{'down',false,75},
  {'less',false,74},{'more',false,76},{'apply',false,86}
}
for n=1,2 do
  for _,a in ipairs(actions) do
    local id='bind'..n..'_'..a[1]
    layout[id..'_key']=a[3] and ('2:'..a[3]) or ''
    layout[id..'_wheel']=''
  end
end
local cfg=ac.storage(layout)
local L=require('MyHudLanguages')
local T,M
local function useLanguage()
  T=L[cfg.language] or L.en
  if type(T.menu)~='string' then T=L.en end
  M=cfg.translateMFD and T or L.en
end
useLanguage()
-- IDs are never derived from translated labels. DWrite supports non-Latin
-- scripts without depending on the current CSP ImGui font atlas.
local D={font='Segoe UI:@System',white=rgbm(1,1,1,1)}
function D.fit(str,size,w)
  if ui.measureDWriteText then
    local x=ui.measureDWriteText(str,size).x
    if x>w and w>0 then return size*w/x end
  end
  return size
end
function D.caption(str,left,right,align)
  local a,b=ui.itemRectMin(),ui.itemRectMax()
  a=vec2(a.x+(left or 4),a.y)
  b=vec2(b.x-(right or 4),b.y)
  ui.dwriteDrawTextClipped(str,D.fit(str,15,b.x-a.x),a,b,align or ui.Alignment.Center,ui.Alignment.Center,false,D.white)
end
function D.btn(id,str,w,h)
  local hit=ui.button('##'..id,vec2(w,h or 26))
  D.caption(str)
  return hit
end
function D.text(str,w,c)
  w=w or D.width
  ui.dwriteTextAligned(str,D.fit(str,15,w),ui.Alignment.Start,ui.Alignment.Center,vec2(w,21),false,c or D.white)
end
function D.toggle(id,str,active,w)
  local hit=ui.checkbox('##'..id,active)
  ui.sameLine()
  D.text(str,(w or D.width)-34)
  return hit or ui.itemClicked()
end
function D.panel(id)
  if id=='leds' then return 'LED / RPM' end
  if id=='radar' then return T.radar end
  if id=='mfd' then return 'MFD' end
  if id=='tyres' then return T.tyres..' / '..T.brakes end
  return T[id]
end
function D.action(id)
  if id=='hud' then return 'HUD' end
  if id=='cycle' then return T.next..' · MFD' end
  if id=='previous' then return T.previous..' · MFD' end
  if id=='close' then return T.hide..' MFD' end
  return T[id]
end
function D.footer()
  return 'Delete  '..T.clear..'     /     Esc  '..T.cancel
end
function D.special(t)
  return t==L.ka or t==L.hy
end
local input={}
do
  local listening,notice,noticeTTL=nil,nil,0
  local devices,deviceAge,deviceCount={},10,-1
  local modNames={ [0]='', 'Ctrl+', 'Alt+', 'Ctrl+Alt+', 'Shift+', 'Ctrl+Shift+', 'Alt+Shift+', 'Ctrl+Alt+Shift+' }
  local keyNames={[8]='Bksp',[9]='Tab',[13]='Enter',[32]='Space',[33]='PgUp',[34]='PgDn',
    [35]='End',[36]='Home',[37]='←',[38]='↑',[39]='→',[40]='↓',[45]='Ins'}
  local dirs={'N','NE','E','SE','S','SW','W','NW'}
  local padNames={'↑','↓','←','→','Start','Back','LS','RS','LB','RB','L2','R2','A','B','X','Y'}
  local function keyLabel(code)
    if code>=48 and code<=57 or code>=65 and code<=90 then return string.char(code) end
    if code>=112 and code<=135 then return 'F'..(code-111) end
    if code>=96 and code<=105 then return 'Num '..(code-96) end
    return keyNames[code] or 'VK '..code
  end
  local function mods(gui)
    return (gui.ctrlDown and 1 or 0)+(gui.altDown and 2 or 0)+(gui.shiftDown and 4 or 0)
  end
  local function hardwareID(j)
    local guid=ac.getJoystickInstanceGUID(j)
    if guid and guid~='' then return guid:upper() end
    return 'NAME:'..(ac.getJoystickName(j) or ''):upper()
  end
  local function scanDevices()
    devices={}
    deviceCount=ac.getJoystickCount()
    for j=0,deviceCount-1 do
      local guid=hardwareID(j)
      if devices[guid]~=nil then devices[guid]=false
      else devices[guid]={index=j,name=ac.getJoystickName(j) or 'DirectInput',
        buttons=ac.getJoystickButtonsCount(j),povs=ac.getJoystickDpadsCount(j)} end
    end
    deviceAge=0
  end
  local function pov(j,p)
    local v=ac.getJoystickDpadValue(j,p)
    if not v or v<0 or v>36000 then return -1 end
    return floor((v+2250)/4500)%8
  end
  local function readBinding(b)
    local ks,ws=cfg[b.id..'_key'],cfg[b.id..'_wheel']
    local m,k=ks:match('^(%d+):(%d+)$')
    b.mod,b.key=tonumber(m),tonumber(k)
    b.keyText=b.key and (modNames[b.mod] or '')..keyLabel(b.key) or '—'
    local kind,idx,d,id=ws:match('^(%a):(%d+):(%d+):(.+)$')
    b.kind,b.idx,b.dir,b.guid=kind,tonumber(idx),tonumber(d),id
    if kind=='B' then b.wheelText='B '..(b.idx+1)
    elseif kind=='D' then b.wheelText='POV '..(b.idx+1)..' '..(dirs[b.dir+1] or '?')
    elseif kind=='P' then b.wheelText='Pad '..(b.idx+1)..' '..(padNames[b.dir+1] or '?')
    else b.wheelText='+' end
  end
  local function wheelDown(b)
    if not b.kind then return false end
    if b.kind=='P' then return ac.isGamepadButtonPressed(b.idx,2^b.dir) end
    local dev=devices[b.guid]
    if not dev then return false end
    if b.kind=='B' and b.idx<dev.buttons then return ac.isJoystickButtonPressed(dev.index,b.idx) end
    if b.kind=='D' and b.idx<dev.povs then return pov(dev.index,b.idx)==b.dir end
    return false
  end
  local button={}
  function button:pressed() return self.edge end
  function button:down() return self.active end
  function button:boundTo()
    if self.kind then return self.wheelText end
    if self.key then return self.keyText end
  end
  function input.profile(n)
    local p={}
    for _,a in ipairs(actions) do
      local b=setmetatable({name=a[1],id='bind'..n..'_'..a[1]},{__index=button})
      readBinding(b)
      p[a[1]]=b
    end
    return p
  end
  local function report(s)
    listening,notice,noticeTTL=nil,s,5
  end
  function input.cancel()
    listening,notice,noticeTTL=nil,nil,0
  end
  local function commit(profile,value)
    local b,suffix=listening.button,listening.suffix
    if value~='' then
      for _,other in pairs(profile) do
        if other~=b and cfg[other.id..suffix]==value then
          report(T.used..' — '..D.action(other.name))
          return
        end
      end
    end
    cfg[b.id..suffix]=value
    readBinding(b)
    if cfg[b.id..suffix]~=value then report(T.error..' / CSP') return end
    b.blocked=true
    report((value=='' and T.clear or T.assigned)..' — '..D.action(b.name))
  end
  local function heldButtons()
    local hits={}
    for guid,dev in pairs(devices) do
      if dev then
        for i=0,dev.buttons-1 do
          if ac.isJoystickButtonPressed(dev.index,i) then hits[#hits+1]='B:'..i..':0:'..guid end
        end
        for i=0,dev.povs-1 do
          local d=pov(dev.index,i)
          if d>=0 then hits[#hits+1]='D:'..i..':'..d..':'..guid end
        end
      end
    end
    for p=0,7 do
      for d=0,15 do
        if ac.isGamepadButtonPressed(p,2^d) then hits[#hits+1]='P:'..p..':'..d..':PAD' end
      end
    end
    return hits
  end
  local function listen(profile,gui,dt)
    local l=listening
    l.timeout=l.timeout-dt
    if l.timeout<=0 or not ac.isWindowOpen('main') or ac.isKeyPressed(27) then
      report(T.cancel)
    elseif ac.isKeyPressed(46) then commit(profile,'')
    elseif l.suffix=='_key' then
      for k=8,254 do
        if k~=16 and k~=17 and k~=18 and k~=91 and k~=92 and (k<160 or k>165) and ac.isKeyPressed(k) then
          commit(profile,mods(gui)..':'..k)
          return
        end
      end
    else
      local hits=heldButtons()
      for _,id in ipairs(hits) do
        if not l.initial[id] then commit(profile,id) return end
      end
      l.initial={}
      for _,id in ipairs(hits) do l.initial[id]=true end
    end
  end
  function input.poll(profile,gui,dt,rep)
    deviceAge=deviceAge+dt
    noticeTTL=noticeTTL-dt
    if deviceAge>=1 or deviceCount~=ac.getJoystickCount() then scanDevices() end
    local capturing=listening~=nil
    if capturing then listen(profile,gui,dt) end
    local blocked=capturing or ac.getSim().isWindowForeground==false
    local mask=mods(gui)
    if rep and not gui.altDown and ac.isKeyDown(18) then mask=mask+2 end
    for _,b in pairs(profile) do
      local playback=rep and (b==profile.cycle or b==profile.previous or b==profile.close)
      local held=wheelDown(b)
      local match=b.key and b.mod==mask
      local keyDown=match and ac.isKeyDown(b.key) or false
      -- Replay controls can capture the keyboard. Keep wheel/POV independent,
      -- and never treat ordinary typing as an MFD shortcut.
      local capture=gui.wantCaptureKeyboard and not (playback and mask==2)
      local down=held or keyDown
      if blocked or (capture and not playback) then b.blocked=down end
      local ignore=blocked or b.blocked
      if not down then b.blocked=false end
      local keyEdge=not capture and match and (ac.isKeyPressed(b.key) or (playback and keyDown and not b.keyHeld))
      b.edge=not ignore and ((held and not b.prev) or keyEdge) or false
      b.active=not ignore and (held or (keyDown and not capture))
      b.prev=held
      b.keyHeld=keyDown
    end
    return capturing
  end
  function input.stopHeld(profile)
    for _,b in pairs(profile) do b.blocked=true b.active=false b.edge=false end
  end
  function input.status()
    if listening then D.text(T.press..'     /     '..D.footer(),nil,rgbm(1,.8,.2,1))
    elseif noticeTTL>0 then D.text(notice,nil,rgbm(.7,.94,1,1))
    else D.text(T.press..'     /     '..D.footer()) end
    D.text(T.action,D.width*.42)
    ui.sameLine(D.width*.45) D.text(T.key,D.width*.25)
    ui.sameLine(D.width*.73) D.text(T.wheel,D.width*.25)
  end
  local function field(b,suffix,label,w)
    local armed=listening and listening.button==b and listening.suffix==suffix
    if D.btn(b.id..suffix,armed and T.press or label,w,24) then
      if armed then input.cancel() return end
      listening={button=b,suffix=suffix,timeout=12,initial={}}
      if suffix=='_wheel' then
        scanDevices()
        for _,id in ipairs(heldButtons()) do listening.initial[id]=true end
      end
    end
    if ui.itemHovered() then
      local dev=b.guid and devices[b.guid]
      local extra=suffix=='_wheel' and b.kind and b.kind~='P' and ('  /  '..(dev and dev.name or T.wheel..' — '..T.off)) or ''
      ui.setTooltip(D.action(b.name)..'  /  '..label..extra..'\n'..T.press..'   /   '..D.footer())
    end
  end
  function input.row(title,b)
    D.text(title,D.width*.43)
    ui.sameLine(D.width*.45)
    field(b,'_key',b.keyText,D.width*.26)
    ui.sameLine(D.width*.73)
    local offline=b.kind and b.kind~='P' and not devices[b.guid]
    field(b,'_wheel',(offline and '! ' or '')..b.wheelText,D.width*.26)
  end
end
local profiles={input.profile(1),input.profile(2)}
local keys=profiles[cfg.gt and 2 or 1]
local open,page,follow=false,1,true
local selected,tab,mode,cursor=1,1,0,1
local editing,drag,rects,editTable=false,nil,{},false
local function showBoard(value)
  if value and not open then follow=true end
  open=value
end
local controls,activeLook
local function carInputs()
  if not controls then controls=ac.overrideCarControls() end
  return controls
end
local function endLook()
  if activeLook and controls then controls[activeLook]=false end
  activeLook=nil
end
ac.onRelease(endLook)
local function sharedChoice() return cfg.gt and cfg.backGT or cfg.backRound end
local function sideChoice() return cfg.gt and cfg.sidesGT or cfg.sidesRound end
-- A button held while editing a value must be released before it can move the camera.
local function wantLook(key,allowed)
  if not key then return false end
  if not key:down() then key.waitLook=false return false end
  if not allowed then key.waitLook=true end
  return not key.waitLook
end
local function sharedLook(allowed)
  local choice=sharedChoice()
  local back=wantLook(choice==1 and keys.up or choice==2 and keys.down or nil,allowed)
  local sides=sideChoice()
  local left=wantLook(sides==1 and keys.less or sides==2 and keys.more or nil,allowed)
  local right=wantLook(sides==1 and keys.more or sides==2 and keys.less or nil,allowed)
  local target
  if back then target='lookBack'
  elseif left~=right then
    target=left and 'lookLeft' or 'lookRight'
  end
  if activeLook~=target then endLook() end
  if target then
    local ctl=carInputs()
    if ctl then ctl[target]=true activeLook=target end
  end
end

local focusID,replay,lastFrame=0,false,-1
local function replaying(sim) return sim.isReplayActive or sim.isReplayOnlyMode or false end
local function present(c,i)
  return c and (i==0 or c.isConnected or replay and (c.isActive or i==focusID)
    or c.isAIControlled and c.isActive and not c.isHidingLabels and not ac.getSim().isOnlineRace)
end

-- Optional CSP recording extension. Each group has a stable layout for eight cars.
-- Old replays have zero-filled streams, identified by the absent "ok" marker.
local streams,results,lb,clockNow={}, {}, {},0
local function streamFor(i)
  if not ac.ReplayStream or not ac.StructItem then return nil end
  local index=floor(i/8)
  if streams[index]==nil then
    local ok,data=pcall(function()
      local T=ac.StructItem
      local fields={T.key('MyHud.v12.telemetry.'..index)}
      for j=0,7 do
        fields['best'..j]=T.uint32()
        fields['last'..j]=T.uint32()
        fields['laps'..j]=T.uint16()
        fields['wheel'..j]=T.int16()
        fields['gas'..j]=T.uint8()
        fields['brake'..j]=T.uint8()
        fields['clutch'..j]=T.uint8()
        fields['ok'..j]=T.uint8()
        for k=1,3 do fields['split'..k..'_'..j]=T.uint32() end
      end
      return ac.ReplayStream(fields,nil,2)
    end)
    streams[index]=ok and data or false
  end
  return streams[index],i%8
end
local function byte(x)
  if not x or x~=x or x<0 or x>1.001 then return 255 end
  return floor(limit(x,0,1)*200+.5)
end
local function readByte(x)
  if x<=200 then return x/200 end
end
local function extra(sim,c,i,r)
  local st,j=streamFor(i)
  if not st then return end
  if replay then
    if st['ok'..j]~=12 then return end
    r.recorded=true
    r.gas=readByte(st['gas'..j])
    r.brake=readByte(st['brake'..j])
    r.clutch=readByte(st['clutch'..j])
    r.steer=st['wheel'..j]/10
    r.savedBest,r.savedLast,r.savedLaps=st['best'..j],st['last'..j],st['laps'..j]
    -- The high bit of the uint32 LAST field was unused in old recordings.
    r.savedBad=r.savedLast>=2147483648
    if r.savedBad then r.savedLast=r.savedLast-2147483648 end
    r.savedSplits=r.savedSplits or {}
    for k=1,3 do
      local t=st['split'..k..'_'..j]
      r.savedSplits[k]=valid(t) and t or nil
    end
  elseif cfg.record then
    st['ok'..j]=12
    st['gas'..j]=byte(c.gas)
    st['brake'..j]=byte(c.brake)
    st['clutch'..j]=byte(c.clutch)
    st['wheel'..j]=limit(c.steer*10,-32767,32767)
    st['laps'..j]=limit(r.laps,0,65535)
    st['best'..j]=valid(r.best) and r.best or 0
    st['last'..j]=valid(r.last) and r.last+(r.lastBad and 2147483648 or 0) or 0
    local a=r.best==c.bestLapTimeMs and c.bestLapSplits or nil
    for k=1,3 do st['split'..k..'_'..j]=a and #a>=k and valid(a[k-1]) and a[k-1] or 0 end
  else st['ok'..j]=0 end
end
local function completed(n)
  return n and n>0 and n<65535 and n or 0
end
local function readLeaderboard(sim)
  local snapshot,slots={},{}
  local practice=sim.isOnlineRace and not replay and sim.raceSessionType==ac.SessionType.Practice
  local offline=not sim.isOnlineRace and not replay
  local timed=sim.raceSessionType==ac.SessionType.Practice or sim.raceSessionType==ac.SessionType.Qualify
  if practice then
    for i=0,sim.carsCount-1 do
      local c=ac.getCar(i)
      if present(c,i) and c.sessionID~=nil then
        local sid=c.sessionID
        if slots[sid]==nil then slots[sid]=i else slots[sid]=false end
      end
    end
  end
  local function take(car,e)
    if car==nil then return end
    local sid=car.sessionID
    local i=slots[sid] or car.index
    if not i or i<0 or i>=sim.carsCount or (not e and i==0) then return end
    local live=ac.getCar(i)
    if not live or (not offline and sid~=nil and live.sessionID~=sid) then return end
    local best=e and e.bestLapTimeMs or 0
    local laps=e and completed(e.laps) or 0
    if (practice or offline) and i~=0 then
      -- Only a timed session can publish a lap in the non-race time column.
      if timed and not valid(best) and e and e.raceMode==false and valid(e.totalTimeMs)
          and e.totalTimeMs>=1000 and not valid(live.bestLapTimeMs) then
        best=e.totalTimeMs
      end
      if not valid(best) then best=car.bestLapTimeMs end
      laps=max(laps,completed(car.sessionLapCount))
    end
    local row=snapshot[i] or {sid=live.sessionID,laps=0,best=0}
    snapshot[i]=row
    row.laps=max(row.laps,laps)
    if valid(best) and (not valid(row.best) or best<row.best) then row.best=best end
  end
  local sess=ac.getSession(sim.currentSessionIndex)
  if (practice or offline) and (not sess or sess.type and sess.type~=sim.raceSessionType) then
    local match
    for k=0,(sim.sessionsCount or 0)-1 do
      local candidate=ac.getSession(k)
      if candidate and candidate.type==sim.raceSessionType and not candidate.isOver then
        if match then match=nil break end
        match=candidate
      end
    end
    sess=match
  end
  local rows=sess and sess.leaderboard
  if rows then
    local function readEntry(k)
      local e=rows[k]
      if e~=nil then take(e.car,e) end
    end
    -- Ignore only the broken entry when a slot is being disconnected.
    for k=0,#rows-1 do pcall(readEntry,k) end
  end
  if (practice or offline) and type(ac.getCar)=='table' and ac.getCar.leaderboard then
    local function readRank(k) take(ac.getCar.leaderboard(k),nil) end
    for k=0,sim.carsCount-1 do pcall(readRank,k) end
  end
  return snapshot
end
local lastLB,lbSession,lbAge,lbType=-1e9,-1,0,nil
local finishes,age={},1
local playerQueue={}
-- CSP 0.2.11 supplies a per-finish verdict. Older CSP builds expose only state flags.
if ac.onLapCompleted then
  ac.onLapCompleted(-1,function(i,ms,legal,_,n)
    if not replay and valid(ms) and type(legal)=='boolean' then
      local note={ms=ms,bad=not legal,n=n}
      if i==0 then playerQueue[#playerQueue+1]=note else finishes[i]=note end
    end
  end)
end
-- Personal laps are individual finishes. Only the player's confirmed laps can
-- improve BEST. AC's raw car and session best can include a provisional first lap.
local personal={}
do
  local book
  local function rebuild()
    local best=book.seed
    for _,lap in ipairs(book.laps) do
      if lap.legal==true and valid(lap.ms) then best=min(best or lap.ms,lap.ms) end
    end
    book.best=best
    age=1
  end
  local function append(now)
    local lap={at=now}
    book.laps[#book.laps+1]=lap
    book.last=lap
    return lap
  end
  function personal.reset()
    book,playerQueue=nil,{}
  end
  local function start(sim,c,n,prev,info,now)
    book={index=sim.currentSessionIndex,kind=sim.raceSessionType,laps={},events={},n=n,prev=prev}
    if n==0 or not valid(prev) then return end
    -- A HUD loaded partway through the session may already have a prior PB.
    -- Never seed from the first lap, or from another copy of LAST.
    if n>=2 then
      local old=info and valid(info.best) and info.best or c.bestLapTimeMs
      if valid(old) and abs(old-prev)>10 and (c.isLastLapValid~=false or old>prev) then book.seed=old end
    end
    local lap=append(now)
    lap.initial,lap.ms,lap.n,lap.legal=true,prev,n,c.isLastLapValid
    rebuild()
  end
  local function finish(note,now,n)
    local id=note.n and note.n>0 and note.n or nil
    local lap=id and book.events[id]
    local last=book.last
    -- A callback may precede or follow the state update. A later correction
    -- to an older lap must not change the colour or time of the current LAST.
    if lap and lap.ms~=note.ms and now-lap.at>2200 then lap=nil end
    if not lap and last and not last.event then
      local same=valid(last.ms) and abs(last.ms-note.ms)<=10
      if (not last.initial and now-last.at<2200 and (not last.counted or last.n==n))
        or (same and (last.n==id or (not id and last.n==n and not last.initial))) then lap=last end
    end
    if not lap then lap=append(now) end
    if id then book.events[id]=lap end
    lap.n,lap.ms,lap.event,lap.legal=n,note.ms,true,not note.bad
    lap.id=id
    rebuild()
  end
  function personal.update(sim,c,r,n,prev,info,now)
    if not book or book.kind~=sim.raceSessionType or book.index~=sim.currentSessionIndex then
      start(sim,c,n,prev,info,now)
    end
    local changed=valid(prev) and prev~=book.prev
    local increment=n>book.n
    local lap=book.last
    if #playerQueue>0 then
      for k=1,#playerQueue do finish(playerQueue[k],now,n) end
      playerQueue={}
      lap=book.last
      lap.counted=lap.counted or increment
      lap.received=lap.received or (valid(prev) and abs(prev-lap.ms)<=10)
    elseif changed or increment then
      -- Time and counter can change on separate physics ticks. Merge both
      -- observations into the same finish without applying an old flag to it.
      local nextCount=increment and lap and lap.counted
      local delayed=lap and lap.event and not nextCount and
        ((increment and lap.id==n) or (changed and not lap.received and abs(prev-lap.ms)<=10))
      if not lap or (now-lap.at>=2200 and not delayed) or lap.initial or nextCount then
        lap=append(now)
      end
      lap.counted=lap.counted or increment
      lap.n=n
      if lap.event then
        if changed then lap.received=true end
      else
        if changed then
          if lap.legal~=nil then lap.legal=nil rebuild() end
          lap.ms,lap.flagAt=prev,now
        elseif valid(prev) and not lap.ms then
          lap.same=prev
        end
      end
    end
    lap=book.last
    if lap and not lap.event and not lap.initial then
      -- Older CSP versions and missing callbacks: let the completed-lap flag
      -- settle. Current-lap validity and the cut counters are not verdicts.
      if not lap.ms and lap.same and now-lap.at>=350 then lap.ms=lap.same end
      if valid(lap.ms) and lap.ms==prev then
        local flag=c.isLastLapValid
        if lap.flag~=flag then lap.flag,lap.flagAt=flag,now end
        if flag~=nil and now-(lap.flagAt or now)>=200 and lap.legal~=flag then
          lap.legal=flag
          rebuild()
        end
      end
    end
    book.n,book.prev=n,prev
    r.official=book.best
    r.last=lap and lap.ms or 0
    r.lastBad=lap and lap.legal==false or false
    r.pending=lap and lap.legal==nil or false
    r.flashUntil=lap and lap.legal==true and not lap.initial and lap.at+5000 or -1
    r.flash,r.approxFlash=r.last,false
  end
end

local function offer(r,t)
  if valid(t) and not r.bad[t] and (not r.official or t<r.official) then
    r.candidates[t]=true
    r.official=t
    age=1
  end
end
local function disallow(r,t,n)
  if not valid(t) or r.bad[t] then return end
  -- A valid lap from an earlier lap number can tie an invalid lap to the millisecond.
  if r.verified[t] and r.verified[t]<n then return end
  r.bad[t],r.candidates[t]=true,nil
  if r.official==t then
    r.official=nil
    for old in pairs(r.candidates) do r.official=min(r.official or old,old) end
  end
  age=1
end
local function verdict(r,c,i,prev,n,changed,increment,crossed,now,ai,info)
  local note=finishes[i]
  finishes[i]=nil
  local new=changed or increment
  if crossed or new then
    if r.liveBad then r.pendingBad=now end
    r.liveBad=false
  end
  r.liveBad=not ai and c.physicsAvailable and not replay and c.isLapValid==false
  if note then
    r.note=note
    note.at=now
    if note.bad then disallow(r,note.ms,note.n or n)
    else
      r.bad[note.ms]=nil
      r.verified[note.ms]=note.n or n
      offer(r,note.ms)
    end
  end
  if r.note and new and prev~=r.note.ms and not note then r.note=nil end
  local flag=c.isLastLapValid
  local bad=flag==false or (r.recorded and r.savedBad)
  -- The AI's LAST flag can stay false even when AC publishes that exact PB.
  -- A specific finish callback still has priority over both state fields.
  if ai and valid(prev) and (prev==c.bestLapTimeMs or info and prev==info.best or r.verified[prev]) then
    bad=false
  end
  if r.pendingBad and now-r.pendingBad>1800 then r.pendingBad=nil end
  if new and r.pendingBad then bad=true end
  if r.note and r.note.ms==prev then bad=r.note.bad end
  if new then r.pendingBad=nil end
  if valid(prev) then
    if bad then
      -- Never blacklist a time on an AI flag alone. AC can publish it later.
      if not ai then disallow(r,prev,n) end
    elseif flag==true and (new or r.prev==nil) then
      if increment and changed then r.bad[prev]=nil end
      r.verified[prev]=n
    end
    r.lastBad=bad or r.bad[prev] or false
    if not r.lastBad and flag==true then offer(r,prev) end
  else r.lastBad=bad end
  if r.note and r.note.ms~=prev then
    r.last,r.lastBad=r.note.ms,r.note.bad
  elseif valid(prev) then r.last=prev end
end
-- Also compare accepted times while standings are closed and positions hidden.
local bestInSession
local function clearResults()
  bestInSession=nil
  finishes,age={},1
  results,lb,lastLB,lbSession,lbAge={},{},-1e9,-1,0
end
local function lapsUpdate(sim,dt)
  local quickest
  local now=replay and sim.replayFrameMs>0 and sim.replayCurrentFrame*sim.replayFrameMs or sim.time
  if now<clockNow or lbSession~=sim.currentSessionIndex or lbType~=sim.raceSessionType then
    clearResults()
    lbSession,lbType=sim.currentSessionIndex,sim.raceSessionType
  end
  clockNow=now
  local online=sim.isOnlineRace and not replay
  lbAge=lbAge+(dt or 0)
  local sync=now-lastLB>=400 or (not replay and lbAge>=.4)
    or (replay and (mode==1 or mode==2) and now~=lastLB)
  if sync then
    local ok,snapshot=pcall(readLeaderboard,sim)
    lb=ok and snapshot or {}
    lastLB,lbAge=now,0
  end
  for i=0,sim.carsCount-1 do
    local c=ac.getCar(i)
    if present(c,i) then
      local r=results[i]
      local name=online and (sync or not r) and ac.getDriverName(i) or nil
      if not r or r.sid~=c.sessionID or (name and r.name and name~=r.name) then
        r={sid=c.sessionID,flashUntil=-1,name=name,bad={},verified={},candidates={}}
        results[i]=r
      end
      if name then r.name=name end
      r.recorded=false
      if replay and not pcall(extra,sim,c,i,r) then streams[floor(i/8)]=false end
      local info=lb[i]
      if info and info.sid~=nil and info.sid~=c.sessionID then info=nil end
      local ai=i~=0 and not replay and not online
      local finish=ai and finishes[i]
      -- lapCount can start at zero on joining. A server snapshot is not a finish-line event.
      local observed=r.recorded and r.savedLaps or completed(c.lapCount)
      local count=observed
      local prev=r.recorded and valid(r.savedLast) and r.savedLast or c.previousLapTimeMs
      local best=r.recorded and valid(r.savedBest) and r.savedBest or c.bestLapTimeMs
      if not r.recorded and info then count=max(count,info.laps) end
      if online or ai then
        count=max(count,completed(c.sessionLapCount),r.laps or 0)
        if finish then count=max(count,completed(finish.n)) end
      end
      local pos=c.splinePosition
      local step=r.t and now-r.t or 0
      local crossed=r.p and r.p>.90 and pos<.10 and step>0 and step<1500
      local increment=r.count and observed==r.count+1
      local changed=r.prev~=nil and valid(prev) and prev~=r.prev
      if i==0 and not replay then
        personal.update(sim,c,r,observed,prev,info,now)
        r.best,r.approx=r.official or 0,false
      else
        if online and i~=0 and sim.raceSessionType==ac.SessionType.Practice then
          -- A remote LAST validity flag may default to false on join. It
          -- cannot reject a session best set before the first observed finish.
          if finishes[i] or crossed or increment and (valid(r.prev) or r.count>0)
              or changed and valid(r.prev) then r.seenFinish=true end
          if not r.seenFinish then
            local prior=info and valid(info.best) and info.best or best
            if valid(prior) then
              r.bad[prior]=nil
              r.verified[prior]=-1
              offer(r,prior)
            end
          end
        end
        verdict(r,c,i,prev,observed,changed,increment,crossed,now,ai,info)
        offer(r,best)
        if info and (not replay or not r.recorded and not valid(best)) then offer(r,info.best) end
        local event=crossed or increment or (changed and pos<.12) or finish
        if r.p and (replay and step>1500 or (abs(pos-r.p)>.2 and not crossed)) then
          r.start=nil
          r.flashUntil=-1
        end
        if event and (not r.cross or now-r.cross>2500) then
          local stamp=now
          if crossed then stamp=now-step*pos/max(.000001,1-r.p+pos) end
          local elapsed=r.start and floor(stamp-r.start+.5) or 0
          local measured=valid(elapsed) and elapsed>max(3000,sim.trackLengthM*5) and elapsed<3600000
          local lap=finish and finish.ms or valid(prev) and (changed or increment) and prev or measured and elapsed or 0
          r.start,r.cross,r.flashUntil=stamp,now,stamp+5000
          r.flash=lap
          r.approxFlash=measured and not (changed or increment and valid(prev))
          if replay and measured and not c.isInPitlane and not r.lastBad then
            r.measuredBest=min(r.measuredBest or elapsed,elapsed)
          end
        elseif r.cross and now-r.cross<1800 and (finish or valid(prev) and (changed or increment)) then
          r.flash,r.approxFlash=finish and finish.ms or prev,false
        end
        if ai and r.cross and now-r.cross<5000 and not r.lastBad and r.flash==r.official then
          r.flashUntil=r.cross+5000
        end
        if r.lastBad or r.bad[r.flash] then r.flashUntil=-1 end
        if not valid(prev) and valid(r.flash) and not r.note then r.last=r.flash end
        if replay and not r.official and not r.lastBad and not valid(best) then offer(r,prev) end
        r.approx=false
        r.best=r.official or 0
        if replay and not valid(r.best) and r.measuredBest then r.best,r.approx=r.measuredBest,true end
        if i==0 and r.recorded then
          -- A recorded zero means there was no valid personal lap yet.
          r.best,r.approx=r.savedBest,false
          r.last,r.lastBad=r.savedLast,r.savedBad
          if r.lastBad then r.flashUntil=-1 end
        end
      end
      if valid(r.best) and (not quickest or r.best<quickest) then quickest=r.best end
      r.laps,r.count,r.p,r.prev,r.t=count,observed,pos,prev,now
      -- Record the same session results shown in the live standings.
      if not replay and (cfg.record or streams[floor(i/8)]) then
        if not pcall(extra,sim,c,i,r) then streams[floor(i/8)]=false end
      end
    else
      if streams[floor(i/8)] and not replay then streams[floor(i/8)]['ok'..(i%8)]=0 end
      results[i],lb[i],finishes[i]=nil,nil,nil
    end
  end
  if quickest~=bestInSession then bestInSession,age=quickest,1 end
end

local function color(r,g,b,a) return rgbm(r/255,g/255,b/255,a or 1) end
-- Panel backgrounds use only black alpha. Colours belong to the instruments.
local ink,white,dim=color(7,14,24),color(249,251,255),color(204,214,228)
local yellow,green,red=color(255,209,82),color(47,234,139),color(223,45,63)
local blue,mutedRed,hotRed=color(47,146,255),color(251,77,83,.52),color(255,78,79)
local ice,rail=color(243,248,255,.96),color(178,201,228,.32)
local base
local G={
  rank=color(0,91,228), active=color(0,130,247), chip=color(229,237,245,.94),
  light=color(193,228,255),
  ahead=color(255,166,45), behind=color(30,239,240),
  divider=color(217,228,243,.19), focusLine=color(131,204,255,.92),
  leader=color(255,199,50), leaderSheen=color(255,245,188,.64),
  pack=color(9,77,164), watched=color(0,127,231), rim=color(3,14,32,.84),
  under=color(0,0,0,.75), silver=color(196,212,230,.68),
  gain=color(0,126,69,.9), loss=color(186,36,49,.92), neutral=color(73,98,126,.66),
  tyre=color(8,208,92), gas=color(0,148,63), clutch=color(0,106,223),
  pedalBase=color(0,0,0,.78), pedalKey=color(0,0,0,.68),
  frost=color(214,228,245,.1), groove=color(2,16,30,.19),
  violet=color(211,132,255), sector=color(155,66,220,.71),
  shades={}
}
for level=0,100 do G.shades[level]=color(0,0,0,level*.01) end
function G.darkness(id)
  if id=='radar' then return 100-cfg.radarTransparency end
  local value=cfg[id..'Dim']
  return value<0 and cfg.opacity or value
end
local normal,bold='RCRegular.ttf','RCBold.ttf'
local start,center,finish = ui.Alignment.Start,ui.Alignment.Center,ui.Alignment.End
local ox,oy,s,W,H,unit = 0,0,1,0,0,1
local function panel(id, h, widthOverride)
  -- The CSP compositor can frost even a plain black ImGui fill. This switch
  -- lasts one frame. Request it only for the first visible widget in that frame.
  if G.compositionPending then
    G.compositionPending=false
    ui.forceSimplifiedComposition()
  end
  local d = defs[id]
  h = h or d[6]
  base=G.shades[limit(floor(G.darkness(id)+.5),0,100)]
  local width=widthOverride or (id=='session' and not cfg.clock and 271 or d[5])
  s = min(unit*cfg[id..'Scale']/100, W/width, H/h)
  ox = (W-width*s)*limit(cfg[id..'X'],0,100)/100
  oy = (H-h*s)*limit(cfg[id..'Y'],0,100)/100
  if id=='board' and cfg.session then
    local offset=42*unit*cfg.sessionScale/100
    if cfg.sessionY==0 and cfg.boardY==53 and oy<offset then
      s=min(s,(H-offset-8)/h)
      ox=(W-d[5]*s)*limit(cfg.boardX,0,100)/100
      oy=offset+4
    end
  end
  -- Keep the tyre block next to the instruments on ultrawide monitors.
  if id=='tyres' and not cfg.tyreFree and cfg.tyresX==77 and abs(cfg.dashX-99.3)<.01 and cfg.dash then
    ox=max(0,(W-368*unit*cfg.dashScale/100)*.993-26*unit-d[5]*s)
  end
  if editing then rects[#rects+1]={id=id,x=ox,y=oy,w=width*s,h=h*s} end
end
local function v(x,y) return vec2(ox+x*s,oy+y*s) end
local function box(x,y,w,h,c,r)
  if w>0 and h>0 then ui.drawRectFilled(v(x,y),v(x+w,y+h),c,(r or 0)*s) end
end
local function line(x,y,x2,y2,c,t) ui.drawLine(v(x,y),v(x2,y2),c,(t or 1)*s) end
local function label(x,y,w,h,text,size,c,a)
  ui.dwriteDrawTextClipped(tostring(text),size*s,v(x,y),v(x+w,y+h),a or start,center,false,c or white)
end
function D.label(x,y,w,h,t,size,c,a)
  t=tostring(t)
  label(x,y,w,h,t,D.fit(t,size,w-2),c,a)
end
-- Single sharp-edged fill per widget, without filtering or sampling the scene.
function G.card(x,y,w,h,r)
  if base~=G.shades[0] then box(x,y,w,h,base,r or 6) end
end
function G.row(x,y,w,h,selected,focusStart)
  line(x+6,y,x+w-6,y,G.divider,.9)
  if selected then
    -- Highlight the camera target without tinting the road behind it.
    local left=focusStart or x+6
    line(left,y+1,x+w-6,y+1,G.focusLine,1.2)
    line(left,y+h-1,x+w-6,y+h-1,G.focusLine,1.2)
  end
end
function G.position(x,y,w,h,selected)
  box(x,y,w,h,selected and white or G.rank,4)
  box(x+2,y+1,w-4,1,G.frost,1)
end
-- Use the same scaled screen coordinates for hit testing and rendering.
local function setEditing(on)
  editing,drag,editTable=on,nil,false
  if on then
    cfg.enabled=true
    showBoard(false)
    endLook()
  end
end
local function overlay(gui)
  local m=gui.mousePos
  local clicked=gui.isMouseLeftKeyClicked and not gui.wantCaptureMouse
  local held=gui.isMouseLeftKeyDown
  local function inside(x,y,w,h)
    return m.x>=x and m.y>=y and m.x<x+w and m.y<y+h
  end
  if not held then drag=nil end
  local u=min(W/1920,H/1080)
  local bx,by=(W-410*u)/2,H-54*u
  if clicked and inside(bx,by,410*u,42*u) then
    if m.x<bx+222*u then
      editTable=not editTable
      drag=nil
    else setEditing(false) end
    return
  end
  local hover
  for i=#rects,1,-1 do
    local r=rects[i]
    if inside(r.x,r.y,r.w,r.h) then
      hover=r.id
      if clicked then
        drag={id=r.id,dx=m.x-r.x,dy=m.y-r.y}
        for j,p in ipairs(panels) do if p[1]==r.id then selected=j break end end
      end
      break
    end
  end
  for _,r in ipairs(rects) do
    local active=drag and r.id==drag.id
    if active and held then
      ui.captureMouse(true)
      if r.id=='tyres' then cfg.tyreFree=true end
      if W-r.w>1 then cfg[r.id..'X']=limit(100*(m.x-drag.dx)/(W-r.w),0,100) end
      if H-r.h>1 then cfg[r.id..'Y']=limit(100*(m.y-drag.dy)/(H-r.h),0,100) end
    end
    ox,oy,s=r.x,r.y,u
    local w,h=r.w/u,r.h/u
    local col=(active or hover==r.id) and G.light or ice
    line(0,0,w,0,col,2) line(0,h,w,h,col,2)
    line(0,0,0,h,col,2) line(w,0,w,h,col,2)
    local y=r.y>=24*u and -23 or 0
    local title=D.panel(r.id)
    local tw=min(w,max(72,10+#title*7))
    box(0,y,tw,23,col)
    D.label(3,y,tw-6,23,title,14,ink,center)
  end
  ox,oy,s=bx,by,u
  box(0,0,221,42,ink,4)
  D.label(0,0,221,42,editTable and T.widgets or T.board,17,white,center)
  box(223,0,187,42,G.rank,4)
  D.label(223,0,187,42,T.done,17,white,center)
end

function G.classChip(x,y,w,h,code,tint,textDy)
  local dark=tint and .213*tint.r^2.2+.715*tint.g^2.2+.072*tint.b^2.2<.19
  box(x,y,w,h,tint or G.chip,4)
  D.label(x,y+(textDy or 0),w,h,code,min(16,h-1),dark and white or ink,center)
end
local function timing(car,pos,count)
  panel('timing')
  local lapHeight=cfg.pcClock and 128 or 104
  local positionHeight=cfg.times and 128 or lapHeight
  local res=results[focusID]
  local best=res and res.best or car.bestLapTimeMs
  local last=res and res.last or car.previousLapTimeMs
  local laps=res and res.laps or car.lapCount
  if cfg.timer or cfg.times then
    local x=cfg.position and 0 or cfg.timer and 80 or 82
    local right=(cfg.position or cfg.delta) and 382 or cfg.timer and 292 or 270
    local bottom=cfg.times and 128 or cfg.position and lapHeight or 50
    local top=(cfg.timer or cfg.position or cfg.delta) and 0 or 48
    G.card(x,top,right-x,bottom-top,7)
    if cfg.position then line(75,7,75,bottom-7,G.divider) end
  else
    if cfg.position then G.card(0,0,75,positionHeight,6) end
    if cfg.position or cfg.delta then
      local top=cfg.delta and 0 or 50
      G.card(294,top,88,(cfg.position and lapHeight or 50)-top,6)
    end
  end
  if cfg.position then
    local extra=positionHeight-104
    local multi=G.classPos~=nil
    local top=multi and 5 or 6+extra/6
    local height=(multi and 24 or 32)+extra/6
    G.position(10,top,55,height,false)
    D.label(10,top,55,height,ac.getDriverNumber(focusID),(multi and 21 or 25)+extra/12,white,center)
    local name=ac.getDriverName(focusID) or ''
    local clean=name:gsub('[^a-zA-Z0-9]',''):upper()
    local tag=(clean:sub(1,1)..clean:sub(2):gsub('[AEIOU]',''))
    tag=(#tag>=3 and tag or clean):sub(1,3)
    local rule=multi and 49+extra/3 or 63+extra*.625
    local tagY=top+height+1
    D.label(0,tagY,74,rule-tagY,tag~='' and tag or 'P1',(multi and 16 or 18)+extra/12,white,center)
    line(10,rule,65,rule,G.divider)
    if multi then
      local code,tint=G.mapStyle.badge(focusID)
      local h=30+extra/3
      local chipH=18+extra/6
      G.classChip(4,rule+(h-chipH)/2,28,chipH,code,tint)
      D.label(33,rule,40,h,G.classPos..'/'..G.classSize,21+extra/6,white,center)
      local y=rule+h
      line(10,y,65,y,G.divider)
      D.label(4,y,28,positionHeight-y-2,D.hudWord('posShort'),13,dim,center)
      D.label(33,y,40,positionHeight-y-2,pos..'/'..count,17+extra/12,dim,center)
    else
      local posY=rule-2
      D.label(2,posY,38,positionHeight-posY-2,pos,35+extra/8,white,finish)
      D.label(41,posY+5,32,positionHeight-posY-7,'/'..count,19,white)
    end
    if cfg.pcClock then
      -- The PC clock keeps running even during pauses and replay seeks.
      local now=os.time()
      if G.pcStamp~=now then
        G.pcStamp=now
        G.pcTime=os.date('%H:%M',now)
      end
      line(304,101,372,101,G.divider)
      label(301,102,74,24,G.pcTime,18,white,center)
    end
    D.label(298,54,43,44,laps==0 and valid(best) and '1+' or laps,laps>99 and 24 or 36,white,center)
    D.label(341,70,37,22,M.lapShort,11,dim)
  end
  if cfg.timer then
    local current=lapTime(car.lapTimeMs)
    if #current==8 and valid(car.lapTimeMs) then current='0'..current end
    label(84,-1,205,51,current,36,car.physicsAvailable and not car.isLapValid and hotRed or white,center)
  end
  local diff=car.performanceMeter
  local hasRef=valid(best) and car.bestLapTimeMs==best and diff==diff and abs(diff)<3600
  if cfg.delta then
    local c=not hasRef and G.neutral or diff<-.005 and G.gain or diff>.005 and G.loss or G.neutral
    box(301,7,74,36,c,5)
    label(302,6,72,38,hasRef and fmt('%+.2f',diff) or '--.--',abs(diff)>99 and 16 or 21,white,center)
  end
  if cfg.times then
    local pred=car.estimatedLapTimeMs
    if not valid(pred) and hasRef then pred=car.bestLapTimeMs+diff*1000 end
    local record=valid(best) and best==bestInSession
    local function row(y,name,t,col)
      line(89,y-1,264,y-1,G.divider)
      D.label(89,y,78,23,name,14,dim)
      D.label(168,y,96,23,lapTime(t),19,col,finish)
    end
    row(52,M.best,best,record and G.violet or white)
    row(77,M.last,last,res and res.lastBad and hotRed or white)
    row(102,M.pred,hasRef and pred or 0,hasRef and diff<0 and green or white)
  end
end

local sessions={'practice','qual','race','hotlap','attack','drift','drag'}
function D.hudWord(key)
  if M==L.en then return M[key]:upper() end
  return M[key]
end
local function sessionClock(sim,car)
  panel('session')
  local sess=ac.getSession(sim.currentSessionIndex)
  local time=sim.sessionTimeLeft
  local left='--:--'
  if sess and sess.laps>0 and not sess.isTimedRace and sim.raceSessionType==ac.SessionType.Race then
    local r=results[focusID]
    left=fmt('%d / %d',min((r and r.laps or car.lapCount)+1,sess.laps),sess.laps)
  elseif time>=0 and time<86400000 then
    local t=math.ceil(time/1000)
    left=fmt('%02d:%02d',floor(t/60),t%60)
  end
  local right=cfg.clock and 372 or 271
  if not cfg.clock then ox=(W-right*s)*cfg.sessionX/100 end
  local c=sim.raceFlagType==ac.FlagType.Caution and yellow or sim.raceFlagType==ac.FlagType.FasterCar and blue or green
  G.card(0,0,right,42,6)
  box(118,9,4,24,c,1) box(235,9,4,24,c,1)
  label(18,1,98,40,left,#left>6 and 21 or 27,white,center)
  if cfg.clock then
    if M==L.en then
      label(249,1,68,40,fmt('%d:%02d',(sim.timeHours+11)%12+1,sim.timeMinutes),25,white,center)
    else
      label(244,1,122,40,fmt('%02d:%02d',sim.timeHours,sim.timeMinutes),25,white,center)
    end
  end
  ui.pushDWriteFont(D.special(M) and D.font or normal)
  D.label(126,1,106,40,D.hudWord(sessions[sim.raceSessionType] or 'sessionLabel'),18,white,center)
  if cfg.clock and M==L.en then label(315,1,38,40,sim.timeHours>=12 and 'PM' or 'AM',19,dim) end
  ui.popDWriteFont()
end

local function tyreColor(t,opt)
  if t<=0 then return rail end
  local d=t-opt
  return d < -28 and blue or d < -14 and color(0,193,201) or d<14 and G.tyre or d<24 and yellow or hotRed
end
-- Data can be packed in data.acd. Read once per car and compound, never guess a GT3 target.
local pressures={}
local function readPressures(index,compound)
  local data=ac.INIConfig.carData(index,'tyres.ini')
  local suffix=compound==0 and '' or '_'..compound
  local function ideal(axle)
    local v=data:get(axle..suffix,'PRESSURE_IDEAL',0)
    if compound==0 and v==0 then v=data:get(axle..'_0','PRESSURE_IDEAL',0) end
    if v and v>0 and v<200 then return v end
  end
  local front,rear=ideal('FRONT'),ideal('REAR')
  if front or rear then return {front=front,rear=rear} end
end
local function targets(car)
  local compound=car.compoundIndex
  if not (cfg.pressure and cfg.psiDelta and car.physicsAvailable and compound and compound>=0) then return end
  local cache=pressures[focusID]
  if not cache then cache={} pressures[focusID]=cache end
  if cache[compound]==nil then
    local ok,t=pcall(readPressures,focusID,compound)
    cache[compound]=ok and t or false
  end
  return cache[compound]
end
local psiUp,psiDown,psiOK=color(103,225,255),color(255,195,82),color(99,244,154)
local function correction(x,y,target,actual)
  local d=target-actual
  local tenths=floor(abs(d)*10+.50001)
  local value=tenths==0 and '0.0' or fmt('%+.1f',d<0 and -tenths/10 or tenths/10)
  label(x-3,y,50,16,value,13,tenths==0 and psiOK or d>0 and psiUp or psiDown,center)
end
D.compounds={SOFT='soft',MEDIUM='medium',HARD='hard',WET='wet',WETS='wet',RAIN='wet',DRY='dry',
  INTERMEDIATE='inter',INTERMEDIATES='inter',INTER='inter'}
function D.compound(name)
  if M==L.en or type(name)~='string' then return name end
  local base,suffix=name:upper():gsub('^SLICKS? +',''):gsub(' +SLICKS?',''):match('^(%a+)(.*)$')
  local key=base and D.compounds[base:upper()]
  if key and (suffix=='' or suffix:match('^%s*%b()$') or suffix:match('^%s*%d+$')) then return M[key]..suffix end
  return name
end
local function tyres(car)
  local target=targets(car)
  local extraH=target and 16 or 0
  local height=198+2*extraH
  panel('tyres',height)
  G.card(3,0,142,height,6)
  line(74,7,74,83+extraH,G.divider)
  line(74,113+extraH,74,height-7,G.divider)
  D.label(8,87+extraH,132,22,D.compound(ac.getTyresName(focusID,car.compoundIndex)) or '-',15,white,center)
  for i=0,3 do
    local w=car.wheels[i]
    local left,front=i%2==0,i<2
    local x,y=left and 14 or 88,(front and 30 or 112)+extraH
    local ok=car.physicsAvailable and w.tyrePressure>0
    local opt=w.tyreOptimumTemperature>0 and w.tyreOptimumTemperature or 85
    local function tread(dx,t)
      box(x+dx,y,14,54,ok and tyreColor(t>0 and t or w.tyreCoreTemperature,opt) or rail,dx==15 and 0 or 4)
    end
    tread(0,left and w.tyreOutsideTemperature or w.tyreInsideTemperature)
    tread(15,w.tyreMiddleTemperature)
    tread(30,left and w.tyreInsideTemperature or w.tyreOutsideTemperature)
    if ok and s>=.75 then
      for j=0,3 do
        local ty=y+4+j*12
        line(x+5,ty,x+12,ty+6,G.groove,1.4)
        line(x+39,ty,x+32,ty+6,G.groove,1.4)
      end
    end
    local b=w.brakeTemperature
    box(left and 61 or 76,y+10,11,34,(not ok or b<=0) and rail or b<250 and blue or b<700 and green or b<850 and yellow or hotRed,1)
    if cfg.pressure then
      label(x-13,front and 2 or 169+extraH,70,23,ok and fmt('%.1f psi',w.tyrePressure) or '--',16,white,center)
      local ideal=target and target[front and 'front' or 'rear']
      if ok and ideal then correction(x,front and 24 or height-21,ideal,w.tyrePressure) end
    end
    if cfg.temps and ok then
      box(x,y+15,44,24,G.under,3)
      label(x,y+15,44,24,fmt('%.0f°',w.tyreCoreTemperature),16,white,center)
    end
  end
end

-- One normalized RPM sample drives the dial, gear warning and the separate LED bar.
local shiftPoint=.966
local function rpmRatio(car)
  local rpm,cap=car.rpm,car.rpmLimiter
  if not rpm or not cap or not (rpm>=0 and cap>0) then return 0 end
  return limit(rpm/cap,0,1)
end
local ledColors={
  {color(48,244,125),color(28,255,109,.22),color(192,255,217)},
  {color(255,195,32),color(255,180,0,.24),color(255,245,171)},
  {color(255,57,46),color(255,38,25,.27),color(255,197,173)},
  {color(84,189,255),color(60,162,255,.34),color(226,250,255)}
}
local socket,unlit=color(7,9,13,.83),color(66,72,78,.75)
local function rpmLights(rev)
  panel('leds')
  G.card(0,0,314,38,10)
  line(105,10,105,28,G.divider)
  line(204,10,204,28,G.divider)
  local shift=rev>=shiftPoint
  for j=0,14 do
    local bank=floor(j/5)
    local x=20+19*j+4*bank
    local p=v(x,19)
    local on=rev>=.55+(shiftPoint-.55)*j/15
    local palette=ledColors[shift and 4 or bank+1]
    ui.drawCircleFilled(p,8.5*s,socket,24)
    if on then ui.drawCircleFilled(p,11*s,palette[2],24) end
    ui.drawCircleFilled(p,6.6*s,on and palette[1] or unlit,24)
    if on then ui.drawCircleFilled(v(x,18),3.7*s,palette[3],16) end
  end
end
local ticks={}
for i=0,154 do
  -- The lowest left tick ends at y=159, above the throttle row at y=171.
  local a=math.pi*(.855+1.145*i/154)
  ticks[i]={math.cos(a),math.sin(a)}
end
local function dashboard(car,rev)
  local rec=results[focusID]
  local saved=rec and rec.recorded and rec or nil
  panel('dash')
  local gear=car.gear<0 and 'R' or car.gear==0 and 'N' or car.gear
  local physics=car.physicsAvailable
  local change=rev>=shiftPoint
  G.card(107,1,261,224,7)
  for i=0,154 do
    local d=ticks[i]
    local c=i>129 and mutedRed or rail
    if i/154<=rev and rev>0 then c=i>129 and hotRed or i>94 and G.light or white end
    local inner=i%10==0 and 97 or 100
    line(225+d[1]*inner,112+d[2]*inner,225+d[1]*107,112+d[2]*107,c,1.67)
  end
  label(273,12,71,24,floor(car.rpm+.5),19,change and hotRed or white,finish)
  label(292,33,52,15,'RPM',11,dim,finish)
  label(142,38,99,130,gear,119,change and hotRed or white,center)
  D.label(242,69,66,30,car.isInPitlane and M.pitLane or 'km/h',20,car.isInPitlane and yellow or dim)
  label(232,90,88,60,floor(abs(car.speedKmh)+.5),46,white,finish)
  line(171,163,364,163,rail,2)
  for i=0,4 do line(217+30*i,159,217+30*i,167,rail,2) end
  ui.drawCircleFilled(v(277+limit((saved and saved.steer or car.steer)/450,-1,1)*60,163),3*s,white,10)
  if cfg.fuel then
    local fpl=car.fuelPerLap
    local known=physics and fpl>.001
    local low=known and car.fuel<2*fpl
    G.card(0,108,104,117,6)
    line(9,146,95,146,G.divider)
    line(9,182,95,182,G.divider)
    local function item(y,k,val,c)
      D.label(8,y,93,16,k,12,dim)
      label(10,y+13,93,22,val,16,c or white)
    end
    item(111,M.fuel..':',physics and fmt('%.1f l',car.fuel) or '--',low and hotRed or white)
    item(147,M.laps..':',known and fmt('%.1f',car.fuel/fpl) or '--',low and hotRed or white)
    item(183,M.fuelLap..':',known and fmt('%.2f l',fpl) or '--')
  end
  if cfg.pedals then
    -- Share the on-track language with the MFD. Only expand the label
    -- column to the left, keeping all input ranges and aid readouts fixed.

    if G.pedalLanguage~=M then
      local longest=82
      if ui.measureDWriteText then
        longest=max(ui.measureDWriteText(M.throttle,12).x,ui.measureDWriteText(M.brake,12).x,
          ui.measureDWriteText(M.clutch,12).x)
      end
      G.pedalWidth=limit(math.ceil(longest)+8,52,90)
      G.pedalSize=longest>82 and 12*82/longest or 12
      G.pedalLanguage=M
    end
    local left=200-G.pedalWidth
    local function pedal(y,name,value,col)
      local ok=value and value==value and value>=0 and value<=1.001
      -- The label remains still. The input fills the entire field behind TC or ABS/BB.
      box(left,y,364-left,16,G.pedalBase,2)
      box(left,y,G.pedalWidth,16,G.pedalKey,2)
      if ok then box(201,y,163*limit(value,0,1),16,col,1) end
      label(left+1,y,G.pedalWidth-6,16,name,G.pedalSize,white,finish)
      if not ok then label(346,y,14,16,'—',12,dim,center) end
    end
    local clutch=car.clutch
    if saved then clutch=saved.clutch end
    if clutch and clutch>=0 and clutch<=1 and not cfg.flipClutch then clutch=1-clutch end
    local gas,brake=car.gas,car.brake
    if saved then gas,brake=saved.gas,saved.brake end
    pedal(171,M.throttle,gas,G.gas)
    pedal(189,M.brake,brake,red)
    pedal(207,M.clutch,clutch,G.clutch)
  end
  if cfg.aids then
    local tc=physics and car.tractionControlModes>0 and fmt('%d / %d',car.tractionControlMode,car.tractionControlModes) or '-'
    local ab=physics and car.absModes>0 and fmt('%d / %d',car.absMode,car.absModes) or '-'
    local bb=car.brakeBias
    if bb<=1 then bb=bb*100 end
    local balance=physics and bb>0 and fmt('BB: %.1f%%',bb) or 'BB: -'
    if cfg.pedals then
      if car.tractionControlInAction then box(247,171,71,16,G.under,2) end
      if car.absInAction then box(208,189,65,16,G.under,2) end
      label(201,171,163,16,'TC:  '..tc,13,car.tractionControlInAction and green or white,center)
      label(201,189,79,16,'ABS: '..ab,12,car.absInAction and yellow or white,center)
      label(280,189,79,16,balance,12,white,center)
    else
      line(246,172,246,220,G.divider)
      line(252,196,360,196,G.divider)
      label(243,172,125,24,'TC:  '..tc,14,car.tractionControlInAction and green or white,center)
      label(245,198,65,24,'ABS: '..ab,12,car.absInAction and yellow or white,center)
      label(310,198,57,24,balance,12,white,center)
    end
  end
end

-- Local proximity radar. Car poses come from the current frame, including on replay seeks.
local radar={}
do
  local range=12
  -- Only the drawing uses these scales. The proximity test still works in metres.
  local widthScale,lengthScale=4.05*1.15,4.05*1.30
  local cx,cy=92,78
  local nearby,closest={},{}
  local function validVector(q)
    return q and q.x and q.y and q.z and abs(q.x)<1e7 and abs(q.y)<1e7 and abs(q.z)<1e7
  end
  local function centre(c)
    local offset=c.aabbCenter
    if validVector(offset) and abs(offset.x)<2 and abs(offset.z)<4 and c.bodyTransform then
      local q=c.bodyTransform:transformPoint(offset)
      if validVector(q) and abs(q.x-c.position.x)<5 and abs(q.y-c.position.y)<4 and abs(q.z-c.position.z)<5 then return q end
    end
    return c.position
  end
  local function size(c)
    local a=c.aabbSize
    if a and a.x>=.8 and a.x<=3.5 and a.z>=1.8 and a.z<=8 then return a.x*.5,a.z*.5 end
    return .95,2.3
  end
  -- Build a road-aligned basis, using the wheel order to confirm which side is right.
  local function basis(c)
    local f,u=c.look,c.up
    if not validVector(f) or not validVector(u) then return end
    local x,y,z=f.y*u.z-f.z*u.y,f.z*u.x-f.x*u.z,f.x*u.y-f.y*u.x
    local len=math.sqrt(x*x+y*y+z*z)
    if len<.1 then return end
    local wheels=c.wheels
    if wheels and wheels[0] and wheels[1] then
      local a,b=wheels[0].position,wheels[1].position
      if validVector(a) and validVector(b) and (b.x-a.x)*x+(b.y-a.y)*y+(b.z-a.z)*z<-.3 then len=-len end
    end
    return x/len,y/len,z/len
  end
  -- Minimum squared distance of one car's four corners to the other rectangle.
  local function corners(x,z,w,l,r,t,sn,cs)
    local best=1e9
    for i=-1,1,2 do
      for j=-1,1,2 do
        local dx=max(0,abs(x+i*r*cs+j*t*sn)-w)
        local dz=max(0,abs(z-i*r*sn+j*t*cs)-l)
        best=min(best,dx*dx+dz*dz)
      end
    end
    return best
  end
  local function clearance(x,z,w,l,r,t,sn,cs)
    local a,b=abs(cs),abs(sn)
    local h,k=x*cs-z*sn,x*sn+z*cs
    -- Crossing rectangles can touch even if all corners are outside.
    if abs(x)<=w+r*a+t*b and abs(z)<=l+r*b+t*a and
       abs(h)<=r+w*a+l*b and abs(k)<=t+w*b+l*a then return 0 end
    return math.sqrt(min(corners(x,z,w,l,r,t,sn,cs),corners(-h,-k,r,t,w,l,-sn,cs)))
  end
  local function farther(a,b) return a.gap>b.gap end
  local function scan(sim,c,rx,ry,rz,w,l)
    local p=centre(c)
    local f,u=c.look,c.up
    local n=0
    for j=1,4 do closest[j]=range end
    for i=0,sim.carsCount-1 do
      if i~=focusID then
        local rival=ac.getCar(i)
        if present(rival,i) and rival.isActive and validVector(rival.position) then
          local q=rival.position
          if abs(q.x-p.x)<25 and abs(q.z-p.z)<25 then
            q=centre(rival)
            local dx,dy,dz=q.x-p.x,q.y-p.y,q.z-p.z
            -- Do not warn about traffic on a different level at bridges.
            if abs(dx*u.x+dy*u.y+dz*u.z)<2.5 then
              local x=dx*rx+dy*ry+dz*rz
              local z=dx*f.x+dy*f.y+dz*f.z
              local r,t=size(rival)
              local sn,cs=0,1
              local d=rival.look
              if validVector(d) then
                local a,b=d.x*rx+d.y*ry+d.z*rz,d.x*f.x+d.y*f.y+d.z*f.z
                local m=math.sqrt(a*a+b*b)
                if m>.1 then sn,cs=a/m,b/m end
              end
              -- Quantize to millimetres to keep equality at the alarm threshold stable.
              local gap=floor(clearance(x,z,w,l,r,t,sn,cs)*1000+.5)/1000
              if gap<range then
                n=n+1
                local row=nearby[n] or {}
                nearby[n]=row
                row.x,row.z,row.w,row.l,row.sn,row.cs,row.gap=x,z,r,t,sn,cs,gap
                local dir=abs(x)>=.67*abs(z) and (x>=0 and 1 or 3) or (z>=0 and 2 or 4)
                closest[dir]=min(closest[dir],gap)
              end
            end
          end
        end
      end
    end
    for i=#nearby,n+1,-1 do nearby[i]=nil end
    if n>1 then table.sort(nearby,farther) end
    return n
  end

  -- Cache colour steps for the HUD render loop. The opacity of radar signals is
  -- independent of the global panel tint, just like the Relative gap colours.
  local steps={}
  for i=0,64 do
    local a=i/64
    steps[i]={
      car=color(246,250,255,a), player=color(24,245,101,a), danger=color(255,45,36,a),
      shade=color(0,7,17,.83*a), glass=color(14,32,49,.31*a),
      amber=color(255,216,0,.72*a), red=color(255,22,10,.88*a),
      halo=color(255,23,10,.16*a),
      amberEdge=color(255,220,40,.55*a), redEdge=color(255,75,47,.85*a)
    }
  end
  local border={{-44,-68},{44,-68},{49,-65},{85,-4},{86,0},{85,4},
    {49,65},{44,68},{-44,68},{-49,65},{-85,4},{-86,0},{-85,-4},{-49,-65}}
  local function outline(k,col,width)
    local p=border[#border]
    for i=1,#border do
      local q=border[i]
      line(cx+k*p[1],cy+k*p[2],cx+k*q[1],cy+k*q[2],col,width)
      p=q
    end
  end
  local fill,fillAlpha
  -- Use an independent scale for the grid, with no time-based fade.
  local gridSteps={}
  for i=1,100 do
    local a=i/100
    gridSteps[i]={
      frame=color(221,232,248,.9*a), inner=color(223,234,255,.6*a),
      cross=color(245,248,255,a), vertical=color(229,237,251,.75*a)
    }
  end
  local function guides(fade,active)
    -- This slider affects only the hexagon, never car visibility or warnings.
    local alpha=(100-limit(cfg.radarTransparency,0,100))*.01*fade
    if alpha>0 then
      if alpha~=fillAlpha then fill,fillAlpha=color(0,0,0,alpha),alpha end
      for i=1,#border do
        local p=border[i]
        ui.pathLineTo(v(cx+p[1],cy+p[2]))
      end
      ui.pathFillConvex(fill)
    end
    if not active then return end
    local a=gridSteps[floor(limit(cfg.radarGridOpacity,0,100)*fade+.5)]
    if not a then return end
    outline(1,a.frame,1)
    outline(.48,a.inner,1)
    for sign=-1,1,2 do
      for j=0,8 do
        local x=cx+sign*(7+8*j)
        line(x,cy,x+sign*4,cy,a.cross,1)
      end
      for j=0,5 do
        local y=cy+sign*(14+8*j)
        line(cx,y,cx,y+sign*3.6,a.vertical,1)
      end
    end
  end
  -- Clockwise sector edges share endpoints. Only the nearest car on each
  -- side drives its glow, so another car cannot hide a critical warning.
  local wedges={
    {{55,-55},{85,-4},{86,0},{85,4},{55,55}},
    {{-55,-55},{-47,-68},{47,-68},{55,-55}},
    {{-55,55},{-85,4},{-86,0},{-85,-4},{-55,-55}},
    {{55,55},{47,68},{-47,68},{-55,55}}
  }
  local ends={{86,0},{0,-68},{-86,0},{0,68}}
  local fadeGold,fadeRed=color(255,202,0,0),color(245,15,12,0)
  local function warning(dir,gap,critical)
    local hot=gap<=critical
    local strength=hot and 1 or limit((5.5-gap)/(5.5-critical),0,1)
    if strength<.01 then return end
    local colors=steps[floor(strength*64+.5)]
    local edge=wedges[dir]
    local gradient=ui.beginGradientShade and ui.endGradientShade
    local tint=hot and colors.red or colors.amber
    if gradient then ui.beginGradientShade() end
    ui.pathLineTo(v(cx,cy))
    for i=1,#edge do
      local p=edge[i]
      ui.pathLineTo(v(cx+p[1],cy+p[2]))
    end
    ui.pathFillConvex(gradient and white or tint)
    if gradient then
      local tip=ends[dir]
      ui.endGradientShade(v(cx,cy),v(cx+tip[1],cy+tip[2]),tint,hot and fadeRed or fadeGold,true)
    end
    for i=2,#edge do
      local a,b=edge[i-1],edge[i]
      line(cx+a[1],cy+a[2],cx+b[1],cy+b[2],hot and colors.redEdge or colors.amberEdge,hot and 2 or 1.2)
    end
  end
  -- The car's nose faces (sn,-cs) in screen space, regardless of velocity.
  local function vertex(x,y,sn,cs,h,k)
    ui.pathLineTo(v(x+h*cs+k*sn,y+h*sn-k*cs))
  end
  local function carShape(x,y,w,l,sn,cs,col)
    local bevel=min(w*.4,1.8)
    vertex(x,y,sn,cs,-w+bevel,l) vertex(x,y,sn,cs,w-bevel,l) vertex(x,y,sn,cs,w,l-bevel) vertex(x,y,sn,cs,w,-l+bevel)
    vertex(x,y,sn,cs,w-bevel,-l) vertex(x,y,sn,cs,-w+bevel,-l) vertex(x,y,sn,cs,-w,-l+bevel) vertex(x,y,sn,cs,-w,l-bevel)
    ui.pathFillConvex(col)
  end
  local function marker(x,y,w,l,sn,cs,a,own,hot)
    if hot then
      carShape(x,y,w+6,l+6,sn,cs,a.halo)
      carShape(x,y,w+3,l+3,sn,cs,a.halo)
    end
    carShape(x,y,w+.85,l+.85,sn,cs,a.shade)
    carShape(x,y,w,l,sn,cs,own and a.player or hot and a.danger or a.car)
    local dx,dy=.63*w*cs,.63*w*sn
    local fx,fy=x+.36*l*sn,y-.36*l*cs
    line(fx-dx,fy-dy,fx+dx,fy+dy,a.glass,1.5)
  end
  function radar.draw(sim,c)
    local rx,ry,rz=basis(c)
    local w,l=size(c)
    local n=0
    if rx and validVector(c.position) then n=scan(sim,c,rx,ry,rz,w,l) end
    if n==0 and not editing then return end
    panel('radar')
    local critical=floor(limit(cfg.radarRed,.3,2)*10+.5)/10
    local fade=editing and 1 or limit((range-nearby[n].gap)/2,0,1)
    local a=steps[floor(64*fade+.5)]
    guides(fade,n>0)
    if n>0 then
      for dir=1,4 do warning(dir,closest[dir],critical) end
      for j=1,n do
        local r=nearby[j]
        local alpha=limit((range-r.gap)/(range-critical),0,1)
        local tintStep=steps[floor(64*alpha+.5)]
        local hw,hl=r.w*widthScale,r.l*lengthScale
        -- Preserve near-car separation. Compress only the outer part of the range
        -- so that distant cars approach the rim without clipping or stopping there.
        local d=math.sqrt(r.x*r.x+r.z*r.z)
        local k=lengthScale
        if d*k>35 then
          local room=max(1,min(19,31-math.sqrt(hw*hw+hl*hl)))
          k=(35+room*(1-math.exp((35-d*k)/room)))/d
        end
        marker(cx+r.x*k,cy-r.z*k,hw,hl,r.sn,r.cs,tintStep,false,r.gap<=critical)
      end
    end
    marker(cx,cy,w*widthScale,l*lengthScale,0,1,a,true,false)
  end
end

-- Sample the centreline only once. Car dots use actual world positions even in the pits.
local track
local function initTrack(sim)
  if track then return track end
  if track==false and (G.retryMap or 0)>0 then return false end
  if not ac.hasTrackSpline() or sim.trackLengthM<1 then return false end
  track=false
  G.retryMap=1
  local n=limit(math.ceil(sim.trackLengthM/6),300,4500)
  local points={}
  local l,r,t,b=1e9,-1e9,1e9,-1e9
  for i=0,n do
    local q=ac.trackProgressToWorldCoordinate(i/n)
    if not q or q.x~=q.x or q.z~=q.z then return false end
    points[i]={x=q.x,z=q.z}
    l,r,t,b=min(l,q.x),max(r,q.x),min(t,q.z),max(b,q.z)
  end
  if r-l+b-t<10 then return false end
  local a,f=points[0],points[n-1]
  local loop=(a.x-f.x)^2+(a.z-f.z)^2 < max(40,4*sim.trackLengthM/n)^2
  if loop then points[n]=points[0] else points[n]=points[n-1] end
  track={p=points,n=n,x=(l+r)/2,z=(t+b)/2,scale=min(248/max(1,r-l),216/max(1,b-t)),loop=loop}
  -- A fixed bounding circle prevents the full map from pulsing on turns.
  track.midX,track.midZ=track.x,track.z
  local radius2=1
  track.chunks={}
  for first=0,n-1,24 do
    local last=min(first+24,n)
    local l,r,t,b=1e9,-1e9,1e9,-1e9
    for j=first,last do
      local q=points[j]
      radius2=max(radius2,(q.x-track.midX)^2+(q.z-track.midZ)^2)
      l,r,t,b=min(l,q.x),max(r,q.x),min(t,q.z),max(b,q.z)
    end
    track.chunks[#track.chunks+1]={first=first,last=last,l=l,r=r,t=t,b=b}
  end
  track.turnScale=108/math.sqrt(radius2)
  return track
end
local shadow,outline=color(0,0,0,.87),color(234,242,250,.95)
G.mapStyle=require('MyHudMap')(cfg)
function G.mapHeading(tr,car)
  local dir=car.look
  local fx,fz=dir and dir.x or 0,dir and dir.z or 0
  local len=math.sqrt(fx*fx+fz*fz)
  if not (len>.01 and len<10) then
    local pos=car.splinePosition or 0
    local i=floor(limit(pos==pos and pos or 0,0,1)*tr.n)
    local p=tr.p[tr.loop and (i-1)%tr.n or max(0,i-1)]
    local q=tr.p[tr.loop and (i+1)%tr.n or min(tr.n,i+1)]
    fx,fz=q.x-p.x,q.z-p.z
    len=math.sqrt(fx*fx+fz*fz)
  end
  if not (len>.001) then fx,fz,len=0,-1,1 end
  return fx/len,fz/len
end
function G.mapArrow(x,y,dx,dz,zoom,caution)
  local function arrow(k,tint)
    local function point(f,r) return v(x+(dx*f-dz*r)*k,y+(dz*f+dx*r)*k) end
    local tip,notch=point(10,0),point(-3,0)
    for side=-1,1,2 do
      ui.pathLineTo(tip)
      local edge=point(-7,side*8)
      ui.pathLineTo(side>0 and edge or notch)
      ui.pathLineTo(side>0 and notch or edge)
      ui.pathFillConvex(tint)
    end
  end
  local k=zoom and 1.12 or .85
  arrow(k*1.25,shadow)
  arrow(k,caution and yellow or G.mapRed)
end
G.mapRed=color(250,28,47)
local function drawMap(sim,car)
  local tr=initTrack(sim)
  if not tr then return end
  panel('map')
  G.card(0,0,278,246,7)
  local zoom=not cfg.fixedMap
  local fx,fz=G.mapHeading(tr,car)
  local co,si,angle
  if cfg.headingUp then
    -- Rotate the road and every car together. The forward vector becomes
    -- (0,-1) without an angle discontinuity when crossing north.
    co,si=-fz,-fx
  else
    angle=math.rad(cfg.rotation)
    co,si=math.cos(angle),math.sin(angle)
  end
  if not zoom and not cfg.headingUp and tr.angle~=angle then
    local l,r,t,b=1e9,-1e9,1e9,-1e9
    for j=0,tr.n do
      local q=tr.p[j]
      local x,z=q.x*co-q.z*si,q.x*si+q.z*co
      l,r,t,b=min(l,x),max(r,x),min(t,z),max(b,z)
    end
    local x,z=(l+r)/2,(t+b)/2
    tr.x,tr.z=x*co+z*si,-x*si+z*co
    tr.scale=min(248/max(1,r-l),216/max(1,b-t))
    tr.angle=angle
  end
  local cx,cz,k=tr.x,tr.z,tr.scale
  local radius=limit(cfg.radius,80,400)
  if zoom then
    cx,cz,k=car.position.x,car.position.z,113/radius
  elseif cfg.headingUp then
    cx,cz,k=tr.midX,tr.midZ,tr.turnScale
  end
  local function project(q)
    local x,z=(q.x-cx)*k,(q.z-cz)*k
    return x*co-z*si,x*si+z*co
  end
  if zoom then
    -- Stable world-space viewport. Keep every nearby segment at full opacity
    -- all the way to the widget edge, including the opposite side of a hairpin.
    local rangeX=(144*abs(co)+128*abs(si))/k
    local rangeZ=(144*abs(si)+128*abs(co))/k
    ui.pushClipRect(v(0,0),v(278,246),true)
    local function stroke(col,thickness)
      local drawn=false
      for _,chunk in ipairs(tr.chunks) do
        if cx+rangeX>=chunk.l and cx-rangeX<=chunk.r and cz+rangeZ>=chunk.t and cz-rangeZ<=chunk.b then
          local px,pz=project(tr.p[chunk.first])
          for i=chunk.first+1,chunk.last do
            local x,z=project(tr.p[i])
            if min(px,x)<145 and max(px,x)>-145 and min(pz,z)<129 and max(pz,z)>-129 then
              drawn=true
              line(139+px,123+pz,139+x,123+z,col,thickness)
            end
            px,pz=x,z
          end
        end
      end
      return drawn
    end
    if not stroke(G.under,10.5) then
      -- A remote pit box or escape road can put the entire spline outside the
      -- chosen radius. Temporarily include the nearest piece without rotating.
      local closest=math.huge
      for j=0,tr.n-1 do
        local p=tr.p[j]
        closest=min(closest,(p.x-cx)^2+(p.z-cz)^2)
      end
      k=min(k,86/max(1,math.sqrt(closest)))
      rangeX,rangeZ=(144*abs(co)+128*abs(si))/k,(144*abs(si)+128*abs(co))/k
      stroke(G.under,10.5)
    end
    stroke(ice,8)
  else
    local step=max(1,floor(tr.n/640))
    if not ui.pathStroke then
      local px,pz=project(tr.p[0])
      for j=step,tr.n+step-1,step do
        local x,z=project(tr.p[min(j,tr.n)])
        line(139+px,123+pz,139+x,123+z,ice,4)
        px,pz=x,z
      end
    else
      for pass=1,2 do
        for i=0,tr.n+step-1,step do
          local x,z=project(tr.p[min(i,tr.n)])
          ui.pathLineTo(v(139+x,123+z))
        end
        ui.pathStroke(pass==1 and G.under or ice,false,(pass==1 and 6 or 3.2)*s)
      end
    end
  end
  local cause=sim.raceFlagType==ac.FlagType.Caution and sim.raceFlagCause or -1
  local function marker(i)
    local c=ac.getCar(i)
    if not present(c,i) or (i~=focusID and (not c.isActive or c.isHidingLabels)) then return end
    local x,z=project(c.position)
    if zoom and (abs(x)>146 or abs(z)>130) or not zoom and (abs(x)>=130 or abs(z)>=114) then return end
    if i==focusID then
      G.mapArrow(139+x,123+z,fx*co-fz*si,fx*si+fz*co,zoom,i==cause)
    else
      local p=v(139+x,123+z)
      local r=(zoom and 6.7 or 4.2)+(i==cause and 1 or 0)
      ui.drawCircleFilled(p,(r+1.35)*s,shadow,22)
      ui.drawCircleFilled(p,(r+.85)*s,outline,22)
      ui.drawCircleFilled(p,r*s,G.mapStyle.dot(sim,i,focusID),22)
    end
  end
  for i=sim.carsCount-1,0,-1 do
    if i~=focusID and i~=cause then marker(i) end
  end
  if cause>=0 and cause<sim.carsCount and cause~=focusID then marker(cause) end
  marker(focusID)
  if zoom then ui.popClipRect() end
end

-- Interpolate shared timing marks. Use lap pace only while a mark has not been passed by both cars.
local traces,lastSample,lastSession={},-1e9,-1
local marks=512
local function sample(sim)
  local now=replay and sim.replayCurrentFrame*sim.replayFrameMs or sim.time
  if sim.currentSessionIndex~=lastSession or now<lastSample or now-lastSample>1500 then
    traces={} lastSample=-1e9 lastSession=sim.currentSessionIndex
  end
  if now<=lastSample or (not replay and now-lastSample<80) then return end
  lastSample=now
  for i=0,sim.carsCount-1 do
    local c=ac.getCar(i)
    if present(c,i) and c.isActive and not c.isInPit then
      local p=limit(c.splinePosition,0,1)*marks
      local h=traces[i]
      if h then
        local dp=p-h.p
        if dp< -marks/2 then dp=dp+marks end
        if dp>max(5,marks*160*(now-h.t)/1000/max(sim.trackLengthM,1)) or dp< -1 then
          h=nil
        elseif dp>0 then
          for j=floor(h.p)+1,floor(h.p+dp) do
            h[j%marks]=h.t+(now-h.t)*(j-h.p)/dp
          end
        end
      end
      h=h or {}
      h.p,h.t=p,now
      traces[i]=h
    else traces[i]=nil end
  end
end
local function relativeGap(id,dist,sim,pace)
  local front,back=traces[id],traces[focusID]
  if dist<0 then front,back=back,front end
  if front and back then
    local j=floor(back.p)%marks
    local x,y=front[j],back[j]
    if x and y and x<=y and lastSample-y<2000 and y-x<pace*.8 then
      return (dist<0 and -1 or 1)*(y-x)/1000,false
    end
  end
  return dist*pace/1000,true
end

local grid,me,sessionID,haveNames={},1,-1,false
local fastest,mins,sectors,near=nil,{},3,{}
local logos={}
local function logo(id)
  local model=ac.getCarID(id)
  if not model or model=='' then return nil end
  if not logos[model] then logos[model]=ac.getFolder(ac.FolderID.ContentCars)..'/'..model..'/ui/badge.png' end
  return logos[model]
end
function D.entry(raw)
  local name=raw:gsub('^\239\187\191',''):gsub('\194\160',' '):gsub('\226\128[\128-\139]',' ')
    :gsub('\226\128\175',' '):gsub('%s+',' '):gsub('^ ',''):gsub(' $','')
    :gsub('│','|'):gsub('｜','|'):gsub('¦','|'):gsub('＃','#')
  local n=name:match('#%s*(%d+)')
  if n then
    name=name:gsub('^%[%s*#%s*%d+%s*%]%s*',''):gsub('^#%s*%d+%s*[|:%-]?%s*','')
      :gsub('%s*[|%-]?%s*%[?%s*#%s*%d+%s*%]?%s*$','')
  end
  name=name:match('^%s*%d+%s*|%s*(%S.*)$') or name
  return name~='' and name or raw,n
end
local function number(r,x,y,h,compact,selectedBoardRow,classFirst,dy,textDy)
  dy,textDy=dy or 0,textDy or 0
  local code,tint=G.mapStyle.badge(r.id)
  local badge=x+48
  if classFirst then
    -- MFD order: class badge first, car number right after it.
    badge=x
    x=compact and x or x+36
  end
  local ch=min(24,h-3)
  local top=y+(h-ch)/2+dy
  if selectedBoardRow then box(x-2,top-2,48,ch+4,ink,6) end
  box(x,top,44,ch,selectedBoardRow and white or G.chip,4)
  D.label(x,y+dy+textDy,44,h,r.number,min(18,h-4),ink,center)
  if code then
    G.classChip(badge,top,32,ch,code,tint,textDy)
  elseif not compact and r.logo and ui.isImageReady(r.logo) then
    local sz=ch-2
    box(badge,top,29,ch,G.chip,4)
    ui.drawImage(r.logo,v(badge+14.5-sz/2,top+1),v(badge+14.5+sz/2,top+1+sz))
  end
  if r.pit then
    local pitX=classFirst and x+49 or x+(compact and 49 or 83)
    box(pitX,top,17,ch,yellow,3)
    label(pitX,y,17,h,'P',14,ink,center)
  end
end
-- Change only the displayed name. Session tracking and car selection keep the
-- full name and car ID, even when two drivers have the same abbreviated name.
local upperPL={['ą']='Ą',['ć']='Ć',['ę']='Ę',['ł']='Ł',['ń']='Ń',['ó']='Ó',['ś']='Ś',['ź']='Ź',['ż']='Ż'}
local function shortName(r)
  if r.nameSource~=r.name then
    r.nameSource=r.name
    local name=r.displayName or r.name
    local first,rest=name:match("^([%a\128-\255'%-]+) (.+)$")
    if first and first:match('^[%a\128-\255]') and not rest:match('^%d+$') then
      local initial=first:match('^.[\128-\191]*')
      local sep=rest:find(' ',1,true) and '. ' or '.'
      if sep=='.' and not rest:find('%u') then
        local head=rest:match('^.[\128-\191]*')
        rest=(upperPL[head] or head:upper())..rest:sub(#head+1)
      end
      name=(upperPL[initial] or initial:upper())..sep..rest
    end
    r.shortName=name~='' and name or '-'
    r.textWidth=nil
  end
  return r.shortName
end

local function rank(a,b)
  if a.sort~=b.sort then return a.sort<b.sort end
  if a.pos~=b.pos then return a.pos<b.pos end
  return a.id<b.id
end
-- Retain split snapshots while driving, even with the standings closed.
-- Never use bestSplits: those sectors may belong to unrelated laps.
local histories,historyTime,historySession={},-1e9,-1
local function resetHistory()
  histories,historyTime,historySession={},-1e9,-1
end
local function readTimes(a)
  local out={}
  if a then
    for j=1,min(#a,32) do
      local x=a[j-1]
      if valid(x) then out[j]=x end
    end
  end
  return out
end
local function merge(dst,src)
  if src then
    for j,x in pairs(src) do
      if not dst[j] then dst[j]=x end
    end
  end
  return dst
end
local function validated(t,best,count)
  local a,sum,n,missing={},0,0,nil
  for j=1,count do
    if valid(t[j]) and t[j]<=best then
      a[j]=t[j] sum=sum+t[j] n=n+1
    else missing=j end
  end
  if n==0 then return {},0 end
  if n==count and count>1 and sum>best+10 and abs(a[count]-best)<=10 then
    for j=count,2,-1 do
      if a[j]<=a[j-1] then return {},0 end
      a[j]=a[j]-a[j-1]
    end
    return a,n
  end
  if sum>best+100 or n==count and abs(best-sum)>100 then return {},0 end
  if count>1 and n==count-1 and best-sum>1000 then
    a[missing]=best-sum
    return a,n,missing
  end
  return a,n
end
local function capture(sim)
  if historySession~=sim.currentSessionIndex or clockNow<historyTime then resetHistory() end
  if clockNow-historyTime<200 then return end
  historySession,historyTime=sim.currentSessionIndex,clockNow
  for i=0,sim.carsCount-1 do
    local c=ac.getCar(i)
    if present(c,i) then
      local h=histories[i]
      local name=ac.getDriverName(i)
      if not h or h.name~=name or h.lap>c.lapCount or h.sid~=c.sessionID then
        h={lap=c.lapCount,name=name,sid=c.sessionID,cur={},last={},best={}}
        histories[i]=h
      end
      local result=results[i]
      local last=result and result.last or c.previousLapTimeMs
      if c.lapCount~=h.lap then
        h.prev=(c.lapCount==h.lap+1) and h.cur or {}
        h.lap,h.cur,h.last,h.lastTime=c.lapCount,{}, {},nil
      end
      if valid(last) and h.lastTime~=last then
        h.last,h.lastTime={},last
      end
      if valid(last) then
        merge(h.last,readTimes(c.lastSplits))
        merge(h.last,h.prev)
      end
      local best=result and result.best or c.bestLapTimeMs
      if h.time~=best then h.time,h.best=best,{} end
      if valid(best) then
        -- An earlier session best can be faster than the best seen since joining.
        local current=readTimes(c.bestLapSplits)
        local cnt=sim.lapSplits and #sim.lapSplits or 0
        if cnt<1 then cnt=c.bestLapSplits and #c.bestLapSplits or 0 end
        local function consider(t,requireFull)
          local a,n,derived=validated(t,best,cnt)
          if n>0 and (not requireFull or n==cnt) and (not h.best.n or n>=h.best.n) then
            h.best={values=a,n=n,derived=derived}
          end
        end
        if cnt>0 and cnt<=32 then
          local sameLap=best==c.bestLapTimeMs
          local historical=sim.isOnlineRace and not replay and i~=0
            and sim.raceSessionType==ac.SessionType.Practice and result and result.verified[best]==-1
          consider(current,not sameLap and not (historical and not valid(c.bestLapTimeMs)))
          -- If LAST is unset, use its splits only if all measured values
          -- match the known PB. Do not mix independent sector records.
          if historical and (not h.best.n or h.best.n<cnt) and not valid(last) then
            local a,n,derived=validated(readTimes(c.lastSplits),best,cnt)
            if n==cnt and not derived then
              local sum=0
              for k=1,n do sum=sum+a[k] end
              if abs(sum-best)<=2 then h.best={values=a,n=n} end
            end
          end
          if result and result.recorded and result.savedBest==best then consider(result.savedSplits) end
          if last==best and not (result and (result.lastBad or result.pending)) then
            consider(h.last)
            if sameLap then consider(merge(current,h.last)) end
          end
        end
      end
      local live=readTimes(c.currentSplits)
      for j,x in pairs(live) do h.cur[j]=x end
      if c.currentSector and c.currentSector>0 and valid(c.previousSectorTime) then
        h.cur[c.currentSector]=c.previousSectorTime
      end
    else histories[i]=nil end
  end
end
local function getSplits(c,best,id)
  if not valid(best) then return nil end
  local h=histories[id]
  if h and h.time==best and h.sid==c.sessionID and h.name==ac.getDriverName(id) then
    return h.best.values,h.best.derived
  end
end

-- CSP can deliver racePosition a few frames after a visible pass. Only correct a
-- witnessed same-lap crossover, never infer a pass from a static or seeked frame.
local rowsByCar={}
local function passed(a,b)
  if not (a.moving and b.moving and a.oldP and b.oldP) then return false end
  if a.raceLap~=b.raceLap or a.oldLap~=a.raceLap or b.oldLap~=b.raceLap then return false end
  if a.oldPos>b.oldPos or b.p<=a.p or b.p-a.p>.1 then return false end
  if abs(a.oldP-a.p)>.03 or abs(b.oldP-b.p)>.03 then return false end
  return b.oldP<=a.oldP or (b.rank and a.rank and b.rank<a.rank and b.oldPos>=a.oldPos)
end
local function refresh(sim,details,quick)
  local timed=sim.raceSessionType==ac.SessionType.Practice or sim.raceSessionType==ac.SessionType.Qualify or sim.raceSessionType==ac.SessionType.Hotlap
  local racing=replay and sim.raceSessionType==ac.SessionType.Race
  local n=0
  fastest=nil
  if not quick then
    mins={}
    sectors=sim.lapSplits and #sim.lapSplits or 0
  end
  for i=0,max(0,sim.carsCount-1) do
    local c=ac.getCar(i)
    if present(c,i) then
      n=n+1
      local res=results[i]
      local row=rowsByCar[i]
      if not row or row.source~=res then
        row={id=i,source=res}
        rowsByCar[i]=row
      end
      row.oldPos,row.oldLap=row.pos,row.raceLap
      row.oldP=row.moving and row.at and clockNow>=row.at and clockNow-row.at<350 and row.p or nil
      row.moving=racing and c.isActive and not (c.isInPit or c.isInPitlane or c.isRaceFinished)
      row.at,row.p,row.active=clockNow,c.splinePosition,c.isActive
      row.raceLap=res and res.recorded and res.savedLaps or c.lapCount
      row.pos=c.racePosition>0 and c.racePosition or 10000
      row.best=res and res.best or c.bestLapTimeMs
      row.approx=res and res.approx
      row.sort=timed and (valid(row.best) and row.best or 1e10) or row.pos
      if details then
        if not quick or not row.name then
          row.name=ac.getDriverName(i) or '-'
          row.car=ac.getCarName(i) or '-'
          local clean,num=D.entry(row.name)
          row.displayName=clean
          row.number,row.logo=num or ac.getDriverNumber(i) or '-',logo(i)
        end
        row.laps,row.pit=res and res.laps or c.lapCount,c.isInPitlane or c.isInPit
        if valid(row.best) then fastest=min(fastest or row.best,row.best) end
        if not quick then row.splits,row.derived=getSplits(c,row.best,i) end
        if not quick and row.splits then
          for j,t in pairs(row.splits) do
            sectors=max(sectors,j)
            mins[j]=min(mins[j] or t,t)
          end
        end
      end
      grid[n]=row
    end
  end
  for i=#grid,n+1,-1 do grid[i]=nil end
  sectors=limit(sectors>0 and sectors or 3,1,6)
  table.sort(grid,rank)
  if racing then
    for i=2,n do
      local j=i
      while j>1 and passed(grid[j-1],grid[j]) do
        grid[j-1],grid[j]=grid[j],grid[j-1]
        j=j-1
      end
    end
  end
  -- Count only the focused car's class, in exactly the same order as the
  -- race standings (including replay position corrections).
  local cl=sim.raceSessionType==ac.SessionType.Race and G.mapStyle.multi and G.mapStyle.byCar[focusID]
  G.classPos,G.classSize,G.gridClasses=nil,0,G.mapStyle.byCar
  for i=1,n do
    grid[i].rank=i
    if cl and G.mapStyle.byCar[grid[i].id]==cl then
      G.classSize=G.classSize+1
      if grid[i].id==focusID then G.classPos=G.classSize end
    end
    if grid[i].id==focusID then me=i end
  end
  if details and mode==1 then
    local tr=initTrack(sim)
    local pace=valid(grid[me].best) and grid[me].best or fastest or max(1,sim.trackLengthM)*25
    local ahead,behind={},{}
    for i=1,n do
      local r=grid[i]
      if i~=me and r.active then
        local d=r.p-grid[me].p
        if not tr or tr.loop then d=(d+.5)%1-.5 end
        r.distance=d
        r.gap,r.estimated=relativeGap(r.id,d,sim,pace)
        local side=d>=0 and ahead or behind
        side[#side+1]=r
      end
    end
    local function byDistance(a,b)
      if abs(a.distance)==abs(b.distance) then return a.id<b.id end
      return abs(a.distance)<abs(b.distance)
    end
    table.sort(ahead,byDistance) table.sort(behind,byDistance)
    near={}
    for i=min(3,#ahead),1,-1 do near[#near+1]=ahead[i] end
    near[#near+1]=grid[me]
    for i=1,min(3,#behind) do near[#near+1]=behind[i] end
  end
  if not quick then age,sessionID,haveNames=0,sim.currentSessionIndex,details end
end

-- Use the same gold chip, rim and highlight in both leaderboards.
function G.leaderBadge(x,y,w,h)
  box(x-1,y-1,w+2,h+2,G.rim,5)
  box(x,y,w,h,G.leader,4)
  box(x+3,y+1,w-6,1,G.leaderSheen,1)
end
-- Main standings only. Position chip and side markers remain readable
-- when the user has switched off the background entirely.
G.selfAccent=color(66,236,255)
G.selfName=color(183,248,255)
G.selfFill={}
for level=1,22 do G.selfFill[level]=color(0,49,101,.84*level/22) end
function G.focusBoardRow(y,rh)
  -- Leave a gap between the position and the highlighted driver name.
  local left,right=67,1694
  local fill=G.selfFill[limit(floor(G.darkness('board')+.5),0,22)]
  if fill then box(left-2,y+1,right-left+4,rh-2,fill,3) end
  for x=left,right,right-left do
    box(x-3,y+1,6,rh-2,G.rim,2)
    box(x-2,y+2,4,rh-4,G.selfAccent,2)
  end
  G.row(0,y,1700,rh,true,left)
end
G.lightBand=color(190,210,235,.135)
function G.rowBand(id)
  if base==G.shades[0] then return nil end
  -- Keep the contrast on both transparent and opaque backgrounds.
  return G.darkness(id)>=55 and G.lightBand or G.shades[22]
end
local function standings()
  local total=#grid
  if total<1 then return end
  local size=32
  local pages=math.ceil(total/size)
  if follow then page=math.ceil(me/size) follow=false end
  if page>pages then page=1 end
  local first=(page-1)*size+1
  local rows=min(size,total-first+1)
  local rh=min(34,floor(816/min(size,total)))
  local height=rows*rh+24+(pages>1 and 33 or 0)
  panel('board',height)
  G.card(0,0,1700,height,7)
  D.label(0,0,66,21,D.hudWord('posShort'),14,dim,center)
  D.label(75,0,285,21,D.hudWord('driver'),14,dim)
  D.label(368,0,300,21,D.hudWord('car'),14,dim)
  D.label(776,0,44,21,D.hudWord('number'),14,dim,center)
  local sw=396/sectors
  for j=1,sectors do label(898+(j-1)*sw,0,sw,21,'S'..j,14,dim,center) end
  D.label(1295,0,144,21,D.hudWord('lapTime'),14,dim,center)
  D.label(1440,0,86,21,D.hudWord('laps'),14,dim,center)
  D.label(1529,0,160,21,D.hudWord('delta'),14,dim,center)
  local fs=min(20,rh-6)
  local band=G.rowBand('board')
  for n=1,rows do
    local i=first+n-1
    local r=grid[i]
    local y,h=22+(n-1)*rh,rh-2
    local mine=r.id==focusID
    if band and i%2==0 then box(2,y+1,1696,rh-1,band) end
    if mine then G.focusBoardRow(y,rh)
    else G.row(0,y,1700,rh,false) end
    if i==1 then
      G.leaderBadge(13,y+3,41,h-4)
      label(1,y+2,65,h,i,min(21,h-2),ink,center)
    else
      G.position(13,y+3,41,h-4,mine)
      label(1,y+2,65,h,i,fs,mine and ink or white,center)
    end
    number(r,776,y,h,false,mine,nil,1,1)
    local name=shortName(r)
    if mine then label(76,y+1,278,h,name,fs,ink) end
    label(75,y,278,h,name,fs,mine and G.selfName or white)
    ui.pushDWriteFont(normal)
    label(368,y,394,h,r.car,fs,mine and white or dim)
    for j=1,sectors do
      local value=r.splits and r.splits[j]
      local x=898+(j-1)*sw
      local record=value and value==mins[j]
      if value then
        if record then box(x+3,y+1,sw-6,h-2,G.sector,4) end
        label(x+3,y,sw-6,h,lapTime(value)..(r.derived==j and '*' or ''),min(fs-1,(sw-12)/4.3),record and white or dim,center)
      else label(x,y,sw,h,'—',16,dim,center) end
    end
    ui.popDWriteFont()
    if valid(r.best) then
      local best=r.best==fastest
      label(1295,y,144,h,(r.approx and "~" or "")..lapTime(r.best),fs,best and G.violet or white,center)
      if not best then
        label(1529,y,160,h,fmt('+%.3f',(r.best-fastest)/1000),fs,G.ahead,center)
      end
    else label(1295,y,144,h,'—',fs,dim,center) end
    label(1440,y,86,h,r.laps==0 and valid(r.best) and '1+' or tostring(r.laps)..(M==L.en and 'L' or ''),fs,white,center)
  end
  if pages>1 then
    local y=height-33
    line(6,y,1694,y,G.divider,1)
    label(32,y,1645,33,fmt('%s %d / %d     >     %s',D.hudWord('page'),page,pages,keys.page:boundTo() or '—'),16,dim,finish)
  end
end

-- Page icons mirror only the pages configured for this session.
function G.heading(y,h,title,width)
  width=width or 410
  D.label(13,y,width-173,h,title,18,white)
  local x,cy=width-23,y+h/2
  for i=4,1,-1 do
    if (i==1 and cfg.rel) or (i==2 and cfg.overall) or
        (not replay and (i==3 and cfg.electronics or i==4 and cfg.pit)) then
      local c=mode==i and white or G.silver
      if i==1 then
        for j=-1,1 do
          box(x-7,cy+5*j-1,2,2,c,1)
          box(x-3,cy+5*j-1,10,2,c,1)
        end
      elseif i==2 then
        for j=-1,1 do for k=-1,1 do box(x+j*5-1.6,cy+k*5-1.6,3.2,3.2,c,.5) end end
      elseif i==3 then
        line(x+2,cy-7,x-4,cy+1,c,2.4)
        line(x-4,cy,x+4,cy,c,2.4)
        line(x+4,cy-1,x-2,cy+7,c,2.4)
      else
        box(x-7,cy-7,10,13,c,1.3)
        box(x-5.5,cy-5.5,7,5,ink,.5)
        box(x-8,cy+5,12,2,c,.6)
        line(x+4,cy-6,x+7,cy-3,c,1.4)
        line(x+7,cy-3,x+7,cy+4,c,1.4)
        line(x+7,cy+4,x+2,cy+4,c,1.4)
      end
      if mode==i then box(x-10,y+h-2,20,2,G.active,1) end
      x=x-41
    end
  end
end

-- A car leading the session may appear anywhere in Relative, or be off the panel.
function G.driverRank(y,rank,mine)
  local first=rank==1
  local x,w,h=first and 5 or 7,first and 32 or 28,first and 26 or 22
  local top=y+17.5-h/2
  if first then
    G.leaderBadge(x,top,w,h)
  else
    box(x-1,top-1,w+2,h+2,G.rim,5)
    box(x,top,w,h,mine and G.watched or G.pack,4)
    box(x+3,top+1,w-6,1,G.frost,1)
  end
  label(x,y,w,35,rank,first and 21 or rank>99 and 15 or 18,first and ink or white,center)
end

-- Pit and electronics logic uses the original AC names, even after a language change.
D.rowKeys={['Brake Bias']='bias',['Engine Map']='engineMap',['Engine Brake']='engineBrake',
  Lights='lights',Wipers='wipers',['Pit Limiter']='limiter',['Pit Strategy']='strategy',
  ['Fuel to add']='refuel',Compound='compound'}
function D.rowName(row)
  local name=row.title
  local key=D.rowKeys[name]
  if key then return M[key] end
  if name=='L Indicator' then return '<  '..M.indicator end
  if name=='R Indicator' then return M.indicator..'  >' end
  if not row.kind then return name end
  local raw=name:upper()
  if row.kind=='pressure' then
    local tyre=raw:match('[FLR][FLR]$') or raw:match('[0-9]+$')
    if not tyre then
      local ax=raw:find('FRONT') and 'F' or raw:find('REAR') and 'R'
      local side=raw:find('LEFT') and 'L' or raw:find('RIGHT') and 'R'
      if ax and side then tyre=ax..side end
    end
    if tyre then return M.pressure..' '..tyre end
  elseif row.kind=='wing' then
    return (raw:gsub('WING',M.wing):gsub('FRONT','F'):gsub('REAR','R'))
  elseif row.kind=='repair' then
    if raw:find('BODY') or raw:find('AERO') or raw:find('CHASSIS') then return M.body end
    if raw:find('SUSP') then return M.suspension end
    if raw:find('ENGINE') then return M.engine end
    if raw:find('BRAKE') then return M.brakes end
    if raw=='REPAIR' then return M.repair end
    if raw:find('REPAIR') then return (raw:gsub('REPAIR',M.repair)) end
  end
  return name
end
function D.value(v)
  if M==L.en then return v end
  if v=='OFF' then return M.off end
  if v=='ON' then return M.on end
  if v=='No change' then return M.same end
  return v
end
function D.heading(key)
  if M==L.en then
    if key=='pit' then return 'PITSTOP' end
    return M[key]:upper()
  end
  return M[key]
end
local function miniGrid(sim)
  local relative=mode==1
  local list=relative and near or grid
  local mePos=me
  local fast=fastest
  if not relative and G.mapStyle.multi then
    -- Overall shows only the cars of the focused car's class.
    local cl=G.mapStyle.byCar[focusID]
    if cl then
      list,fast={},nil
      for _,r in ipairs(grid) do
        if G.mapStyle.byCar[r.id]==cl then
          list[#list+1]=r
          if r.id==focusID then mePos=#list end
          if valid(r.best) and (not fast or r.best<fast) then fast=r.best end
        end
      end
    end
  end
  local first=relative and 1 or limit(mePos-3,1,max(1,#list-6))
  local count=min(7,#list)
  -- Class codes use the badge slot even if no image has been loaded.
  local compact=not G.mapStyle.multi
  if compact then
    for n=1,count do
      local r=list[first+n-1]
      if r.logo and ui.isImageReady(r.logo) then compact=false break end
    end
  end
  -- Column order: position, name, class, number (total width unchanged).
  local nameX=44
  local nameWidth=127
  local nameEnd=nameX+nameWidth
  local classX=nameEnd+6
  local width=42+(compact and 73 or 107)+nameWidth+116
  panel('mfd',26+count*36,width)
  G.card(0,0,width,26+count*36,7)
  G.heading(0,26,D.heading(relative and 'relative' or 'overall'),width)
  local band=G.rowBand('mfd')
  for n=1,count do
    local r=list[first+n-1]
    local y=26+(n-1)*36
    local mine=r.id==focusID
    if band and n%2==0 then box(2,y+1,width-4,35,band,2) end
    G.row(0,y,width,36,mine)
    local shownRank=relative and r.rank or first+n-1
    G.driverRank(y,shownRank,mine)
    local hovered=false
    if replay and not editing then
      local gui=ac.getUI()
      local mx,my=(gui.mousePos.x-ox)/s,(gui.mousePos.y-oy)/s
      hovered=not gui.wantCaptureMouse and mx>=nameX-4 and mx<nameEnd+3 and my>=y and my<y+34
      if hovered then
        line(nameX,y+30,nameEnd,y+30,yellow,1)
        if gui.isMouseLeftKeyClicked then
          ui.captureMouse(true)
          ac.focusCar(r.id)
          age=1
        end
      end
      if mine then box(nameX-5,y+7,2,21,yellow,1) end
    end
    local name=shortName(r)
    if not r.textWidth then
      r.textWidth=ui.measureDWriteText and ui.measureDWriteText(name,19).x or 0
    end
    local fs=r.textWidth>nameWidth and max(14,19*nameWidth/r.textWidth) or 19
    label(nameX,y,nameWidth,34,name,fs,(hovered or replay and mine) and yellow or white)
    number(r,classX,y,34,compact,nil,true)
    local value,col='—',white
    local res=results[r.id]
    if relative and res and not res.lastBad and res.flashUntil>clockNow and valid(res.flash) then
      value=lapTime(res.flash)
      col=green
    elseif relative and not mine then
      value=fmt('%+.1f',r.gap)
      col=r.distance>=0 and G.ahead or G.behind
    elseif not relative then
      if replay and valid(r.best) then
        value=(r.approx and '~' or '')..lapTime(r.best)
        col=r.best==fast and green or white
      elseif not replay and sim.raceSessionType==ac.SessionType.Race and shownRank>1 then
        local gap=ac.getGapBetweenCars(r.id,list[1].id)
        if gap and gap>=0 and gap<9999 then value=fmt('+%.1f',gap) col=G.ahead end
      elseif valid(r.best) then
        if r.best==fast then value=lapTime(r.best)
        else value=fmt('+%.3f',(r.best-fast)/1000) col=G.ahead end
      end
    end
    if not relative and not replay and not sim.isOnlineRace and valid(r.best) then
      -- Keep the gap as a second line when the offline standings have a PB.
      local gap=value:sub(1,1)=='+'
      label(width-111,y,101,gap and 19 or 34,lapTime(r.best),gap and 17 or 19,
        r.best==fast and green or white,finish)
      if gap then label(width-111,y+19,101,15,value,14,col,finish) end
    else
      label(width-111,y,101,34,value,19,col,finish)
    end
  end
end

-- Bindings only edit an explicitly selected row. Opening a page never writes a setting.
local entries,ttl,warning={},0,0
local function add(title,value,change,id,repeatable)
  entries[#entries+1]={title=title,value=value,change=change,id=id or title,repeatable=repeatable}
end
local function switch(title,active,fn)
  add(title,active and 'ON' or 'OFF',function(d)
    if active~=(d>0) then return fn(d>0) end
  end)
end
local function electronics(c)
  if c.brakesCockpitBias and c.brakesBiasLimitUp>c.brakesBiasLimitDown then
    add('Brake Bias',fmt('%.1f%%',100*c.brakeBias),function(d)
      local inc=c.brakesBiasStep
      if inc>.05 then inc=inc/100 end
      ac.setBrakeBias(limit(c.brakeBias+d*(inc>0 and inc or .005),c.brakesBiasLimitDown,c.brakesBiasLimitUp))
    end)
  end
  if c.absModes>0 then add('ABS',c.absMode,function(d) ac.setABS(limit(c.absMode+d,0,c.absModes)) end) end
  if c.tractionControlModes>0 then add('TC',c.tractionControlMode,function(d) ac.setTC(limit(c.tractionControlMode+d,0,c.tractionControlModes)) end) end
  if c.tractionControl2Modes>1 then
    add('TC 2',c.tractionControl2,function(d)
      ac.simulateCustomHotkeyPress(d>0 and '__EXT_TC2_UP' or '__EXT_TC2_DOWN',1)
    end)
  end
  if c.fuelMaps and c.fuelMaps>0 then
    add('Engine Map',c.fuelMap,function(d)
      if d>0 then ac.simulateCustomHotkeyPress('__EXT_ENGINEMAP_UP',1) end
    end)
    entries[#entries].forward=true
  end
  if c.hasEngineBrakeSettings and c.engineBrakeSettingsCount>1 then
    add('Engine Brake',c.currentEngineBrakeSetting+1,function(d)
      ac.setEngineBrakeSetting(limit(c.currentEngineBrakeSetting+d,0,c.engineBrakeSettingsCount-1))
    end)
  end
  if c.headlightsAreHeadlights then switch('Lights',c.headlightsActive,ac.setHeadlights) end
  if c.wiperModes>1 then
    add('Wipers',c.wiperSelectedMode==0 and 'OFF' or c.wiperSelectedMode,function(d)
      ac.setWiperMode(limit(c.wiperSelectedMode+d,0,c.wiperModes-1))
    end)
  end
  if c.hasTurningLights then
    switch('L Indicator',c.turningLeftLights,function(on) ac.setTurningLights(on and ac.TurningLights.Left or ac.TurningLights.None) end)
    switch('R Indicator',c.turningRightLights,function(on) ac.setTurningLights(on and ac.TurningLights.Right or ac.TurningLights.None) end)
  end
end
local function spinner(p,preset)
  if p.readOnly or not p.name or p.max<=p.min then return end
  local t=p.type
  local title=p.name:gsub('_',' ')
  local value=tostring(p.value)
  local toggle=false
  if t=='fuel' then
    title='Fuel to add'
    value=p.value..' L'
  elseif t=='pressure' then
    value=p.value..' psi'
  elseif t=='repair' then
    toggle=p.max-p.min==1
    if toggle then value=p.value==p.max and 'ON' or 'OFF' end
  elseif t=='compound' then
    title='Compound'
    -- A negative "no change" index is unambiguous. For other ranges use AC's own index.
    if p.min<0 then
      value=p.value<0 and 'No change' or ac.getTyresName(0,p.value) or value
    else
      value='#'..value
    end
  elseif t~='wing' then return end
  add(title,value,function(d,apply)
    local x=toggle and (d>0 and p.max or p.min) or limit(p.value+d,p.min,p.max)
    if apply and t=='compound' and p.value==p.max then x=p.min end
    if x==p.value then return true end
    return ac.setPitstopSpinnerValue(p.name,x,preset)
  end,'pit/'..p.name,t=='fuel' or t=='pressure')
  entries[#entries].kind=t
end
local function pitstop(sim,c)
  if not sim.isPitsSpeedLimiterForced then
    switch('Pit Limiter',c.manualPitsSpeedLimiterEnabled,function() ac.simulateCustomHotkeyPress('__EXT_PIT_LIMITER',1) end)
  end
  if not ac.getPitstopSpinners or not ac.setPitstopSpinnerValue then return end
  local ok,spinners=pcall(ac.getPitstopSpinners)
  if not ok or not spinners or #spinners==0 then return end
  local preset=sim.currentQuickPitPreset
  if preset==nil or preset<0 then return end
  local count=0
  for _,p in ipairs(spinners) do
    if p.values then count=max(count,#p.values) end
  end
  count=min(count,3)
  if count>1 and ac.setCurrentQuickPitPreset then
    add('Pit Strategy',preset+1,function(d) return ac.setCurrentQuickPitPreset((preset+d)%count) end)
  end
  for _,p in ipairs(spinners) do spinner(p,preset) end
end
local function enabled(i)
  return i==1 and cfg.rel or i==2 and cfg.overall or i==3 and cfg.electronics or i==4 and cfg.pit
end
local function rebuild(sim,c)
  entries={}
  ttl=.15
  if not c or not c.physicsAvailable or replaying(sim) then return end
  if mode==3 then electronics(c) elseif mode==4 then pitstop(sim,c) end
  cursor=limit(cursor,1,max(1,#entries))
end
local repeatTime,heldID,repeatDir=0,nil,0
-- Both directions share the same ring. Page 0 (hidden) is always available.
local function advance(sim,c,step,last)
  cursor,warning,age,heldID=1,0,1,nil
  repeat
    mode=(mode+step)%(last+1)
    if mode==0 then return end
    if enabled(mode) then
      if mode<3 then return end
      rebuild(sim,c)
      if #entries>0 then return end
    end
  until false
end
local function pageStep()
  if keys.previous:pressed() then return -1 end
  if keys.cycle:pressed() or mode>0 and not enabled(mode) then return 1 end
end
-- Replay pages have no dependency on the local car or a running physics step.
local function replayPage(pageID)
  mode,cursor,heldID,age=pageID,1,nil,1
  if pageID~=0 then showBoard(false) end
end
local function replayNavigation()
  if not cfg.enabled or not cfg.mfd or keys.close:pressed() then replayPage(0) return end
  local step=pageStep()
  if step then
    advance(nil,nil,step,2)
    replayPage(mode)
  end
end
local function navigate(sim,c,dt)
  if keys.close:pressed() then mode,heldID=0,nil return end
  local step=pageStep()
  if step then advance(sim,c,step,4) return end
  if mode<3 then return end
  ttl=ttl-dt
  warning=max(0,warning-dt)
  if ttl<=0 then rebuild(sim,c) end
  if #entries==0 then advance(sim,c,1,4) return end
  if keys.up:pressed() then cursor=(cursor-2)%#entries+1 return end
  if keys.down:pressed() then cursor=cursor%#entries+1 return end
  local item=entries[cursor]
  local apply=keys.apply:pressed()
  local dir=apply and 1 or keys.more:pressed() and 1 or keys.less:pressed() and -1 or 0
  if dir~=0 then
    heldID,repeatDir,repeatTime=item.id,dir,.44
  elseif item.repeatable and heldID==item.id and ((repeatDir>0 and keys.more:down()) or (repeatDir<0 and keys.less:down())) then
    repeatTime=repeatTime-dt
    if repeatTime<=0 then dir,repeatTime=repeatDir,.095 end
  else heldID=nil end
  if dir==0 or replaying(sim) or sim.isPaused or not c.physicsAvailable then return end
  rebuild(sim,c)
  local live=entries[cursor]
  if not live or live.id~=item.id then heldID=nil return end
  if apply and live.value=='ON' then dir=-1 end
  local function activate()
    if apply and (live.id=='TC' or live.id=='ABS') then
      local tc=live.id=='TC'
      local value=tc and c.tractionControlMode or c.absMode
      local count=tc and c.tractionControlModes or c.absModes
      local input=carInputs()
      if value>=count or not input then
        if tc then ac.setTC((value+1)%(count+1)) else ac.setABS((value+1)%(count+1)) end
      elseif tc then input.tractionControlUp=true
      else input.absUp=true end
      return true
    end
    return live.change(dir,apply)
  end
  local ok,accepted=pcall(activate)
  if not ok or accepted==false then warning=1.6 heldID=nil end
  ttl=0
end

-- Session plan for the player's car. Kept in memory across practice, qualifying and race.
local planner={}
do
  local Q,R,P=ac.SessionType.Qualify,ac.SessionType.Race,ac.SessionType.Practice
  local function empty()
    return {duration='',lap='',burn='',elapsed=1,qual={},excluded={}}
  end
  local state=empty()
  local function addTime(ms)
    if valid(ms) and ms>=1000 then state.best=min(state.best or ms,ms) end
  end
  local function readSchedule(sim)
    local current=sim.currentSessionIndex
    local last=max(current,(sim.sessionsCount or 0)-1)
    local race,q
    for i=0,last do
      local session=ac.getSession(i)
      local kind=i==current and sim.raceSessionType or session and session.type
      if session then
        if kind==R and i>=current and not race then race=session end
        if kind==Q and i<current then q=session end
      end
    end
    if state.kind==R and q then
      local rows=q.leaderboard
      if rows then
        for i=0,#rows-1 do
          local entry=rows[i]
          if entry then
            local id=entry.car and entry.car.index
            local bad=id and state.excluded[id]
            -- A raw qualifying entry must not reintroduce a rejected player time.
            if not (id==0 and state.qual[0]~=nil) and (not bad or not bad[entry.bestLapTimeMs]) then
              addTime(entry.bestLapTimeMs)
            end
          end
        end
      end
    end
    -- Never use the practice/qualifying countdown to plan the race.
    local timed=race and race.isTimedRace or state.kind==R and sim.isTimedRace
    local laps=race and completed(race.laps) or 0
    local minutes=race and race.durationMinutes or 0
    if laps>0 and not timed then
      if not state.fixed then state.duration='' end
      state.fixed,state.length,state.extra=true,laps,false
    else
      if state.fixed then return end
      if race then state.extra=race.hasAdditionalLap==true end
      if minutes>0 and minutes<=10080 then
        state.length=floor(minutes*60000+.5)
      elseif state.kind==R and timed and not state.length and sim.sessionTimeLeft
        and sim.sessionTimeLeft>0 and sim.currentSessionTime and sim.currentSessionTime>=0 then
        -- Current race only. The clock may already have run for several minutes.
        local total=sim.sessionTimeLeft+sim.currentSessionTime
        if total>=1000 and total<=604800000 then state.length=floor(total/1000+.5)*1000 end
      end
    end
  end
  function planner.newSession()
    state.pending=true
  end
  local function start(sim)
    local kind=sim.raceSessionType
    local track=ac.getTrackFullID and ac.getTrackFullID() or ''
    local model=ac.getCarID(0)
    if state.track~=track or state.model~=model or kind==P or (kind==Q and state.kind==R) then
      state=empty()
    end
    if kind==Q then state.best,state.qual,state.excluded=nil,{},{} end
    state.index,state.kind,state.track,state.model=sim.currentSessionIndex,kind,track,model
    state.pending,state.elapsed,state.sample=false,1,nil
  end
  local function sampleFuel(car)
    -- If AC has no estimate, use fuel consumed between consecutive finishes.
    local f,n=car.fuel,car.lapCount
    local a=state.sample
    if not a then
      state.sample={last=f,n=n,p=car.splinePosition}
      return
    end
    local pit=car.isInPitlane or car.isInPit
    local pos=car.splinePosition
    local jump=abs(a.p-pos)>.25 and not (a.p>.9 and pos<.1)
    if pit or jump or f>a.last+.02 or n<a.n then a.start=nil end
    if n~=a.n then
      a.used=a.start and n==a.n+1 and pos<.15 and a.start-f or nil
      a.start=not pit and pos<.15 and f or nil
    end
    local res=results[0]
    if a.used and res and (not res.pending or not valid(res.last) and car.isLastLapValid==true) then
      if not res.lastBad and a.used>.001 and a.used<1000 then
        state.measured=state.measured and (state.measured+a.used)*.5 or a.used
      end
      a.used=nil
    end
    a.last,a.n,a.p=f,n,pos
  end
  function planner.update(sim,dt)
    if replay or sim.isInMainMenu or sim.currentSessionIndex<0 then return end
    local car=ac.getCar(0)
    if not car then return end
    if state.pending or state.index~=sim.currentSessionIndex or state.kind~=sim.raceSessionType then
      start(sim)
    end
    if car.physicsAvailable then
      sampleFuel(car)
      if car.fuelPerLap and car.fuelPerLap>.001 and car.fuelPerLap<1000 then
        state.acBurn=car.fuelPerLap
      end
    end
    state.elapsed=state.elapsed+dt
    if state.elapsed>=.5 then
      state.elapsed=0
      pcall(readSchedule,sim)
    end
    if state.kind==Q then
      -- Recompute, so a delayed rejection also removes a provisional pole time.
      state.best=nil
      for i=0,sim.carsCount-1 do
        local r=results[i]
        if r then state.qual[i],state.excluded[i]=r.best,r.bad end
      end
      for _,ms in pairs(state.qual) do addTime(ms) end
    end
  end

  local function num(v)
    local x=tonumber((v:gsub(',','.')))
    if x and x>0 and x<1e7 then return x end
  end
  local function parseTime(v)
    local m,ss=v:match('^%s*(%d+):([%d%.,]+)%s*$')
    if m then
      local s=tonumber((ss:gsub(',','.')))
      if s and s>=0 and s<60 then return tonumber(m)*60+s end
    else return num(v) end
  end
  local function decimal(x)
    return (fmt('%.2f',x):gsub('%.',','))
  end
  local function field(key,title,auto)
    D.text(title,D.width*.37)
    ui.sameLine(D.width*.40)
    D.text(auto or '—',D.width*.26,state[key]=='' and white or dim)
    ui.sameLine(D.width*.70)
    ui.setNextItemWidth(D.width*.28)
    state[key]=ui.inputText('##fuel_'..key,state[key])
  end
  local function row(title,value,col)
    D.text(title,D.width*.37)
    ui.sameLine(D.width*.40)
    D.text(value,D.width*.58,col or white)
  end
  local function calculate(sim,car)
    local fixed=state.fixed
    local burn=state.acBurn or state.measured
    local src=state.acBurn and 'AC' or 'HUD'
    if sim.fuelConsumptionRate==0 then burn,src=0,T.off end
    local auto=state.length
    D.text(T.fuel..'     /     '..T.race)
    ui.separator()
    D.text(T.race,D.width*.37,dim)
    ui.sameLine(D.width*.40) D.text('AC / HUD',D.width*.26,dim)
    ui.sameLine(D.width*.70) D.text(T.manual,D.width*.28,dim)
    field('duration',fixed and T.laps or T.race..' (min)',auto and (fixed and tostring(auto) or fmt('%g',auto/60000)))
    if not fixed then field('lap','Q  /  '..T.best,state.best and lapTime(state.best)) end
    field('burn','L / '..T.lap,burn and decimal(burn))
    if not fixed then
      local extra=state.extra
      if state.override~=nil then extra=state.override end
      if D.toggle('extra',T.race..'   00:00   + 1   '..T.lap,extra or false) then state.override=not extra end
    end
    if D.btn('fuelReset',T.reset..'   →   AC / HUD',D.width*.6,26) then
      state.duration,state.lap,state.burn,state.override='','','',nil
    end
    D.text(T.manual..'   [     ]   →   AC / HUD',nil,dim)
    if not fixed then D.text('Q     102.500 s   =   1:42.500',nil,dim) end
    ui.separator()
    local length=auto
    if state.duration~='' then
      local v=num(state.duration)
      if fixed then
        length=v and v==floor(v) and v<=65534 and v or nil
      else
        length=v and v<=10080 and floor(v*60000+.5) or nil
      end
    end
    if not length or length<=0 then
      D.text(T.manual..'   →   '..(fixed and T.laps..' (1, 2, 3…)' or T.race..' (min)')..'   > 0',nil,yellow)
      return
    end
    local laps=length
    if not fixed then
      local pace=state.best
      if state.lap~='' then
        local seconds=parseTime(state.lap)
        pace=seconds and floor(seconds*1000+.5) or nil
      end
      if not valid(pace) or pace<1000 then
        D.text('Q  /  '..T.best..'    —    '..T.manual..'   →   1:42.500',nil,yellow)
        return
      end
      -- Both operands are integer milliseconds. An exact quotient stays unchanged.
      laps=math.ceil(length/pace)
      local extra=state.override
      if extra==nil then extra=state.extra end
      if extra then laps=laps+1 end
      row(T.race,fmt('%g min / %s%s',length/60000,lapTime(pace),extra and ' + 1' or ''),dim)
    end
    row(T.laps,tostring(laps),white)
    if state.burn~='' then burn,src=num(state.burn),T.manual end
    if not burn or burn>=1000 then
      D.text(T.burn..'   —   '..T.manual..'   →   L / '..T.lap,nil,yellow)
      return
    end
    local total=laps*burn
    row(T.burn,decimal(burn)..' L/'..T.lap..'  ('..src..')',dim)
    row(T.needed,decimal(total)..' l',green)
    row(T.needed..'  ↑ L',fmt('%d l',math.ceil(total-1e-5)),white)
    if car and car.physicsAvailable then
      local cap=car.maxFuel
      row(T.tank,decimal(car.fuel)..' l'..(cap and cap>0 and fmt(' / %g l',cap) or ''),dim)
      if cap and cap>0 and total>cap+.00001 then
        row(T.refuel,'+ '..decimal(total-cap)..' l',yellow)
        D.text(T.pit..'   →   '..T.refuel,nil,yellow)
      end
    end
    D.text(T.reserve..'   + 0 L',nil,dim)
  end
  function planner.draw()
    local sim=ac.getSim()
    if replaying(sim) then
      D.text(T.live,nil,dim)
      return
    end
    calculate(sim,ac.getCar(0))
  end
end

-- A reconnect can reuse a slot without a disconnected frame in between.
local function resetDriver(i)
  if replay or not i or i<0 then return end
  finishes[i]=nil
  if i==0 then personal.reset() end
  results[i],lb[i],histories[i],traces[i],pressures[i]=nil,nil,nil,nil,nil
  age=1
end
if ac.onClientDisconnected then ac.onClientDisconnected(resetDriver) end
if ac.onClientConnected then ac.onClientConnected(resetDriver) end

ac.onSessionStart(function()
  endLook()
  pressures={}
  personal.reset()
  planner.newSession()
  input.cancel()
  clearResults()
  resetHistory()
  setEditing(false)
  traces,lastSample,lastSession={},-1e9,-1
  age,sessionID,haveNames=1,-1,false
  mode,cursor,heldID=0,1,nil
  showBoard(false)
  track=nil
end)

local replayRenderFrame
function script.update(dt)
  local gui,sim=ac.getUI(),ac.getSim()
  local rep=replaying(sim)
  if rep and sim.frame~=nil and replayRenderFrame==sim.frame then return end
  replayRenderFrame=rep and sim.frame or nil
  local frame=rep and sim.replayCurrentFrame or -1
  if rep~=replay or rep and (frame<lastFrame or frame>lastFrame+90) then
    traces,lastSample={},-1e9
    clearResults()
    resetHistory()
    age=1
    if mode>=3 then mode=0 end
    heldID=nil
  end
  replay,lastFrame=rep,frame
  lapsUpdate(sim,gui.dt or dt)
  if track==false then G.retryMap=(G.retryMap or 0)-dt end
  planner.update(sim,gui.dt or dt)
  if cfg.map or cfg.mfd or cfg.board or cfg.timing and cfg.position then
    G.mapStyle.refresh(sim,gui.dt or dt,false)
  end
  if cfg.board or editing then capture(sim) end
  if cfg.enabled and cfg.mfd and cfg.rel then sample(sim) end
  local capturing=input.poll(keys,gui,gui.dt or dt,replay)
  if capturing or (not replay and (gui.wantCaptureKeyboard or sim.isInMainMenu)) or editing then
    sharedLook(false)
    if cfg.hold then showBoard(false) end
    heldID=nil
    return
  end
  if keys.hud:pressed() then cfg.enabled=not cfg.enabled end
  if not cfg.enabled or not cfg.board then showBoard(false)
  elseif cfg.hold then showBoard(keys.board:down())
  elseif keys.board:pressed() then showBoard(not open) end
  if open and keys.page:pressed() then page,follow=page+1,false end
  if replay then
    sharedLook(false)
    if not gui.appsHidden and not gui.uiHidden then replayNavigation() end
    return
  end
  local before=mode
  if not cfg.mfd or not cfg.enabled then mode=0 end
  local visible=cfg.enabled and cfg.mfd and not open and not gui.appsHidden and not gui.uiHidden
  if visible and not sim.isPaused then
    local c=ac.getCar(0)
    if c then navigate(sim,c,dt) end
  else heldID=nil end
  -- Hidden, Relative and Overall do not consume the shared navigation keys.
  sharedLook(not replay and not sim.isPaused and mode<3 and before<3)
end

local function drawMFD(sim,c)
  if mode<=2 then miniGrid(sim) return end
  if #entries==0 then return end
  local pit=mode==4
  local top=pit and 76 or 30
  local rows=min(#entries,14)
  local first=limit(cursor-7,1,#entries-rows+1)
  local height=top+28*rows+27
  panel('mfd',height)
  if pit then
    local function cell(x,w,title,value)
      G.card(x,0,w,42,5)
      D.label(x,0,w,17,title,13,dim,center)
      label(x,17,w,25,value,16,white,center)
    end
    cell(0,98,D.heading('grip'),fmt('%.0f%%',sim.roadGrip*100))
    cell(102,187,D.heading('air')..'  /  '..D.heading('track'),fmt('%.0f°C     /     %.0f°C',sim.ambientTemperature,sim.roadTemperature))
    cell(293,117,D.heading('wind'),fmt('%.0f km/h',sim.windSpeedKmh))
  end
  G.card(0,top-29,410,height-top+29,7)
  G.heading(top-29,29,D.heading(pit and 'pit' or 'electronics'))
  for n=1,rows do
    local j=first+n-1
    local row=entries[j]
    local y=top+(n-1)*28
    G.row(0,y,410,28,j==cursor)
    if j==cursor then
      box(1,y+3,4,22,G.active,1)
      box(281,y+3,116,22,G.rank,4)
    end
    D.label(13,y,193,27,D.rowName(row),16,white)
    label(208,y,70,27,row.forward and '+  >' or '<  – / +  >',14,white,center)
    D.label(283,y,113,27,D.value(row.kind=='compound' and D.compound(row.value) or row.value),17,white,center)
  end
  line(6,height-26,404,height-26,G.divider,1)
  if warning>0 then D.label(10,height-26,390,26,M.error..' / AC',15,yellow,center)
  else
    label(12,height-26,62,26,fmt('%d / %d',cursor,#entries),14,dim)
    local info=D.heading('settings')
    if pit then
      info=fmt('%s  %.1f L',M.fuel,c.fuel)
      if c.fuelPerLap>0 then info=info..fmt('     /     %.2f L/%s',c.fuelPerLap,M.lap) end
    end
    D.label(80,height-26,317,26,info,14,dim,finish)
  end
end

function script.drawHUD()
  local sim,gui=ac.getSim(),ac.getUI()
  local rep=replaying(sim)
  -- Keep bindings responsive even if a paused replay only calls the UI path.
  if rep and sim.frame~=nil and replayRenderFrame~=sim.frame then script.update(gui.dt or 0) end
  if not cfg.enabled then return end
  local target=rep and sim.focusedCar or 0
  if not target or target<0 or target>=sim.carsCount or not ac.getCar(target) then
    target=rep and focusID<sim.carsCount and focusID or 0
    if rep and not ac.getCar(target) then
      for i=0,sim.carsCount-1 do
        if present(ac.getCar(i),i) then target=i break end
      end
    end
  end
  if target~=focusID then focusID,age,follow=target,1,true end
  local car=ac.getCar(focusID)
  if not car or gui.appsHidden or gui.uiHidden or (sim.isInMainMenu and not rep) then return end
  W,H=gui.windowSize.x,gui.windowSize.y
  if W<10 or H<10 then return end
  unit=min(W/1920,H/1080)*limit(cfg.zoom,60,160)/100
  if editing then rects={} end
  local full=(open and cfg.board) or (editing and editTable)
  local details=full or cfg.mfd and (mode==1 or mode==2)
  age=age+ui.deltaTime()
  if details or cfg.timing and cfg.position then
    if age>.20 or sessionID~=sim.currentSessionIndex or G.gridClasses~=G.mapStyle.byCar or details and not haveNames then
      refresh(sim,details,false)
    elseif replay then
      refresh(sim,details,true)
    end
  end
  G.compositionPending=cfg.noFrost and ui.forceSimplifiedComposition~=nil
  ui.pushDWriteFont(D.special(M) and (D.font..';Weight=Bold') or bold)
  if cfg.session then sessionClock(sim,car) end
  if full then standings()
  else
    if cfg.timing then timing(car,me,#grid) end
    local rev=rpmRatio(car)
    if cfg.dash then dashboard(car,rev) end
    if cfg.leds and (editing or car.rpmLimiter>0) then rpmLights(rev) end
    if cfg.tyres then tyres(car) end
    if cfg.map then drawMap(sim,car) end
    if cfg.radar then radar.draw(sim,car) end
    if cfg.mfd and mode~=0 then
      drawMFD(sim,car)
    elseif editing and cfg.mfd then
      panel('mfd')
      G.card(0,0,410,282,7)
      label(0,0,410,282,'MFD',28,white,center)
    end
  end
  if editing then
    if D.special(T) then ui.pushDWriteFont(D.font..';Weight=Bold') end
    overlay(gui)
    if D.special(T) then ui.popDWriteFont() end
  end
  ui.popDWriteFont()
end

local function check(id,text,w)
  if D.toggle(id,text,cfg[id],w) then cfg[id]=not cfg[id] end
end
local function slider(id,name,lo,hi,pattern,panelID)
  local width=D.width*.52
  ui.setNextItemWidth(width)
  local value,changed=ui.slider('##slider_'..id,panelID and G.darkness(panelID) or cfg[id],lo,hi,pattern or '%.1f%%')
  ui.sameLine()
  D.text(name,D.width-width-15)
  if not changed then return end
  if panelID then
    value=limit(floor(value+.5),0,100)
    if panelID=='radar' then cfg.radarTransparency=100-value
    else cfg[panelID..'Dim']=value end
  else cfg[id]=limit(value,lo,hi) end
end
local function resetPanel(p)
  local k=p[1]
  if k=='tyres' then cfg.tyreFree=false end
  if k~='radar' then cfg[k..'Dim']=-1 end
  cfg[k..'X'],cfg[k..'Y'],cfg[k..'Scale']=p[3],p[4],100
end
local function profileSelector()
  D.text(T.wheel)
  for i,name in ipairs({T.round,'GT'}) do
    if i==2 then ui.sameLine() end
    if D.btn('profile'..i,(cfg.gt==(i==2) and '•  ' or '')..name,(D.width-12)/2) then
      endLook()
      cfg.gt=i==2
      input.cancel()
      keys=profiles[i]
      input.stopHeld(keys)
      heldID,mode,cursor=nil,0,1
      showBoard(false)
    end
  end
  ui.separator()
  input.status()
end
G.controls={
  {'Button',color(30,53,79,.88)}, {'ButtonHovered',color(35,91,150,.97)},
  {'ButtonActive',G.rank}, {'CheckMark',G.light}, {'FrameBg',color(29,48,70,.87)},
  {'FrameBgHovered',color(45,76,110,.97)}, {'FrameBgActive',color(35,91,150,.97)},
  {'SliderGrab',blue}, {'SliderGrabActive',G.light}, {'Separator',rail}
}
function D.languages()
  local w=D.width*.44
  ui.setNextItemWidth(w)
  if ui.beginCombo('##language','',ui.ComboFlags and ui.ComboFlags.HeightLarge or 0) then
    for _,lang in ipairs(L.list) do
      local active=T.code==lang[1]
      local picked=ui.selectable('##locale_'..lang[1],active,0,vec2(0,22))
      D.caption(lang[2],8,5,ui.Alignment.Start)
      if active then ui.setItemDefaultFocus() end
      if picked then
        input.cancel()
        cfg.language=lang[1]
        useLanguage()
      end
    end
    ui.endCombo()
  end
  D.caption(T.name,7,28,ui.Alignment.Start)
  for i,str in ipairs({T.menu,T.menu..' + MFD + HUD'}) do
    ui.sameLine()
    if D.btn('scope'..i,(cfg.translateMFD==(i==2) and '•  ' or '')..str,(D.width-w-22)*(i==1 and .39 or .61),24) then
      cfg.translateMFD=i==2
      useLanguage()
    end
  end
end
function D.pair(a,b,c,d,indent)
  if indent then ui.offsetCursorX(18) end
  check(a,b,D.width*.51-(indent and 22 or 4))
  ui.sameLine(D.width*.53)
  check(c,d,D.width*.46)
end
function D.mapSettings()
  D.pair('map',T.map,'fixedMap',T.fullMap)
  if not cfg.fixedMap then slider('radius',T.range,80,400,'%.0f m') end
  check('headingUp',T.heading)
  if not cfg.headingUp then slider('rotation',T.rotate,0,360,'%.0f°') end
  ui.separator()
  check('multiColors',T.classes..'  /  '..T.colors)
  G.mapStyle.settings(D,T,ac.getSim())
end
function D.widgets()
  check('timing',T.timing)
  if cfg.timing then
    D.pair('position',T.position..' / '..T.laps,'timer',T.timer,true)
    D.pair('times',T.best..' / '..T.last..' / '..T.pred,'delta',T.delta,true)
    if cfg.position then ui.offsetCursorX(18) check('pcClock',T.pc,D.width-18) end
  end
  ui.separator()
  D.pair('session',T.session,'clock',T.track..'  hh:mm')
  ui.separator()
  D.pair('dash',T.dash,'leds','LED / RPM')
  if cfg.dash then
    D.pair('fuel',T.fuel..' / '..T.burn,'pedals',T.pedals..' (3)',true)
    ui.offsetCursorX(18) check('aids','TC / ABS / '..T.bias,D.width-18)
  end
  if cfg.pedals then ui.offsetCursorX(18) check('flipClutch',T.invert,D.width-18) end
  ui.separator()
  check('tyres',D.panel('tyres'))
  if cfg.tyres then
    D.pair('pressure',T.pressure..' (psi)','temps',T.temp..' (°C)',true)
    if cfg.pressure then ui.offsetCursorX(18) check('psiDelta',T.target..'  (+/− psi)',D.width-18) end
  end
  ui.separator()
  check('board',T.board)
  if cfg.board then slider('boardDim',T.dim,0,100,'%.0f%%','board') end
  D.pair('map',T.map,'fixedMap',T.fullMap)
  if cfg.map and not cfg.fixedMap then slider('radius',T.range,80,400,'%.0f m') end
  if cfg.map then check('headingUp',T.heading) end
  if cfg.map and not cfg.headingUp then
    slider('rotation',T.rotate,0,360,'%.0f°')
    if D.btn('flipMap',T.rotate..'  +180°',(D.width-12)/2,23) then cfg.rotation=(cfg.rotation+180)%360 end
    ui.sameLine()
    if D.btn('zeroMap',T.reset..'  0°',(D.width-12)/2,23) then cfg.rotation=0 end
  end
  check('radar',T.radar)
  if cfg.radar then
    slider('radarTransparency',T.opacity,0,100,'%.0f%%')
    slider('radarGridOpacity',T.gridOpacity,0,100,'%.0f%%')
    slider('radarRed',T.alert,.3,2,'%.1f m')
  end
  check('mfd','MFD')
  check('record',T.replay..'   /   '..T.record..'   ·   '..T.timing..' + '..T.pedals)
end
function D.binds()
  profileSelector()
  input.row(T.board,keys.board)
  if D.toggle('hold',T.hold,cfg.hold) then cfg.hold=not cfg.hold showBoard(false) end
  ui.separator()
  input.row(T.board..' / '..T.page,keys.page)
  input.row('HUD',keys.hud)
  if not cfg.board then D.text(T.board..' — '..T.off,nil,yellow) end
  if not cfg.enabled then D.text('HUD — '..T.off,nil,yellow) end
end
function D.replay()
  D.text(T.replay)
  local target
  for i,name in ipairs({T.relative,T.overall,T.hide..' MFD'}) do
    if i>1 then ui.sameLine() end
    if D.btn('replay'..i,name,(D.width-22)/3,27) then target=i%3 end
  end
  if target then
    input.cancel()
    if target~=0 then
      setEditing(false)
      cfg.enabled,cfg.mfd=true,true
      cfg[target==1 and 'rel' or 'overall']=true
    end
    replayPage(target)
  end
  local gui=ac.getUI()
  if gui.appsHidden or gui.uiHidden then
    D.text('HUD — '..T.off..'     /     Ctrl+H',nil,yellow)
  elseif not (cfg.enabled and cfg.mfd and (cfg.rel or cfg.overall)) then
    D.text('MFD — '..T.off,nil,yellow)
  end
  ui.separator()
end
function D.mfd()
  if replaying(ac.getSim()) then D.replay() end
  check('mfd','MFD')
  D.pair('rel',T.relative,'overall',T.overall)
  D.pair('electronics',T.electronics,'pit',T.pit)
  ui.separator()
  profileSelector()
  for _,id in ipairs({'cycle','previous','close','up','down','less','more','apply'}) do
    input.row(D.action(id),keys[id])
  end
  ui.separator()
  D.text(T.rear)
  for i,name in ipairs({T.off,T.up,T.down}) do
    if i>1 then ui.sameLine() end
    if D.btn('back'..i,(sharedChoice()==i-1 and '• ' or '')..name,(D.width-22)/3) then
      endLook()
      cfg[cfg.gt and 'backGT' or 'backRound']=i-1
    end
  end
  D.text(T.sides)
  for i,name in ipairs({T.off,T.normal,T.reverse}) do
    if i>1 then ui.sameLine() end
    if D.btn('sides'..i,(sideChoice()==i-1 and '• ' or '')..name,(D.width-22)/3) then
      endLook()
      cfg[cfg.gt and 'sidesGT' or 'sidesRound']=i-1
    end
  end
  if sideChoice()~=0 then
    D.text(sideChoice()==2 and ('← '..T.more..'     /     '..T.less..' →') or ('← '..T.less..'     /     '..T.more..' →'),nil,dim)
  end
  D.text(T.rear..' / '..T.sides..'     ·     '..T.on..'   →   MFD '..T.off..', '..T.relative..', '..T.overall,nil,dim)
  D.text(T.rear..' / '..T.sides..'     ·     '..T.off..'   →   '..T.electronics..', '..T.pit,nil,dim)
  D.text('AC + Neck FX   /   '..T.clear..'   →   '..T.rear..' / '..T.sides,nil,yellow)
  ui.separator()
  local note=require('MyHudLookNote')
  note=note[cfg.language] or note.en
  D.text(note.heading,nil,yellow)
  for _,line in ipairs({note[1],note[2],'Settings > Assetto Corsa > Controls > Look Left / Look Right / Look Back.',note[3],note[4]}) do
    D.text(line,nil,dim)
  end
end
function D.layout()
  if D.btn('edit',editing and T.done or T.move,D.width,30) then setEditing(not editing) end
  if ui.forceSimplifiedComposition then
    check('noFrost',T.blur..' CSP   →   '..T.off)
  else
    D.text(T.blur..' CSP   —',nil,yellow)
  end
  slider('opacity',T.dim..' HUD',0,100,'%.0f%%')
  slider('zoom',T.scale..' HUD',60,160)
  ui.separator()
  for i,p in ipairs(panels) do
    if D.btn('panel'..p[1],(i==selected and '•  ' or '')..D.panel(p[1]),D.width,23) then selected=i end
  end
  local p=panels[selected]
  local id=p[1]
  ui.separator()
  slider(id..'X','X   ↔',0,100)
  slider(id..'Y','Y   ↕',0,100)
  slider(id..'Scale',T.scale,55,180)
  slider(id..'Dim',T.dim,0,100,'%.0f%%',id)
  if id=='radar' then
    D.text(T.radar..'   /   '..T.opacity..'   '..fmt('%.0f%%',cfg.radarTransparency),nil,dim)
  elseif cfg[id..'Dim']<0 then
    D.text(T.dim..'   =   HUD',nil,dim)
  elseif D.btn('sharedDim',T.reset..'   →   '..T.dim..' HUD',D.width,23) then
    cfg[id..'Dim']=-1
  end
  if D.btn('resetPanel',T.reset..' · '..D.panel(id),(D.width-12)/2,27) then resetPanel(p) end
  ui.sameLine()
  if D.btn('resetLayout',T.reset..' · '..T.layout,(D.width-12)/2,27) then
    for _,panelDef in ipairs(panels) do resetPanel(panelDef) end
    cfg.zoom,cfg.opacity=100,65
  end
end
function script.settings()
  local styled=ui.StyleColor and ui.pushStyleColor and ui.popStyleColor
  if styled then
    for _,pair in ipairs(G.controls) do ui.pushStyleColor(ui.StyleColor[pair[1]],pair[2]) end
  end
  ui.pushDWriteFont(D.font)
  D.width=limit(ui.availableSpaceX()-4,340,620)
  check('enabled','HUD',D.width*.32)
  ui.sameLine(D.width*.45)
  D.text('MyHud     1.0',D.width*.5,G.light)
  D.languages()
  ui.separator()
  for i,name in ipairs({T.widgets,T.binds,T.layout,'MFD',T.fuel,T.map}) do
    if i>1 then ui.sameLine() end
    local current=styled and i==tab
    if current then ui.pushStyleColor(ui.StyleColor.Button,G.rank) end
    if D.btn('tab'..i,name,(D.width-54)*(i==4 and .11 or .178),28) then input.cancel() tab=i end
    if current then ui.popStyleColor(1) end
  end
  ui.dummy(vec2(1,4))
  if tab==1 then D.widgets()
  elseif tab==2 then D.binds()
  elseif tab==3 then D.layout()
  elseif tab==4 then D.mfd()
  elseif tab==5 then planner.draw()
  elseif tab==6 then D.mapSettings() end
  ui.popDWriteFont()
  if styled then ui.popStyleColor(#G.controls) end
end

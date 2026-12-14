-- MyHud 1.0
-- Per-session car classes and colours. Read metadata once per model.
return function(cfg)
  local map={byCar={},classes={},cars={},timer=0,multi=false}
  local function decode(str)
    local result={}
    for k,v in str:gmatch('([^;=]+)=([^;=]+);') do result[k]=v end
    return result
  end
  local function encode(tbl)
    local parts={}
    for id,v in pairs(tbl) do parts[#parts+1]=id..'='..v..';' end
    table.sort(parts)
    return table.concat(parts)
  end
  local saved,overrides=decode(cfg.mapColors),decode(cfg.mapModels)
  local palette={'21D6F8','FF952C','AB76FF','6BF377','F94C90','E8EDFF','03DBA1','B99D80','668DFF','FF715F','B9E641','E691FF'}
  local function shade(hex)
    return rgbm(tonumber(hex:sub(1,2),16)/255,tonumber(hex:sub(3,4),16)/255,tonumber(hex:sub(5,6),16)/255,1)
  end
  local function byte(x)
    return math.max(0,math.min(255,math.floor(x*255+.5)))
  end
  local function toHex(col)
    return string.format('%02X%02X%02X',byte(col.r),byte(col.g),byte(col.b))
  end
  local skip={RACE=true,RACING=true,ROAD=true,STREET=true,SPORT=true,SPORTS=true,
    DRIFT=true,TRACK=true,CIRCUIT=true,MOD=true,GT=true,OTHER=true,DEFAULT=true,UNKNOWN=true}
  local aliases={P1='LMP1',P2='LMP2',P3='LMP3',HY='HYPERCAR',LMH='HYPERCAR',
    LMDH='HYPERCAR',GTP='HYPERCAR',LMGT3='GT3',MX5='MX5 CUP',['MX-5 CUP']='MX5 CUP'}
  local codes={HYPERCAR='HY',LMP1='P1',LMP2='P2',LMP3='P3',['MX5 CUP']='MX5',
    ['PORSCHE CUP']='CUP',['GROUP A']='GrA',['GROUP B']='GrB',['GROUP C']='GrC',
    ['GROUP 4']='Gr4',['GROUP 5']='Gr5',['V8 SUPERCARS']='V8',INDYCAR='INDY',
    NASCAR='NASC',RADICAL='RAD',FRECA='FRE',RALLY1='R1',RALLY2='R2',RALLY3='R3'}
  local function clean(text)
    if type(text)~='string' then return end
    local v=text:gsub('[%c;=#]',''):gsub('%s+',' '):match('^%s*(.-)%s*$'):upper()
    if v=='' or #v>56 or skip[v] then return end
    return aliases[v] or v
  end
  for model,cl in pairs(overrides) do overrides[model]=aliases[cl] or cl end
  for alias,cl in pairs(aliases) do
    if saved[alias] and not saved[cl] then saved[cl]=saved[alias] end
  end
  local function identify(text)
    if type(text)~='string' then return end
    local s=' '..text:upper():gsub('[^%w]+',' ')..' '
    s=s:gsub('GT (%d)','GT%1'):gsub('LMP (%d)','LMP%1'):gsub('LM P(%d)','LMP%1')
    local short=aliases[s:sub(2,-2)]
    if short then return short end
    if s:find(' LMDH ') or s:find(' LMH ') or s:find(' HYPERCAR ') or s:find(' GTP ') then return 'HYPERCAR' end
    if s:find(' LMP[123] ') then return s:match(' (LMP[123]) ') end
    if s:find(' LMGT3 ') then return 'GT3' end
    if s:find(' MX5 CUP ') or s:find(' MX 5 CUP ') or s:find(' MX5 ND CUP ') or s:find(' MX 5 ND CUP ') then return 'MX5 CUP' end
    if s:find(' GT3 CUP ') or s:find(' CARRERA CUP ') or s:find(' PORSCHE CUP ') then return 'PORSCHE CUP' end
    if s:find(' GTE ') or s:find(' LMGTE ') or s:find(' GTLM ') then return 'GTE' end
    if s:find(' GTD ') or s:find(' GT3R ') then return 'GT3' end
    if not s:find(' GT3 RS ') and not s:find(' GT2 RS ') then
      local gt=s:match(' (GT[1234]) ')
      if gt then return gt end
    end
    for _,v in ipairs({'GT500','GT300','GTX','TCR','TCX','TCA','TCS','DTM','BTCC','WTCC',
        'WRC','RALLY1','RALLY2','RALLY3','GROUP C','GROUP B','GROUP A','GROUP 5','GROUP 4',
        'F1','F2','F3','F4','FRECA','INDYCAR','NASCAR','V8 SUPERCARS','RADICAL','LMP','CUP'}) do
      if s:find(' '..v..' ',1,true) then return v end
    end
    local f=s:match(' FORMULA ([1234]) ')
    if f then return 'F'..f end
  end
  local function metadataClass(model)
    if not io or not io.load or not JSON or not JSON.parse or model:find('[/\\:]') or model:find('..',1,true) then return end
    local path=ac.getFolder(ac.FolderID.ContentCars)..'/'..model..'/ui/ui_car.json'
    local file=io.load(path)
    if not file or file=='' then return end
    local obj=JSON.parse(file)
    if type(obj)~='table' then return end
    return clean(obj.raceClass) or clean(obj.class)
  end
  local function detect(i,id,name)
    local tagClass
    if ac.getCarTags then
      local ok,tags=pcall(ac.getCarTags,i)
      if ok and tags then
        local first=tags[0] and 0 or 1
        for j=first,#tags do
          local t=tags[j]
          if type(t)=='string' then
            local val=clean(t:upper():match('^%s*#?%s*CLASS%s*[:=_%-]%s*(.+)$') or t:upper():match('^%s*#?%s*CLASS%s+(.+)$'))
            if val then return val end
            tagClass=tagClass or identify(t)
          end
        end
      end
    end
    if tagClass and tagClass~='GT3' and tagClass~='CUP' then return tagClass end
    local ok,cl=pcall(metadataClass,id)
    if ok and cl then return identify(cl) or cl end
    local byName=identify(name) or identify(id)
    if byName=='PORSCHE CUP' or byName=='MX5 CUP' then return byName end
    return tagClass or byName
  end
  local models,colors,active={},{},{}
  local function shortCode(cl)
    if codes[cl] then return codes[cl] end
    -- Keep custom codes within the logo slot, without cutting a UTF-8 character.
    local compact=cl:gsub('%s+','')
    local n=0
    for pos in compact:gmatch('()[^\128-\191]') do
      n=n+1
      if n==5 then compact=compact:sub(1,pos-1) break end
    end
    codes[cl]=compact
    return compact
  end
  local function assignColors(classes)
    local used,changed={},false
    -- Reserve colours from earlier sessions too, including single-class grids.
    for _,hex in pairs(saved) do used[hex]=true end
    for _,cl in ipairs(classes) do
      local hex=saved[cl]
      if hex and hex:match('^%x%x%x%x%x%x$') then used[hex]=true else saved[cl]=nil end
    end
    for n,cl in ipairs(classes) do
      if not saved[cl] then
        local hex
        for _,value in ipairs(palette) do if not used[value] then hex=value break end end
        local salt=n
        while not hex or used[hex] do
          local r,g,b=65+(salt*119)%183,67+(salt*59)%161,63+(salt*97)%188
          hex=string.format('%02X%02X%02X',r,g,b)
          salt=salt+1
        end
        saved[cl],used[hex],changed=hex,true,true
      end
      if not colors[cl] then colors[cl]=shade(saved[cl]) end
    end
    if changed then cfg.mapColors=encode(saved) end
  end
  function map.refresh(sim,dt,force)
    map.timer=map.timer-dt
    if not force and map.count==sim.carsCount and map.session==sim.currentSessionIndex
        and map.replay==sim.isReplayActive and map.timer>0 then return end
    map.count,map.session,map.timer,map.replay=sim.carsCount,sim.currentSessionIndex,1,sim.isReplayActive
    local classes,cars,seen,current,groups={},{},{},{},{}
    for i=0,sim.carsCount-1 do
      local c=ac.getCar(i)
      if c and not c.isHidingLabels and (i==0 or c.isConnected or c.isActive and
          (sim.isReplayActive or sim.isReplayOnlyMode or c.isAIControlled and not sim.isOnlineRace)) then
        local id=ac.getCarID(i)
        if id and id~='' then
          local m=models[id]
          if not m then
            local name=ac.getCarName(i) or id
            m={id=id,name=name,detected=detect(i,id,name)}
            models[id]=m
          end
          local cl=overrides[id] or m.detected
          if not seen[id] then
            m.class=cl
            cars[#cars+1]=m
            seen[id]=true
          end
          if cl and not groups[cl] then
            classes[#classes+1]=cl
            groups[cl]=true
          end
          current[i]=cl
        end
      end
    end
    table.sort(classes)
    table.sort(cars,function(a,b) return a.name==b.name and a.id<b.id or a.name<b.name end)
    assignColors(classes)
    map.byCar,map.classes,map.cars=current,classes,cars
    map.multi=#classes>1
  end
  -- A strict grouping key shared by Overall and its sector interval cache.
  -- Unknown classes never match unrelated models or the entire grid.
  function map.classKey(index)
    local cl=map.byCar[index]
    local id=ac.getCarID(index)
    if not cl and id and id~='' then
      local m=models[id]
      if not m then
        local name=ac.getCarName(index) or id
        m={id=id,name=name,detected=detect(index,id,name)}
        models[id]=m
      end
      cl=overrides[id] or m.detected
    end
    if cl then return 'class:'..cl end
    if id and id~='' then return 'model:'..id end
    return 'car:'..tostring(index)
  end
  local neutral=shade('B5C2D2')
  local caution=rgbm(1,.86,.02,1)
  function map.dot(sim,index,focus)
    if sim.raceFlagType==ac.FlagType.Caution and sim.raceFlagCause==index then return caution end
    local cl=map.byCar[index]
    if cfg.multiColors and map.multi and cl and cl~=map.byCar[focus or 0] then
      return colors[cl] or neutral
    end
    return neutral
  end
  function map.badge(index)
    if not map.multi then return end
    local cl=map.byCar[index]
    if not cl then return '—' end
    return shortCode(cl),cfg.multiColors and colors[cl] or nil
  end
  -- The editor works inline even on CSP versions where a colour button
  -- only draws a swatch. All edits share one persisted RGB value per class.
  local editingColor
  local choices={}
  for i,hex in ipairs(palette) do choices[i]=shade(hex) end
  local function swatch(id,c,w,h)
    local hit=ui.button('##'..id,vec2(w,h))
    local a,b=ui.itemRectMin(),ui.itemRectMax()
    ui.drawRectFilled(vec2(a.x+2,a.y+2),vec2(b.x-2,b.y-2),c,3)
    return hit
  end
  local function setColor(cl,c)
    local hex=toHex(c)
    if hex==saved[cl] then return end
    saved[cl],colors[cl]=hex,shade(hex)
    cfg.mapColors=encode(saved)
  end
  local function channel(cl,k,v,w)
    ui.setNextItemWidth(w)
    local value=ui.slider('##rgb'..k..cl,byte(v),0,255,k..'  %.0f')
    return math.max(0,math.min(255,math.floor(value+.5)))/255
  end
  local function editor(cl,w)
    local step=w/#choices
    for i,c in ipairs(choices) do
      if i>1 then ui.sameLine((i-1)*step) end
      if swatch('classPreset'..i..'_'..cl,c,step-4,23) then setColor(cl,c) end
    end
    local c=colors[cl]
    local r=channel(cl,'R',c.r,w/3-6)
    ui.sameLine(w/3)
    local g=channel(cl,'G',c.g,w/3-6)
    ui.sameLine(2*w/3)
    local b=channel(cl,'B',c.b,w/3-6)
    if byte(r)~=byte(c.r) or byte(g)~=byte(c.g) or byte(b)~=byte(c.b) then
      setColor(cl,rgbm(r,g,b,1))
    end
  end
  -- Optional correction for mods whose AC metadata doesn't provide a racing class.
  function map.settings(D,T,sim)
    map.refresh(sim,0,false)
    local w=D.width
    if cfg.multiColors then
      for _,cl in ipairs(map.classes) do
        local hit=swatch('classColor'..cl,colors[cl],44,24)
        ui.sameLine(68)
        D.text(cl,w*.58-72)
        ui.sameLine(w*.58)
        if D.btn('editColor'..cl,editingColor==cl and T.done or T.apply,w*.21-6,24) or hit then
          if editingColor==cl then editingColor=nil else editingColor=cl end
        end
        ui.sameLine(w*.79)
        if D.btn('defaultColor'..cl,T.reset,w*.21-2,24) then
          saved[cl],colors[cl]=nil,nil
          assignColors(map.classes)
        end
        if editingColor==cl then editor(cl,w) end
      end
      ui.separator()
    end
    D.text(T.car..'    /    '..T.classes)
    for i,m in ipairs(map.cars) do
      D.text(m.name,w*.4)
      ui.sameLine(w*.43)
      if active.id~=m.id then
        local cl=m.class or T.unknown
        local title=(overrides[m.id] and '' or T.auto..'  /  ')..cl
        if D.btn('modelClass'..m.id,title,w*.55,23) then active={id=m.id,text=m.class or ''} end
      else
        ui.setNextItemWidth(w*.22)
        active.text=ui.inputText('##classEntry'..m.id,active.text)
        ui.sameLine()
        local apply=D.btn('setClass'..m.id,T.apply,w*.14,23)
        ui.sameLine()
        local reset=D.btn('autoClass'..m.id,T.auto,w*.14,23)
        if apply or reset then
          overrides[m.id]=apply and clean(active.text) or nil
          cfg.mapModels=encode(overrides)
          active={}
          map.refresh(sim,0,true)
        end
      end
    end
  end
  return map
end

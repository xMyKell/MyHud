-- MyHud • Assetto Corsa + CSP
-- Release version must match manifest.ini.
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
  {'radar',false, 50,19, 184,156},
  {'turn',false, 50,8, 240,42},
  {'fuelPlan',false, 97,20, 340,152},
  {'traces',false,50,99,500,124}
}
local layout = { replayAutoV14=true,replayTurnSource="AUTO",replayLaps=true,replaySession=true,replayClock=true,replayTurns=true,replayDash=true,replayPedals=true,replayDashPedals=false,replayRelative=true,replayMap=false,replayMapFixed=true,replayMapHeading=false,replayMapRadius=175,replayMapRotation=180,language="en", translateMFD=true, enabled=true, pcClock=true, noFrost=true, zoom=100, hold=false, tabExclusive=false, boardOpen=false, pedals=true, fuel=true, aids=true,
  accStyle=false, accTimingStyle=3, classicAccClock=false, idleFuel=false, sprintTiming=false, delta=true, times=true, position=true, timer=true, temps=false, pressure=true, psiDelta=true, clock=true,
  fixedMap=false, headingUp=true, multiColors=true, mapColors="", mapModels="", record=true, radarRed=.8, radarTransparency=96, radarGridOpacity=20, radius=175, rotation=180, opacity=65, tyreFree=false, flipClutch=false,
  gt=false,backGT=0,backRound=0,sidesGT=0,sidesRound=0,
  rel=true, overall=true, electronics=true, pit=true, cockpit=true}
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
layout.dashFFB=false
layout.highContrast=false
layout.largeMenu=false
layout.turn=false
layout.hudAccent='2F92FF'
layout.sectorStrip=true
layout.traces,layout.replayTraces=false,false
layout.telPedals,layout.telSpeed,layout.telGear,layout.telWheel=true,true,true,true
layout.telOrder,layout.telFFBBar='12354',false
layout.telHandbrake,layout.telFFBBottom=false,false
layout.telGas,layout.telBrake,layout.telClutch,layout.telFFB=true,true,true,true
layout.radarFront,layout.radarRear=false,false
layout.radarCarSize=100
layout.radarShiftX,layout.radarShiftY,layout.radarZoom=0,0,100
layout.radarGlobal132=false
local actions={
  {'board',false,84},{'page',false,78},{'hud',false,85},
  {'cycle',false,77},{'previous',false,nil},{'close',false,79},
  {'up',false,73},{'down',false,75},
  {'less',false,74},{'more',false,76},{'apply',false,86},
  {'lookLeft',false,nil},{'lookRight',false,nil},{'lookBack',false,nil}
}
for n=1,2 do
  for _,a in ipairs(actions) do
    local id='bind'..n..'_'..a[1]
    layout[id..'_key']=''
    layout[id..'_wheel']=''
    layout[id..'_pad']=''
  end
end
local replayPanels={{'replayDashLayout',false,99.3,99,368,225},{'replayRelativeLayout',false,1.6,35,392,746},{'replayInfoLayout',false,50,1.2,240,88},{'replayPedalsLayout',false,79,99,126,180},{'replayMapLayout',false,99,15,278,246},{'replaySessionLayout',false,75,0,372,42},{'replayTracesLayout',false,50,99,500,124},{'replayTyresLayout',false,99,58,148,198}}
layout.recordTyres=true
layout.replayTyres,layout.replayTemps,layout.replayPressure,layout.replayPsiDelta=true,true,true,true
for _,p in ipairs(replayPanels) do
  local id=p[1]; defs[id]=p
  layout[id..'X'],layout[id..'Y'],layout[id..'Scale'],layout[id..'Dim']=p[3],p[4],100,-1
end
layout.replayZoom=100
layout.hudShiftX,layout.hudShiftY=0,0
layout.repShiftX,layout.repShiftY=0,0
layout.replayOpacity=-1
layout.releaseFactory10=false
local cfg=ac.storage(layout)
-- Reset legacy development settings once; retain subsequent user changes.
if not cfg.releaseFactory10 then
  for k,v in pairs(layout) do
    if k~='releaseFactory10' then cfg[k]=v end
  end
  cfg.releaseFactory10=true
end
-- Per-model HUD settings. Existing storage remains the immutable starting
-- layout for new models; global controls and language still use that storage.
local P={choice=1,name=""}
do
  local base=cfg
  local store=ac.storage({carProfilesV102='',hudDefault18='',mfdPage121='',mfdX121=-1,mfdY121=-1})
  local profiles,active={},nil
  local global={highContrast=true,largeMenu=true,language=true,translateMFD=true,gt=true,backGT=true,backRound=true,
    sidesGT=true,sidesRound=true,hold=true,tabExclusive=true,boardOpen=true,releaseFactory10=true,enabled=true,
    mapColors=true,mapModels=true,record=true,recordTyres=true}
  for k in pairs(layout) do
    if k:sub(1,5)=='radar' then global[k]=true end
  end
  local legacyRadar=not base.radarGlobal132 and {} or nil
  local function perCar(k)
    return layout[k]~=nil and not global[k] and not k:match('^bind%d_')
  end
  local function hex(s) return (s:gsub('.',function(c) return string.format('%02x',c:byte()) end)) end
  local function unhex(s) return (s:gsub('%x%x',function(c) return string.char(tonumber(c,16)) end)) end
  for model,key,value in store.carProfilesV102:gmatch('([^|\n]+)|([^|\n]+)|([^\n]*)') do
    local migrate=legacyRadar and layout[key]~=nil and key:sub(1,5)=='radar'
    if migrate or perCar(key) or key=="userTurbo" or key=="userFFB" or key=="userFov" then
      local v=unhex(value)
      local t=layout[key]==nil and "number" or type(layout[key])
      if t=='boolean' then v=v=='true' elseif t=='number' then v=tonumber(v) end
      if v~=nil then
        local dst=migrate and legacyRadar or profiles
        dst[model]=dst[model] or {}
        dst[model][key]=v
      end
    end
  end
  local function save()
    local lines={}
    for model,profile in pairs(profiles) do
      for k,v in pairs(profile) do lines[#lines+1]=model..'|'..k..'|'..hex(tostring(v)) end
    end
    store.carProfilesV102=table.concat(lines,'\n')
  end
  -- Model keys contain only hex digits. Presets occupy a separate namespace.
  -- This state follows the driver across cars. Presets never reopen a page.
  function P.lastPage()
    local page,row,first=(store.mfdPage121 or ''):match('^(%d):(%x*):(%d+)$')
    if page then return {page=tonumber(page),row=unhex(row),first=tonumber(first)} end
  end
  function P.remember(page,row,first)
    local value=page..':'..hex(row)..':'..first
    if store.mfdPage121~=value then store.mfdPage121=value end
  end
  function P.dimAll(rep,value)
    if not active then return end
    if rep then active.replayOpacity=value
    else
      if cfg.replayOpacity<0 then active.replayOpacity=cfg.opacity end
      active.opacity=value
      base.radarTransparency=100-value
    end
    for _,p in ipairs(rep and replayPanels or panels) do
      if p[1]~='radar' then active[p[1]..'Dim']=-1 end
    end
    save()
  end
  function P.list()
    local names={}
    for id in pairs(profiles) do
      if id:sub(1,1)=='@' then names[#names+1]=unhex(id:sub(2)) end
    end
    table.sort(names)
    return names
  end
  local function snapshot(source)
    local result={}
    for key in pairs(layout) do
      if perCar(key) then
        local v=source[key]
        if v==nil then v=base[key] end
        result[key]=v
      end
    end
    return result
  end
  function P.default()
    if profiles[store.hudDefault18] then return unhex(store.hudDefault18:sub(2)) end
  end
  function P.act(action,name)
    if not active or not name or name=='' then return false end
    local id='@'..hex(name)
    if action=='save' then profiles[id]=snapshot(cfg)
    elseif not profiles[id] then return false
    elseif action=='apply' then
      for k,v in pairs(snapshot(profiles[id])) do active[k]=v end
      store.mfdX121,store.mfdY121=active.mfdX,active.mfdY
    elseif action=='delete' then
      profiles[id]=nil
      if store.hudDefault18==id then store.hudDefault18='' end
    elseif action=='default' then
      store.hudDefault18=store.hudDefault18==id and '' or id
      return true
    else return false end
    save()
    return true
  end
  function P.adjust(key,setter,value)
    if not active then return false end
    if setter(value)==false then return false end
    active[key]=value
    save()
    return true
  end
  -- FOV is global in AC. Keep it outside shared HUD presets, and restore
  -- the original global value on unload if this app still owns it.
  function P.fov(sim)
    local f=sim.firstPersonCameraFOV
    if not sim.isVRMode and type(f)=='number' and f>0 and f<180 and ac.setFirstPersonCameraFOV then return f end
  end
  function P.setFov(n)
    local f=P.fov(ac.getSim())
    if not f or n<10 or n>120 then return false end
    if ac.setFirstPersonCameraFOV(n)==false then return false end
    P.beforeFov,P.lastFov=P.beforeFov or f,n
    return true
  end
  ac.onRelease(function()
    if not P.beforeFov then return end
    local f=P.fov(ac.getSim())
    if f and abs(f-P.lastFov)<.05 then ac.setFirstPersonCameraFOV(P.beforeFov) end
  end)
  function P.restore()
    if not active then return end
    local c=ac.getCar(0)
    if not c or not c.physicsAvailable then return end
    P.restored=true
    if active.userFov then pcall(P.setFov,active.userFov) end
    local gain,boost=active.userFFB,active.userTurbo
    if gain and gain>=0 and gain<=2 and ac.setFFBMultiplier then
      pcall(ac.setFFBMultiplier,gain)
    end
    if boost and boost>=0 and boost<=1 and c.adjustableTurbo and ac.setTurboWastegate then
      pcall(ac.setTurboWastegate,boost)
    end
  end
  P.select=function()
    if active then return end -- AC loads a new Lua session when changing player car.
    local ok,model=pcall(ac.getCarID,0)
    if not ok or type(model)~='string' or model=='' then return end
    model=hex(model)
    local profile=profiles[model]
    if legacyRadar then
      local source=profile and model or store.hudDefault18
      for key,value in pairs(legacyRadar[source] or {}) do base[key]=value end
      local prior=profile or profiles[source] or base
      base.radarZoom=prior.zoom or base.zoom
      base.radarShiftX=prior.hudShiftX or base.hudShiftX
      base.radarShiftY=prior.hudShiftY or base.hudShiftY
      base.radarGlobal132=true
      legacyRadar=nil
    end
    if not profile then
      profile=snapshot(profiles[store.hudDefault18] or base)
      profiles[model]=profile
      save()
    end
    active=profile
    -- Migrate the first loaded layout once, including existing installations.
    if (store.mfdX121 or -1)<0 then store.mfdX121=profile.mfdX or base.mfdX end
    if (store.mfdY121 or -1)<0 then store.mfdY121=profile.mfdY or base.mfdY end
  end
  cfg=setmetatable({}, {
    __index=function(_,k)
      if active and k=='mfdX' then return store.mfdX121 end
      if active and k=='mfdY' then return store.mfdY121 end
      if active and perCar(k) and active[k]~=nil then return active[k] end
      return base[k]
    end,
    __newindex=function(_,k,v)
      if k=='mfdX' then store.mfdX121=v return end
      if k=='mfdY' then store.mfdY121=v return end
      if active and perCar(k) then
        if active[k]~=v then
          -- Apply manual All-widget edits, never profile/preset loads, to the shared radar.
          if k=='hudShiftX' or k=='hudShiftY' or k=='zoom' then
            local dest=k=='zoom' and 'radarZoom' or 'radarShift'..k:sub(-1)
            local delta=v-(active[k] or base[k])
            base[dest]=k=='zoom' and limit(base[dest]+delta,60,160) or limit(base[dest]+delta,-50,50)
          end
          active[k]=v; save()
        end
      else base[k]=v end
    end
  })
end
local L=(function()
-- MyHud | UTF-8. Each line follows the same order as the keys below.
local fields={
  "code","name","menu","widgets","binds","layout","fuel","timing","position","laps","timer","pc","session","track","dash","pedals","bias","invert","tyres","brakes","pressure","temp","target","throttle","brake","clutch","best","last","pred","lapShort","fuelLap","pitLane","practice","qual","hotlap","attack","drift","drag","sessionLabel","posShort","driver","car","number","lapTime","delta","fullMap","classes","colors","auto","unknown","soft","medium","hard","wet","inter","dry","radar",
  "board","dim","map","fixed","range","rotate","opacity","alert","replay","record","page","next","previous","hide","up","down","less","more","apply","hold","round","wheel","key","action",
  "press","clear","cancel","assigned","used","error","rear","sides","normal","reverse","move","done","blur","scale","reset","race","manual","burn","needed","tank","reserve","lap","live",
  "relative","overall","electronics","pit","engineMap","engineBrake","lights","wipers","indicator","limiter","strategy","refuel","compound","same","wing","repair","body","suspension","engine","grip","air","wind","settings","on","off",
  "heading","gridOpacity","turn","lookLeft","lookRight","totalTime","interval","camera","profile","calculator","vertical","source","official","scroll","multiclassNote","cameraBlocked","sharedCamera","fuelExplain1","fuelExplain2","fuelExplain3","updateAvailable","checkUpdates","checkingUpdates","upToDate","updateFailed","openReleases","openOverTake","idleFuel","preferences","languageName","highContrast","fuelVisibility","gamepad",
  "presets","saveLayout","saveNew","shortName","duplicateName","erase","replace","applyCar","restoreHUD","defaultHUD","newCars","turboBoost","ffbGain","saved","applied","allWidgets","cameraPurpose","cameraPriority","radarFront","radarRear","traces","seatSide","seatHeight","seatDepth","seatPitch","speed","gear","tabExclusive","radarCarSize",
}
local data={
  az="az|Azərbaycanca|Menyu|Elementlər|Düymələr|Düzülüş|Yanacaq|Vaxtlar|Mövqe|Dövrələr|Saniyəölçən|Kompüter saatı|Sessiya vaxtı|Tras|Cihazlar|Pedallar|Əyləc balansı|İlişməni tərsinə çevir|Şinlər|Əyləclər|Təzyiq|Temperatur|Hədəf|Qaz|Əyləc|İlişmə|Ən yaxşı|Son|Proqnoz|DÖV.|Yanacaq/dövrə|PİT|Məşq|Təsnifat|Sürətli dövrə|Vaxta qarşı|Drift|Sürətlənmə|Sessiya|Yer|Sürücü|Avtomobil|№|Dövrə vaxtı|Fərq|Bütün tras|Siniflər|Rənglər|Avtomatik|Naməlum|Yumşaq|Orta|Sərt|Yağış|Keçid|Quru|Radar|Sıralama|Qaraltma|Xəritə|Sabit|Məsafə|Döndərmə|Şəffaflıq|Xəbərdarlıq|Təkrar|Yaz|Səhifə|Növbəti səhifə|Əvvəlki səhifə|Gizlət|Yuxarı|Aşağı|Azalt|Artır|Tətbiq et|Göstərmək üçün basılı saxla|Dairəvi|Sükan|Düymə|Əməl|Düyməni basın|Sil|Ləğv et|Təyin edildi|Artıq istifadə olunur|Xəta|Arxaya baxış|Yan görünüş|Normal|Əksinə|Siçanla sürüşdür|Hazır|Bulanıqlıq|Miqyas|Sıfırla|Yarış|Əl ilə|Sərfiyyat|Tələb olunur|Çən|Ehtiyat|Dövrə|Yalnız canlı sessiyada|Fərqlər|Ümumi sıralama|Elektronika|Pit-stop|Mühərrik xəritəsi|Mühərrik əyləci|İşıqlar|Şüşəsilənlər|Dönmə işığı|Pit məhdudlaşdırıcısı|Pit strategiyası|Əlavə yanacaq|Qarışıq|Dəyişmədən|Qanad|Təmir|Kuzov|Asqı|Mühərrik|Yol tutumu|Hava|Külək|Avtomobil ayarları|Açıq|Bağlı|Hərəkət istiqaməti yuxarı|Torun qeyri-şəffaflığı|Döngə|Sol|Sağ|Ümumi vaxt|Ara fərqi|Kamera|Profil|Kalkulyator|Şaquli|Mənbə|Rəsmi|Sürüşdür|Sinif rəngləri yalnız çoxsinifli sessiyalarda işləyir.|Elektronika və pit strategiyasında kamera bloklanır.|Qeyd: MFD və ətrafa baxış üçün eyni düymələrdən istifadə|Yarış (min) × 60 ÷ Təsnifat / Ən yaxşı (s) = Dövrələr|Dövrələr: Yuxarı yuvarlaqlaşdır (+1: Avtomatik / Əl ilə)|Dövrələr × Sərfiyyat (L/Dövrə) = Yanacaq (L) · Yuxarı yuvarlaqlaşdır|Yeniləmə mövcuddur|Yeniləmələri yoxla|Yoxlanılır…|Son versiyadır|Yeniləmə yoxlanmadı|GitHub buraxılışları|OverTake yeniləmələri|Startdan əvvəl boş işləmə|Parametrlər|Dil|Yüksək kontrast|Trasda kalkulyator yalnız sıralama turunda görünür.|Geympad|Profillər|Cari düzülüşü saxla|Yeni kimi saxla|Qısa ad daxil edin.|Ad artıq istifadə olunur.|Sil|Üzərinə yaz|Bu maşına tətbiq et|MyHud düzülüşünü bərpa et|Yeni maşınlar üçün standart et|Yeni maşınlar|Turbo təzyiqi|FFB gücü|Saxlanıldı|Tətbiq edildi|Hamısı|(İstəyə bağlı) Ətrafa baxmaq və MFD-ni idarə etmək üçün eyni düymələrdən istifadə edin.|Həmin istiqamət üçün ayrıca kamera düyməsinə üstünlük verilir.|Ön|Arxa|Telemetry|Yan mövqe|Hündürlük|İrəli / geri|Meyil|Sürət|Ötürmə|TAB · Yalnız MyHud|Avtomobil ölçüsü",
  bs="bs|Bosanski|Meni|Elementi|Prečice|Raspored|Gorivo|Vremena|Pozicija|Krugovi|Štoperica|Sat računara|Vrijeme sesije|Staza|Instrumenti|Pedale|Balans kočnica|Obrni kvačilo|Gume|Kočnice|Pritisak|Temperatura|Cilj|Gas|Kočnica|Kvačilo|Najbolji|Zadnji|Procjena|KR.|Gorivo/krug|BOKS|Trening|Kvalifikacije|Brzi krug|Na vrijeme|Drift|Ubrzanje|Sesija|Poz.|Vozač|Automobil|Br.|Vrijeme kruga|Razlika|Cijela staza|Klase|Boje|Auto|Nepoznata|Meke|Srednje|Tvrde|Kišne|Prijelazne|Suhe|Radar|Poredak|Zatamnjenje|Mapa|Fiksna|Domet|Rotacija|Prozirnost|Upozorenje|Snimak|Snimi|Stranica|Sljedeća stranica|Prethodna stranica|Sakrij|Gore|Dolje|Smanji|Povećaj|Primijeni|Drži za prikaz|Okrugli|Volan|Tipka|Radnja|Pritisni dugme|Obriši|Otkaži|Dodijeljeno|Zauzeto|Greška|Pogled nazad|Bočni pogledi|Normalno|Obrnuto|Povuci mišem|Gotovo|Zamućenje|Razmjera|Vrati postavke|Utrka|Ručno|Potrošnja|Potrebno|Rezervoar|Rezerva|Krug|Samo tokom vožnje|Razmaci|Ukupni poredak|Elektronika|Ulazak u boks|Mapa motora|Kočenje motorom|Svjetla|Brisači|Žmigavac|Ograničivač u boksu|Strategija boksa|Dodaj gorivo|Smjesa|Bez promjene|Krilo|Popravka|Karoserija|Ovjes|Motor|Prianjanje|Zrak|Vjetar|Postavke vozila|Uklj.|Isklj.|Smjer vožnje prema gore|Neprozirnost mreže|Zavoj|Lijevo|Desno|Ukupno vrijeme|Razmak|Kamera|Profil|Kalkulator|Okomito|Izvor|Službeno|Pomicanje|Boje klasa vrijede samo u sesijama s više klasa.|Pogled je blokiran u elektronici i strategiji boksa.|Napomena: ista tipka za MFD i pogled oko sebe|Utrka (min) × 60 ÷ Kvalifikacije / Najbolji (s) = Krugovi|Krugovi: Zaokruži naviše (+1: Auto / Ručno)|Krugovi × Potrošnja (L/Krug) = Gorivo (L) · Zaokruži naviše|Dostupno ažuriranje|Provjeri ažuriranja|Provjera…|Najnovija verzija|Provjera nije uspjela|GitHub izdanja|OverTake ažuriranja|Rad u leru prije starta|Postavke|Jezik|Visoki kontrast|Tokom vožnje kalkulator je vidljiv samo u kvalifikacijama.|Gamepad|Profili|Sačuvaj trenutni raspored|Sačuvaj kao novi|Unesite kratko ime.|Ime već postoji.|Obriši|Prepiši|Primijeni na ovaj auto|Vrati zadani raspored MyHud|Postavi kao zadano za nova vozila|Nova vozila|Pritisak turbine|Jačina FFB-a|Sačuvano|Primijenjeno|Sve|(Neobavezno) Istim tipkama možeš gledati oko sebe i upravljati MFD-om.|Posebna tipka kamere ima prednost za taj smjer.|Sprijeda|Straga|Telemetry|Bočni položaj|Visina|Naprijed / nazad|Nagib|Brzina|Stepen prijenosa|TAB · Samo MyHud|Veličina vozila",
  ca="ca|Català|Menú|Elements|Tecles|Disposició|Combustible|Temps|Posició|Voltes|Cronòmetre|Rellotge del PC|Temps de sessió|Pista|Indicadors|Pedals|Repartiment de frenada|Inverteix l’embragatge|Pneumàtics|Frens|Pressió|Temperatura|Objectiu|Accelerador|Fre|Embragatge|Millor|Última|Previsió|VLT.|Comb./volta|BOXES|Entrenaments|Classificació|Volta ràpida|Contrarellotge|Derrapatge|Acceleració|Sessió|Pos.|Pilot|Cotxe|Núm.|Temps de volta|Diferència|Circuit sencer|Classes|Colors|Auto|Desconeguda|Tous|Mitjans|Durs|Pluja|Intermedis|Sec|Radar|Classificació|Enfosquiment|Mapa|Fix|Abast|Rotació|Transparència|Avís|Repetició|Enregistra|Pàgina|Pàgina següent|Pàgina anterior|Amaga|Amunt|Avall|Redueix|Augmenta|Aplica|Mantén premut per mostrar|Rodó|Volant|Tecla|Acció|Prem un botó|Esborra|Cancel·la|Assignat|Ja en ús|Error|Mira enrere|Vistes laterals|Normal|Invertit|Arrossega amb el ratolí|Fet|Desenfocament|Escala|Restableix|Cursa|Manual|Consum|Necessari|Dipòsit|Reserva|Volta|Només en directe|Diferències|General|Electrònica|Aturada a boxes|Mapa del motor|Fre motor|Llums|Eixugaparabrises|Intermitent|Limitador de boxes|Estratègia de boxes|Combustible per afegir|Compost|Sense canvis|Aleró|Reparació|Carrosseria|Suspensió|Motor|Adherència|Aire|Vent|Ajustos del cotxe|Sí|No|Sentit de la marxa amunt|Opacitat de la graella|Corba|Esquerra|Dreta|Temps total|Interval|Càmera|Perfil|Calculadora|Vertical|Font|Oficial|Desplaçament|Els colors de classe només s’apliquen en sessions multiclasse.|La vista es bloqueja a Electrònica i Estratègia de boxes.|Nota: els mateixos botons per a l'MFD i per mirar al voltant|Cursa (min) × 60 ÷ Classificació / Millor (s) = Voltes|Voltes: Arrodoneix a l’alça (+1: Auto / Manual)|Voltes × Consum (L/Volta) = Combustible (L) · Arrodoneix a l’alça|Actualització disponible|Cerca actualitzacions|Comprovant…|Versió actual|No s’han pogut cercar actualitzacions|Versions de GitHub|Actualitzacions d’OverTake|Ralentí abans de la sortida|Configuració|Idioma|Contrast alt|A pista, la calculadora només es mostra durant la classificació.|Comandament|Preajustos|Desa la disposició actual|Desa com a nou|Escriu un nom curt.|Nom ja utilitzat.|Suprimeix|Sobreescriu|Aplica a aquest cotxe|Restaura la disposició de MyHud|Usa per defecte en cotxes nous|Cotxes nous|Pressió del turbo|Guany de FFB|Desat|Aplicat|Tot|(Opcional) Fes servir els mateixos botons per mirar al voltant i controlar el MFD.|El botó de càmera específic té prioritat en aquella direcció.|Davant|Darrere|Telemetry|Posició lateral|Alçada|Endavant / enrere|Inclinació|Velocitat|Marxa|TAB · Només MyHud|Mida dels cotxes",
  cs="cs|Čeština|Menu|Prvky|Zkratky|Rozložení|Palivo|Časy|Pozice|Kola|Stopky|Hodiny PC|Čas relace|Trať|Přístroje|Pedály|Rozložení brzdné síly|Obrátit spojku|Pneumatiky|Brzdy|Tlak|Teplota|Cíl|Plyn|Brzda|Spojka|Nejlepší|Poslední|Odhad|KOLA|Palivo/kolo|BOX|Trénink|Kvalifikace|Rychlé kolo|Časovka|Drift|Sprint|Relace|Poz.|Jezdec|Vůz|Č.|Čas kola|Rozdíl|Celá trať|Třídy|Barvy|Auto|Neznámá|Měkké|Střední|Tvrdé|Do deště|Přechodné|Suché|Radar|Pořadí|Ztmavení|Mapa|Pevná|Dosah|Otočení|Průhlednost|Výstraha|Záznam|Uložit|Strana|Další strana|Předchozí strana|Skrýt|Nahoru|Dolů|Snížit|Zvýšit|Použít|Zobrazit při podržení|Kulatý|Volant|Klávesa|Funkce|Stiskni tlačítko|Smazat|Zrušit|Přiřazeno|Již obsazeno|Chyba|Pohled dozadu|Pohled do stran|Normálně|Obráceně|Přesouvat myší|Hotovo|Rozmazání|Měřítko|Obnovit|Závod|Ručně|Spotřeba|Potřebné palivo|Nádrž|Rezerva|Kolo|Pouze během jízdy|Odstupy|Celkové pořadí|Elektronika|Zastávka v boxech|Mapa motoru|Brzdění motorem|Světla|Stěrače|Směrovka|Omezovač v boxech|Strategie boxů|Doplnit palivo|Směs|Beze změny|Křídlo|Oprava|Karoserie|Zavěšení|Motor|Přilnavost|Vzduch|Vítr|Nastavení vozu|Zap.|Vyp.|Směr jízdy nahoru|Krytí mřížky|Zatáčka|Vlevo|Vpravo|Celkový čas|Odstup|Kamera|Profil|Kalkulačka|Svisle|Zdroj|Oficiální|Posun|Barvy tříd platí pouze v relacích s více třídami.|Pohled je blokován v elektronice a strategii boxů.|Poznámka: stejná tlačítka pro MFD a rozhlížení|Závod (min) × 60 ÷ Kvalifikace / Nejlepší (s) = Kola|Kola: Zaokrouhli nahoru (+1: Auto / Ručně)|Kola × Spotřeba (L/Kolo) = Palivo (L) · Zaokrouhli nahoru|Dostupná aktualizace|Zkontrolovat aktualizace|Kontrola…|Aktuální verze|Kontrola aktualizací selhala|Vydání na GitHubu|Aktualizace na OverTake|Volnoběh před startem|Nastavení|Jazyk|Vysoký kontrast|Za jízdy je kalkulačka vidět pouze v kvalifikaci.|Gamepad|Předvolby|Uložit aktuální rozložení|Uložit jako novou|Zadejte krátký název.|Název již existuje.|Smazat|Přepsat|Použít pro tento vůz|Obnovit výchozí rozložení MyHud|Nastavit jako výchozí pro nové vozy|Nové vozy|Plnicí tlak|Síla FFB|Uloženo|Použito|Vše|(Volitelné) Stejnými tlačítky se můžete rozhlížet i ovládat MFD.|Samostatné tlačítko kamery má pro daný směr přednost.|Vpředu|Vzadu|Telemetry|Do stran|Výška|Vpřed / vzad|Sklon|Rychlost|Převod|TAB · Pouze MyHud|Velikost aut",
  cnr="cnr|Crnogorski|Meni|Elementi|Prečice|Raspored|Gorivo|Vremena|Pozicija|Krugovi|Štoperica|Sat računara|Vrijeme sesije|Staza|Instrumenti|Pedale|Balans kočnica|Obrni kvačilo|Gume|Kočnice|Pritisak|Temperatura|Cilj|Gas|Kočnica|Kvačilo|Najbolji|Posljednji|Procjena|KR.|Gorivo/krug|BOKS|Trening|Kvalifikacije|Brzi krug|Na vrijeme|Drift|Ubrzanje|Sesija|Poz.|Vozač|Auto|Br.|Vrijeme kruga|Razlika|Cijela staza|Klase|Boje|Auto|Nepoznata|Meke|Srednje|Tvrde|Kišne|Prelazne|Suve|Radar|Plasman|Zatamnjenje|Mapa|Fiksna|Domet|Rotacija|Providnost|Upozorenje|Snimak|Snimi|Stranica|Sljedeća stranica|Prethodna stranica|Sakrij|Gore|Dolje|Smanji|Povećaj|Primijeni|Drži za prikaz|Okrugli|Volan|Taster|Radnja|Pritisni dugme|Obriši|Otkaži|Dodijeljeno|Zauzeto|Greška|Pogled nazad|Bočni pogledi|Normalno|Obrnuto|Povuci mišem|Gotovo|Zamućenje|Razmjera|Vrati postavke|Trka|Ručno|Potrošnja|Potrebno|Rezervoar|Rezerva|Krug|Samo tokom vožnje|Razmaci|Ukupni plasman|Elektronika|Ulazak u boks|Mapa motora|Kočenje motorom|Svjetla|Brisači|Žmigavac|Ograničivač u boksu|Strategija boksa|Dodaj gorivo|Smješa|Bez promjene|Krilo|Popravka|Karoserija|Vješanje|Motor|Prianjanje|Vazduh|Vjetar|Podešavanja vozila|Uklj.|Isklj.|Smjer vožnje nagore|Neprozirnost mreže|Krivina|Lijevo|Desno|Ukupno vrijeme|Razmak|Kamera|Profil|Kalkulator|Uspravno|Izvor|Zvanično|Pomjeranje|Boje klasa važe samo u sesijama s više klasa.|Pogled je blokiran u elektronici i strategiji boksa.|Napomena: ista tipka za MFD i pogled oko sebe|Trka (min) × 60 ÷ Kvalifikacije / Najbolji (s) = Krugovi|Krugovi: Zaokruži naviše (+1: Auto / Ručno)|Krugovi × Potrošnja (L/Krug) = Gorivo (L) · Zaokruži naviše|Dostupno ažuriranje|Provjeri ažuriranja|Provjera…|Najnovija verzija|Provjera nije uspjela|GitHub izdanja|OverTake ažuriranja|Rad u leru prije starta|Podešavanja|Jezik|Visoki kontrast|Tokom vožnje kalkulator je vidljiv samo u kvalifikacijama.|Gamepad|Profili|Sačuvaj trenutni raspored|Sačuvaj kao novi|Unesite kratko ime.|Ime već postoji.|Obriši|Prepiši|Primijeni na ovaj auto|Vrati početni raspored MyHud|Postavi kao podrazumijevano za nova vozila|Nova vozila|Pritisak turbine|Jačina FFB-a|Sačuvano|Primijenjeno|Sve|(Neobavezno) Istim tasterima možeš gledati oko sebe i upravljati MFD-om.|Poseban taster kamere ima prednost za taj smjer.|Sprijeda|Pozadi|Telemetry|Bočni položaj|Visina|Naprijed / nazad|Nagib|Brzina|Stepen prenosa|TAB · Samo MyHud|Veličina vozila",
  da="da|Dansk|Menu|Paneler|Genveje|Layout|Brændstof|Tider|Placering|Omgange|Stopur|PC-ur|Sessionsur|Bane|Instrumenter|Pedaler|Bremsebalance|Vend kobling|Dæk|Bremser|Tryk|Temperatur|Mål|Gas|Bremse|Kobling|Bedste|Seneste|Prognose|OMG.|Brændstof/omg.|PIT|Træning|Kvalifikation|Hurtig omgang|Tidskørsel|Drift|Dragrace|Session|Plac.|Kører|Bil|Nr.|Omgangstid|Forskel|Hele banen|Klasser|Farver|Auto|Ukendt|Bløde|Mellem|Hårde|Regn|Overgang|Tørt|Radar|Stilling|Dæmpning|Kort|Fast|Rækkevidde|Rotation|Gennemsigtighed|Advarsel|Genafspilning|Optag|Side|Næste side|Forrige side|Skjul|Op|Ned|Sænk|Øg|Anvend|Hold nede for at vise|Rundt|Rat|Tast|Handling|Tryk på en knap|Ryd|Annuller|Tildelt|Allerede i brug|Fejl|Se bagud|Sideblik|Normal|Omvendt|Træk med musen|Færdig|Sløring|Skala|Nulstil|Løb|Manuelt|Forbrug|Behov|Tank|Reserve|Omgang|Kun under kørsel|Afstande|Samlet|Elektronik|Pitstop|Motorprogram|Motorbremse|Lys|Viskere|Blinklys|Pitbegrænser|Pitstrategi|Påfyld brændstof|Gummiblanding|Intet skift|Vinge|Reparation|Karrosseri|Affjedring|Motor|Vejgreb|Luft|Vind|Bilindstillinger|Til|Fra|Kørselsretning opad|Gitterets opacitet|Sving|Venstre|Højre|Samlet tid|Interval|Kamera|Profil|Beregner|Lodret|Kilde|Officiel|Rul|Klassefarver gælder kun i sessioner med flere klasser.|Kameraet er låst i Elektronik og Pitstrategi.|Bemærk: samme knapper til MFD og til at se sig omkring|Løb (min) × 60 ÷ Kvalifikation / Bedste (s) = Omgange|Omgange: Rund op (+1: Auto / Manuelt)|Omgange × Forbrug (L/Omgang) = Brændstof (L) · Rund op|Opdatering tilgængelig|Søg efter opdateringer|Søger…|Opdateret|Kunne ikke søge efter opdateringer|GitHub-udgivelser|OverTake-opdateringer|Tomgang før start|Indstillinger|Sprog|Høj kontrast|Under kørsel vises beregneren kun i kvalifikationen.|Gamepad|Profiler|Gem aktuelt layout|Gem som ny|Angiv et kort navn.|Navnet er i brug.|Slet|Overskriv|Anvend på denne bil|Gendan MyHud-standard|Brug som standard for nye biler|Nye biler|Ladetryk|FFB-styrke|Gemt|Anvendt|Alle|(Valgfrit) Brug de samme knapper til at se dig omkring og betjene MFD'et.|En separat kameraknap har prioritet i den pågældende retning.|Foran|Bagved|Telemetry|Sideværts|Højde|Frem / tilbage|Hældning|Hastighed|Gear|TAB · Kun MyHud|Bilstørrelse",
  de="de|Deutsch|Menü|Elemente|Belegung|Layout|Kraftstoff|Zeiten|Position|Runden|Stoppuhr|PC-Uhr|Sitzungszeit|Strecke|Instrumente|Pedale|Bremsbalance|Kupplung umkehren|Reifen|Bremsen|Druck|Temperatur|Sollwert|Gas|Bremse|Kupplung|Beste|Letzte|Prognose|RD.|Sprit/Runde|BOX|Training|Qualifikation|Schnelle Runde|Zeitfahren|Drift|Sprint|Sitzung|Pos.|Fahrer|Fahrzeug|Nr.|Rundenzeit|Delta|Ganze Strecke|Klassen|Farben|Auto|Unbekannt|Weich|Mittel|Hart|Regen|Intermediates|Trocken|Radar|Rangliste|Abdunklung|Karte|Fixiert|Reichweite|Drehung|Transparenz|Warnung|Wiederholung|Aufzeichnen|Seite|Nächste Seite|Vorherige Seite|Ausblenden|Hoch|Runter|Verringern|Erhöhen|Übernehmen|Zum Anzeigen halten|Rund|Lenkrad|Taste|Aktion|Taste drücken|Löschen|Abbrechen|Zugewiesen|Schon belegt|Fehler|Rückblick|Seitenblick|Normal|Umgekehrt|Mit der Maus ziehen|Fertig|Unschärfe|Skalierung|Zurücksetzen|Rennen|Manuell|Verbrauch|Bedarf|Tank|Reserve|Runde|Nur im Livebetrieb|Abstände|Gesamtwertung|Elektronik|Boxenstopp|Motorkennfeld|Motorbremse|Licht|Scheibenwischer|Blinker|Boxenbegrenzer|Boxenstrategie|Nachtanken|Mischung|Kein Wechsel|Flügel|Reparatur|Karosserie|Aufhängung|Motor|Haftung|Luft|Wind|Fahrzeugeinstellungen|Ein|Aus|Fahrtrichtung oben|Gitterdeckkraft|Kurve|Links|Rechts|Gesamtzeit|Abstand|Kamera|Profil|Rechner|Vertikal|Quelle|Offiziell|Scrollen|Klassenfarben gelten nur in Multiclass-Sitzungen.|Die Blicksteuerung ist in Elektronik und Boxenstrategie gesperrt.|Hinweis: dieselben Tasten für MFD und Umschauen|Rennen (min) × 60 ÷ Qualifikation / Beste (s) = Runden|Runden: Aufrunden (+1: Auto / Manuell)|Runden × Verbrauch (L/Runde) = Kraftstoff (L) · Aufrunden|Update verfügbar|Nach Updates suchen|Suche läuft…|Auf dem neuesten Stand|Updatesuche fehlgeschlagen|GitHub-Releases öffnen|OverTake-Updates öffnen|Leerlauf vor dem Start|Einstellungen|Sprache|Hoher Kontrast|Während der Fahrt ist der Rechner nur im Qualifying sichtbar.|Gamepad|Vorlagen|Aktuelles Layout speichern|Neu speichern|Kurzen Namen eingeben.|Name bereits vergeben.|Löschen|Überschreiben|Für dieses Auto übernehmen|MyHud-Standard wiederherstellen|Als Standard für neue Autos festlegen|Neue Autos|Ladedruck|FFB-Stärke|Gespeichert|Übernommen|Alle|(Optional) Mit denselben Tasten kannst du dich umsehen und das MFD bedienen.|Eine eigene Kamerataste hat für die jeweilige Richtung Vorrang.|Vorne|Hinten|Telemetry|Seitlich|Höhe|Vor / zurück|Neigung|Geschwindigkeit|Gang|TAB · Nur MyHud|Fahrzeuggröße",
  et="et|Eesti|Menüü|Vidinad|Klahvid|Paigutus|Kütus|Ajad|Koht|Ringid|Stopper|Arvuti kell|Sessiooni aeg|Rada|Näidikud|Pedaalid|Piduritasakaal|Pööra sidur ümber|Rehvid|Pidurid|Rõhk|Temperatuur|Siht|Gaas|Pidur|Sidur|Parim|Viimane|Prognoos|RING|Kütus/ring|BOKS|Treening|Kvalifikatsioon|Kiire ring|Ajasõit|Drift|Kiirendus|Sessioon|Koht|Sõitja|Auto|Nr|Ringiaeg|Vahe|Kogu rada|Klassid|Värvid|Auto|Teadmata|Pehmed|Keskmised|Kõvad|Vihm|Vahepealsed|Kuiv|Radar|Edetabel|Tumendus|Kaart|Fikseeritud|Ulatus|Pööramine|Läbipaistvus|Hoiatus|Kordus|Salvesta|Leht|Järgmine leht|Eelmine leht|Peida|Üles|Alla|Vähenda|Suurenda|Rakenda|Hoidke kuvamiseks all|Ümmargune|Rool|Klahv|Tegevus|Vajuta nuppu|Kustuta|Loobu|Määratud|Juba kasutusel|Viga|Vaade taha|Külgvaated|Tavaline|Vastupidi|Lohista hiirega|Valmis|Hägusus|Mõõtkava|Lähtesta|Võistlus|Käsitsi|Kütusekulu|Vaja|Paak|Varu|Ring|Ainult sõidu ajal|Vahed|Üldarvestus|Elektroonika|Boksipeatus|Mootori kaart|Mootoripidur|Tuled|Kojamehed|Suunatuli|Boksipiiraja|Boksistrateegia|Lisa kütust|Rehvisegu|Ei vaheta|Tiib|Remont|Kere|Vedrustus|Mootor|Pidamine|Õhk|Tuul|Auto seaded|Sees|Väljas|Sõidusuund üles|Ruudustiku läbipaistmatus|Kurv|Vasak|Parem|Koguaeg|Vahe|Kaamera|Profiil|Kalkulaator|Vertikaalne|Allikas|Ametlik|Kerimine|Klassivärvid kehtivad ainult mitme klassiga sessioonides.|Vaate juhtimine on elektroonika ja boksistrateegia lehel blokeeritud.|Märkus: samad nupud MFD jaoks ja ringivaatamiseks|Võistlus (min) × 60 ÷ Kvalifikatsioon / Parim (s) = Ringid|Ringid: Ümarda üles (+1: Auto / Käsitsi)|Ringid × Kütusekulu (L/Ring) = Kütus (L) · Ümarda üles|Uuendus saadaval|Otsi uuendusi|Kontrollimine…|Uusim versioon|Uuenduste kontroll nurjus|GitHubi väljalasked|OverTake’i uuendused|Tühikäik enne starti|Seaded|Keel|Suur kontrastsus|Sõidu ajal on kalkulaator nähtav ainult kvalifikatsioonis.|Gamepad|Profiilid|Salvesta praegune paigutus|Salvesta uuena|Sisesta lühike nimi.|Nimi on juba kasutusel.|Kustuta|Kirjuta üle|Rakenda sellele autole|Taasta MyHudi vaikepaigutus|Määra uute autode vaikepaigutuseks|Uued autod|Ülelaaderõhk|FFB tugevus|Salvestatud|Rakendatud|Kõik|(Valikuline) Kasuta ringivaatamiseks ja MFD juhtimiseks samu nuppe.|Eraldi kaameranupp on selles suunas ülimuslik.|Ees|Taga|Telemetry|Külgsuund|Kõrgus|Edasi / tagasi|Kalle|Kiirus|Käik|TAB · Ainult MyHud|Autode suurus",
  en="en|English|Menu|Widgets|Bindings|Layout|Fuel|Timing|Position|Laps|Stopwatch|PC clock|Session clock|Track|Gauges|Pedals|Brake bias|Invert clutch|Tyres|Brakes|Pressure|Temperature|Target|Throttle|Brake|Clutch|BEST|LAST|PRED|LAPS|Fuel/Lap|PIT|PRACTICE|QUALIFYING|HOTLAP|TIME ATTACK|DRIFT|DRAG|SESSION|POS.|DRIVER NAME|CAR|NO.|LAP TIME|Delta|Full track|Classes|Colours|Auto|Unknown|Soft|Medium|Hard|Wet|Intermediate|Dry|Radar|Standings|Dimming|Map|Fixed|Range|Rotation|Transparency|Warning|Replay|Record|Page|Next page|Previous page|Hide|Up|Down|Decrease|Increase|Apply|Hold to show|Round|Wheel|Key|Action|Press a button|Clear|Cancel|Assigned|Already used|Error|Look back|Side views|Normal|Reversed|Drag with mouse|Done|Blur|Scale|Reset|Race|Manual|Consumption|Required|Tank|Reserve|Lap|Live session only|Relative|Overall|Car electronics|Pit stop|Engine map|Engine brake|Lights|Wipers|Indicator|Pit limiter|Pit strategy|Fuel to add|Compound|No change|Wing|Repair|Bodywork|Suspension|Engine|Grip|Air|Wind|Car settings|ON|OFF|Direction of travel up|Grid opacity|Turn|Left|Right|Total time|Interval|Camera|Profile|Calculator|Vertical|Source|Official|Scroll|Map class colours only apply in multiclass sessions.|Looking around is blocked in Electronics and Pit Strategy.|Shared MFD and camera buttons|Race duration ÷ fastest qualifying lap (same time units).|Round laps up (+1 lap if enabled).|Laps × fuel per lap; round litres up.|Update available|Check for updates|Checking…|Up to date|Could not check for updates|Open GitHub Releases|Open OverTake Updates|Idling before the start|Settings|Language|High contrast|While driving, the calculator is visible only during qualifying.|Gamepad|Presets|Save current layout|Save as new|Enter a short name.|Name already in use.|Delete|Overwrite|Apply to this car|Restore MyHud default|Set as default for new cars|New cars|Turbo Boost|FFB Gain|Saved|Applied|All|Using the same buttons to look around and control the MFD is optional.|A dedicated camera binding takes priority for that direction.|Front|Rear|Telemetry|Left / right|Height|Forward / back|Pitch|Speed|Gear|TAB · Show only MyHud|Car size",
  es="es|Español|Menú|Elementos|Teclas|Diseño|Combustible|Tiempos|Posición|Vueltas|Cronómetro|Reloj del PC|Tiempo de sesión|Pista|Indicadores|Pedales|Reparto de frenada|Invertir embrague|Neumáticos|Frenos|Presión|Temperatura|Objetivo|Acelerador|Freno|Embrague|Mejor|Última|Previsión|VTS|Comb./vuelta|BOXES|Práctica|Clasificación|Vuelta rápida|Contrarreloj|Derrape|Aceleración|Sesión|Pos.|Piloto|Coche|N.º|Tiempo de vuelta|Diferencia|Circuito completo|Clases|Colores|Auto|Desconocida|Blandos|Medios|Duros|Lluvia|Intermedios|Seco|Radar|Clasificación|Oscurecimiento|Mapa|Fijo|Alcance|Rotación|Transparencia|Alerta|Repetición|Grabar|Página|Página siguiente|Página anterior|Ocultar|Arriba|Abajo|Reducir|Aumentar|Aplicar|Mantener para mostrar|Redondo|Volante|Tecla|Acción|Pulsa un botón|Borrar|Cancelar|Asignado|Ya en uso|Error|Mirar atrás|Vistas laterales|Normal|Invertido|Arrastrar con el ratón|Listo|Desenfoque|Escala|Restablecer|Carrera|Manual|Consumo|Necesario|Depósito|Reserva|Vuelta|Solo en directo|Diferencias|General|Electrónica|Parada en boxes|Mapa motor|Freno motor|Luces|Limpiaparabrisas|Intermitente|Limitador de boxes|Estrategia de boxes|Combustible a añadir|Compuesto|Sin cambio|Alerón|Reparación|Carrocería|Suspensión|Motor|Agarre|Aire|Viento|Ajustes del coche|Sí|No|Sentido de marcha arriba|Opacidad de la cuadrícula|Curva|Izquierda|Derecha|Tiempo total|Intervalo|Cámara|Perfil|Calculadora|Vertical|Fuente|Oficial|Desplazar|Los colores de clase solo se aplican en sesiones multiclase.|La vista se bloquea en Electrónica y Estrategia de boxes.|Nota: los mismos botones para el MFD y para mirar alrededor|Carrera (min) × 60 ÷ Clasificación / Mejor (s) = Vueltas|Vueltas: Redondear hacia arriba (+1: Auto / Manual)|Vueltas × Consumo (L/Vuelta) = Combustible (L) · Redondear hacia arriba|Actualización disponible|Buscar actualizaciones|Comprobando…|Versión actualizada|No se pudieron buscar actualizaciones|Versiones de GitHub|Actualizaciones de OverTake|Ralentí antes de la salida|Ajustes|Idioma|Alto contraste|En pista, la calculadora solo se muestra durante la clasificación.|Mando|Preajustes|Guardar diseño actual|Guardar como nuevo|Escribe un nombre corto.|Nombre ya utilizado.|Eliminar|Sobrescribir|Aplicar a este coche|Restaurar el diseño de MyHud|Usar por defecto en coches nuevos|Coches nuevos|Presión del turbo|Ganancia del FFB|Guardado|Aplicado|Todo|(Opcional) Usa los mismos botones para mirar alrededor y controlar el MFD.|El botón de cámara asignado a cada dirección tiene prioridad.|Delante|Detrás|Telemetry|Izquierda / derecha|Altura|Adelante / atrás|Inclinación|Velocidad|Marcha|TAB · Solo MyHud|Tamaño de coches",
  fr="fr|Français|Menu|Éléments|Touches|Disposition|Carburant|Chronos|Position|Tours|Chronomètre|Horloge du PC|Temps de session|Piste|Compteurs|Pédales|Répartition de freinage|Inverser l’embrayage|Pneus|Freins|Pression|Température|Cible|Accélérateur|Frein|Embrayage|Meilleur|Dernier|Prévision|TRS|Carb./tour|STANDS|Essais|Qualifications|Tour rapide|Contre-la-montre|Drift|Accélération|Session|Pos.|Pilote|Voiture|N°|Temps au tour|Écart|Circuit entier|Catégories|Couleurs|Auto|Inconnue|Tendres|Médiums|Durs|Pluie|Intermédiaires|Sec|Radar|Classement|Assombrissement|Carte|Fixe|Portée|Rotation|Transparence|Alerte|Rediffusion|Enregistrer|Page|Page suivante|Page précédente|Masquer|Haut|Bas|Diminuer|Augmenter|Appliquer|Maintenir pour afficher|Rond|Volant|Touche|Action|Appuyez sur une touche|Effacer|Annuler|Attribué|Déjà utilisé|Erreur|Vue arrière|Vues latérales|Normal|Inversé|Déplacer à la souris|Terminé|Flou|Échelle|Réinitialiser|Course|Manuel|Consommation|Besoin|Réservoir|Réserve|Tour|En direct uniquement|Écarts|Général|Électronique|Arrêt aux stands|Cartographie moteur|Frein moteur|Feux|Essuie-glaces|Clignotant|Limiteur des stands|Stratégie d’arrêt|Carburant à ajouter|Gomme|Sans changement|Aileron|Réparation|Carrosserie|Suspension|Moteur|Adhérence|Air|Vent|Réglages de la voiture|Activé|Désactivé|Sens de marche en haut|Opacité de la grille|Virage|Gauche|Droite|Temps total|Intervalle|Caméra|Profil|Calculateur|Vertical|Source|Officiel|Défilement|Les couleurs de classe ne s’appliquent qu’aux sessions multiclasses.| Le regard est bloqué dans Électronique et Stratégie des stands.|Remarque : mêmes boutons pour le MFD et pour regarder autour|Course (min) × 60 ÷ Qualifications / Meilleur (s) = Tours|Tours: Arrondir au supérieur (+1: Auto / Manuel)|Tours × Consommation (L/Tour) = Carburant (L) · Arrondir au supérieur|Mise à jour disponible|Rechercher des mises à jour|Vérification…|À jour|Échec de la recherche de mises à jour|Versions GitHub|Mises à jour OverTake|Ralenti avant le départ|Réglages|Langue|Contraste élevé|En piste, la calculatrice ne s’affiche que pendant les qualifications.|Manette|Préréglages|Enregistrer la disposition actuelle|Créer|Saisissez un nom court.|Nom déjà utilisé.|Supprimer|Écraser|Appliquer à cette voiture|Rétablir les réglages MyHud|Utiliser par défaut pour les nouvelles voitures|Nouvelles voitures|Pression du turbo|Gain du FFB|Enregistré|Appliqué|Tout|(Facultatif) Utilisez les mêmes touches pour regarder autour de vous et contrôler le MFD.|Une touche dédiée à la caméra est prioritaire pour la direction concernée.|Avant|Arrière|Telemetry|Gauche / droite|Hauteur|Avant / arrière|Inclinaison|Vitesse|Rapport|TAB · MyHud uniquement|Taille des voitures",
  ga="ga|Gaeilge|Roghchlár|Giuirléidí|Eochracha|Leagan amach|Breosla|Amanna|Suíomh|Ciorcaid|Staduaireadóir|Clog an ríomhaire|Clog an tseisiúin|Rian|Méadair|Troitheáin|Cothromaíocht coscán|Inbhéartaigh an chrág|Boinn|Coscáin|Brú|Teocht|Sprioc|Luasaire|Coscán|Crág|Is fearr|Deireanach|Meastachán|CIR.|Breosla/ciorcad|CLAIS|Cleachtadh|Cáiliú|Ciorcad tapa|Triail ama|Sleamhnú|Luasghéarú|Seisiún|Áit|Tiománaí|Carr|Uimh.|Am ciorcaid|Difríocht|An rian iomlán|Ranganna|Dathanna|Uathoibríoch|Anaithnid|Boga|Meánacha|Crua|Fliucha|Idirmheánacha|Tirime|Radar|Tábla|Dorchaigh|Léarscáil|Seasta|Raon|Rothlú|Trédhearcacht|Rabhadh|Athchraoladh|Taifead|Leathanach|An chéad leathanach eile|An leathanach roimhe|Folaigh|Suas|Síos|Laghdaigh|Méadaigh|Cuir i bhfeidhm|Coinnigh síos lena thaispeáint|Cruinn|Roth stiúrtha|Eochair|Gníomh|Brúigh cnaipe|Glan|Cealaigh|Sannta|In úsáid|Earráid|Féach siar|Radhairc taoibh|Gnáth|Droim ar ais|Tarraing leis an luch|Déanta|Doiléireacht|Scála|Athshocraigh|Rás|De láimh|Ídiú|Riachtanach|Umar|Cúlchiste|Ciorcad|Le linn seisiúin bheo amháin|Bearnaí|Rangú iomlán|Leictreonaic|Stad sna claiseanna|Mapa innill|Coscán innill|Soilse|Cuimilteoirí|Táscaire|Teorantóir luais|Straitéis stadanna|Breosla le cur leis|Comhdhúil|Gan athrú|Sciathán|Deisiú|Cabhalra|Crochadh|Inneall|Greim|Aer|Gaoth|Socruithe an chairr|Ann|As|Treo tiomána suas|Teimhneacht na greille|Casadh|Clé|Deas|Am iomlán|Eatramh|Ceamara|Próifíl|Áireamhán|Ingearach|Foinse|Oifigiúil|Scrollú|Ní bhaineann dathanna aicme ach le seisiúin ilaicme.|Cuirtear bac ar an amharc sa leictreonaic agus sa straitéis pit.|Nóta: na cnaipí céanna don MFD agus chun breathnú timpeall|Rás (min) × 60 ÷ Cáiliú / Is fearr (s) = Ciorcaid|Ciorcaid: Slánaigh suas (+1: Uathoibríoch / De láimh)|Ciorcaid × Ídiú (L/Ciorcad) = Breosla (L) · Slánaigh suas|Nuashonrú ar fáil|Seiceáil nuashonruithe|Ag seiceáil…|Cothrom le dáta|Theip ar sheiceáil nuashonruithe|Eisiúintí GitHub|Nuashonruithe OverTake|Réchasta roimh an tús|Socruithe|Teanga|Ardchodarsnacht|Ní fheictear an t-áireamhán ar an mbóthar ach le linn na cáilíochta.|Rialtán|Próifílí|Sábháil an leagan amach reatha|Sábháil mar nua|Cuir ainm gearr isteach.|Tá an t-ainm in úsáid.|Scrios|Forscríobh|Cuir i bhfeidhm ar an gcarr seo|Athchóirigh réamhshocrú MyHud|Socraigh mar réamhshocrú do charranna nua|Carranna nua|Brú turbó|Neart FFB|Sábháilte|Curtha i bhfeidhm|Gach rud|(Roghnach) Úsáid na cnaipí céanna chun féachaint thart agus an MFD a rialú.|Tugtar tús áite do chnaipe ceamara ar leith don treo sin.|Chun tosaigh|Ar chúl|Telemetry|Clé / deas|Airde|Chun tosaigh / siar|Claonadh|Luas|Giar|TAB · MyHud amháin|Méid na ngluaisteán",
  hr="hr|Hrvatski|Izbornik|Elementi|Prečaci|Raspored|Gorivo|Vremena|Pozicija|Krugovi|Štoperica|Sat računala|Vrijeme sesije|Staza|Instrumenti|Papučice|Raspodjela kočenja|Obrni spojku|Gume|Kočnice|Tlak|Temperatura|Cilj|Gas|Kočnica|Spojka|Najbolji|Zadnji|Procjena|KR.|Gorivo/krug|BOKS|Trening|Kvalifikacije|Brzi krug|Na vrijeme|Drift|Ubrzanje|Sesija|Poz.|Vozač|Automobil|Br.|Vrijeme kruga|Razlika|Cijela staza|Klase|Boje|Auto|Nepoznata|Meke|Srednje|Tvrde|Kišne|Prijelazne|Suhe|Radar|Poredak|Zatamnjenje|Karta|Fiksna|Domet|Rotacija|Prozirnost|Upozorenje|Snimka|Snimi|Stranica|Sljedeća stranica|Prethodna stranica|Sakrij|Gore|Dolje|Smanji|Povećaj|Primijeni|Drži za prikaz|Okrugli|Volan|Tipka|Radnja|Pritisni tipku|Obriši|Odustani|Dodijeljeno|Zauzeto|Pogreška|Pogled unatrag|Bočni pogledi|Normalno|Obrnuto|Povuci mišem|Gotovo|Zamućenje|Mjerilo|Vrati zadano|Utrka|Ručno|Potrošnja|Potrebno|Spremnik|Rezerva|Krug|Samo tijekom vožnje|Razmaci|Ukupni poredak|Elektronika|Zaustavljanje u boksu|Mapa motora|Kočenje motorom|Svjetla|Brisači|Pokazivač smjera|Ograničivač u boksu|Strategija boksa|Dodaj gorivo|Smjesa|Bez promjene|Krilo|Popravak|Karoserija|Ovjes|Motor|Prianjanje|Zrak|Vjetar|Postavke vozila|Uklj.|Isklj.|Smjer vožnje prema gore|Neprozirnost mreže|Zavoj|Lijevo|Desno|Ukupno vrijeme|Razmak|Kamera|Profil|Kalkulator|Okomito|Izvor|Službeno|Pomicanje|Boje klasa vrijede samo u sesijama s više klasa.|Pogled je blokiran u elektronici i strategiji boksa.|Napomena: iste tipke za MFD i pogled oko sebe|Utrka (min) × 60 ÷ Kvalifikacije / Najbolji (s) = Krugovi|Krugovi: Zaokruži naviše (+1: Auto / Ručno)|Krugovi × Potrošnja (L/Krug) = Gorivo (L) · Zaokruži naviše|Dostupno ažuriranje|Provjeri ažuriranja|Provjera…|Najnovija verzija|Provjera ažuriranja nije uspjela|GitHub izdanja|OverTake ažuriranja|Rad u praznom hodu prije starta|Postavke|Jezik|Visoki kontrast|Tijekom vožnje kalkulator je vidljiv samo u kvalifikacijama.|Gamepad|Predlošci|Spremi trenutni raspored|Spremi kao novi|Unesite kratko ime.|Ime već postoji.|Izbriši|Prepiši|Primijeni na ovaj auto|Vrati zadani raspored MyHud|Postavi kao zadano za nove aute|Novi auti|Tlak turbine|Jačina FFB-a|Spremljeno|Primijenjeno|Sve|(Neobavezno) Istim tipkama možeš gledati oko sebe i upravljati MFD-om.|Zasebna tipka kamere ima prednost za taj smjer.|Sprijeda|Straga|Telemetry|Lijevo / desno|Visina|Naprijed / natrag|Nagib|Brzina|Stupanj prijenosa|TAB · Samo MyHud|Veličina vozila",
  is="is|Íslenska|Valmynd|Einingar|Flýtilyklar|Uppsetning|Eldsneyti|Tímar|Sæti|Hringir|Skeiðklukka|Tölvuklukka|Tími lotu|Braut|Mælar|Fótstig|Bremsudreifing|Snúa kúplingu við|Dekk|Bremsur|Þrýstingur|Hitastig|Markgildi|Gjöf|Bremsa|Kúpling|Besti|Síðasti|Áætlun|HR.|Eldsneyti/hr.|HLÉ|Æfing|Tímataka|Hraðhringur|Tímaáskorun|Drift|Spyrna|Lota|Sæti|Ökumaður|Bíll|Nr.|Hringtími|Munur|Öll brautin|Flokkar|Litir|Sjálfvirkt|Óþekktur|Mjúk|Miðlungs|Hörð|Regn|Millidekk|Þurrt|Ratsjá|Staða|Dekking|Kort|Fast|Drægni|Snúningur|Gagnsæi|Viðvörun|Endursýning|Taka upp|Síða|Næsta síða|Fyrri síða|Fela|Upp|Niður|Minnka|Auka|Virkja|Halda inni til að sýna|Hringlaga|Stýri|Lykill|Aðgerð|Ýttu á hnapp|Hreinsa|Hætta við|Úthlutað|Þegar í notkun|Villa|Horfa aftur|Hliðarsýn|Venjulegt|Öfugt|Draga með mús|Lokið|Móða|Kvarði|Endurstilla|Keppni|Handvirkt|Eyðsla|Þörf|Tankur|Forði|Hringur|Aðeins í akstri|Bil|Heildarstaða|Rafeindabúnaður|Þjónustustopp|Vélarstilling|Vélarbremsa|Ljós|Rúðuþurrkur|Stefnuljós|Hraðatakmarkari|Þjónustuáætlun|Bæta við eldsneyti|Gúmmíblanda|Óbreytt|Vængur|Viðgerð|Yfirbygging|Fjöðrun|Vél|Grip|Loft|Vindur|Stillingar bíls|Á|Af|Akstursstefna upp|Þekja hnitanets|Beygja|Vinstri|Hægri|Heildartími|Bil|Myndavél|Prófíll|Reiknivél|Lóðrétt|Heimild|Opinbert|Fletting|Litir flokka gilda aðeins í lotum með mörgum flokkum.|Útsýnisstýring er læst í rafeindastýringu og pit-áætlun.|Athugið: sömu hnappar fyrir MFD og til að líta í kringum sig|Keppni (min) × 60 ÷ Tímataka / Besti (s) = Hringir|Hringir: Námunda upp (+1: Sjálfvirkt / Handvirkt)|Hringir × Eyðsla (L/Hringur) = Eldsneyti (L) · Námunda upp|Uppfærsla í boði|Leita að uppfærslum|Athuga…|Nýjasta útgáfa|Ekki tókst að leita að uppfærslum|GitHub útgáfur|OverTake uppfærslur|Lausagangur fyrir ræsingu|Stillingar|Tungumál|Mikil birtuskil|Í akstri sést reiknivélin aðeins í tímatöku.|Stýripinni|Snið|Vista núverandi uppsetningu|Vista sem nýtt|Sláðu inn stutt heiti.|Heiti þegar í notkun.|Eyða|Skrifa yfir|Nota fyrir þennan bíl|Endurheimta sjálfgefið snið MyHud|Nota sem sjálfgefið fyrir nýja bíla|Nýir bílar|Túrbóþrýstingur|FFB-styrkur|Vistað|Virkjað|Allt|(Valfrjálst) Notaðu sömu hnappa til að líta í kringum þig og stjórna MFD.|Sérstakur myndavélarhnappur hefur forgang í þá átt.|Framan|Aftan|Telemetry|Vinstri / hægri|Hæð|Fram / aftur|Halli|Hraði|Gír|TAB · Aðeins MyHud|Stærð bíla",
  it="it|Italiano|Menu|Elementi|Comandi|Layout|Carburante|Tempi|Posizione|Giri|Cronometro|Orologio del PC|Tempo sessione|Pista|Strumenti|Pedali|Ripartizione frenata|Inverti frizione|Pneumatici|Freni|Pressione|Temperatura|Obiettivo|Acceleratore|Freno|Frizione|Migliore|Ultimo|Stima|GIRI|Carb./giro|BOX|Prove libere|Qualifiche|Giro veloce|Contro il tempo|Drift|Accelerazione|Sessione|Pos.|Pilota|Auto|N.|Tempo sul giro|Distacco|Intero circuito|Classi|Colori|Auto|Sconosciuta|Morbide|Medie|Dure|Pioggia|Intermedie|Asciutto|Radar|Classifica|Oscuramento|Mappa|Fissa|Raggio|Rotazione|Trasparenza|Avviso|Replay|Registra|Pagina|Pagina seguente|Pagina precedente|Nascondi|Su|Giù|Riduci|Aumenta|Applica|Tieni premuto per mostrare|Rotondo|Volante|Tasto|Azione|Premi un pulsante|Cancella|Annulla|Assegnato|Già in uso|Errore|Vista posteriore|Viste laterali|Normale|Invertito|Trascina con il mouse|Fine|Sfocatura|Scala|Ripristina|Gara|Manuale|Consumo|Necessario|Serbatoio|Riserva|Giro|Solo in diretta|Distacchi|Generale|Elettronica|Sosta ai box|Mappa motore|Freno motore|Luci|Tergicristalli|Freccia|Limitatore box|Strategia box|Carburante da aggiungere|Mescola|Nessun cambio|Alettone|Riparazione|Carrozzeria|Sospensioni|Motore|Aderenza|Aria|Vento|Impostazioni auto|Sì|No|Senso di marcia in alto|Opacità griglia|Curva|Sinistra|Destra|Tempo totale|Intervallo|Telecamera|Profilo|Calcolatore|Verticale|Fonte|Ufficiale|Scorrimento|I colori delle classi valgono solo nelle sessioni multiclasse.|Lo sguardo è bloccato in Elettronica e Strategia box.|Nota: stessi pulsanti per l'MFD e per guardarsi intorno|Gara (min) × 60 ÷ Qualifiche / Migliore (s) = Giri|Giri: Arrotonda per eccesso (+1: Auto / Manuale)|Giri × Consumo (L/Giro) = Carburante (L) · Arrotonda per eccesso|Aggiornamento disponibile|Cerca aggiornamenti|Verifica…|Versione aggiornata|Impossibile cercare aggiornamenti|Versioni GitHub|Aggiornamenti OverTake|Motore al minimo prima del via|Impostazioni|Lingua|Contrasto elevato|In pista, il calcolatore è visibile solo durante le qualifiche.|Gamepad|Predefiniti|Salva la disposizione attuale|Salva come nuovo|Inserisci un nome breve.|Nome già in uso.|Elimina|Sovrascrivi|Applica a questa auto|Ripristina il layout di MyHud|Usa come predefinito per le nuove auto|Nuove auto|Pressione turbo|Intensità FFB|Salvato|Applicato|Tutto|(Facoltativo) Usa gli stessi pulsanti per guardarti intorno e controllare il MFD.|Il comando dedicato alla visuale ha la precedenza per quella direzione.|Davanti|Dietro|Telemetry|Sinistra / destra|Altezza|Avanti / indietro|Inclinazione|Velocità|Marcia|TAB · Solo MyHud|Dimensione auto",
  la="la|Latina|Index|Partes|Claves|Ordo|Cibus|Tempora|Locus|Circuitus|Chronometrum|Hora computatri|Tempus sessionis|Pista|Instrumenta|Pedalia|Ratio frenorum|Inverti copulam|Pneumatica|Frena|Pressio|Temperatura|Finis|Accelerator|Frenum|Copula|Optimus|Ultimus|Aestimatio|CIRC.|Cibus/circ.|STATIO|Exercitatio|Probatio|Circuitus celer|Contra tempus|Lapsus|Acceleratio|Sessio|Loc.|Auriga|Vehiculum|N.|Tempus circuitus|Differentia|Pista tota|Classes|Colores|Automatice|Ignota|Mollia|Media|Dura|Pluvia|Intermedia|Sicca|Radar|Tabula|Obscuratio|Tabula viae|Fixa|Spatium|Rotatio|Perluciditas|Monitum|Repetitio|Registra|Pagina|Pagina sequens|Pagina prior|Cela|Sursum|Deorsum|Minue|Auge|Adhibe|Tene ut videas|Rotundum|Gubernaculum|Clavis|Actio|Preme clavem|Dele|Revoca|Assignatum|Iam in usu|Error|Respice|Ad latera|Solito more|Inverse|Trahe mure|Factum|Caligo|Scala|Restitue|Cursus|Manu|Consumptio|Necesse est|Receptaculum|Subsidiarium|Circuitus|Solum in cursu|Intervalla|Ordo universus|Electronica|Statio|Tabula machinae|Frenum machinae|Lumina|Tersoria|Index|Limes velocitatis|Consilium stationis|Cibus addendus|Mixtura|Sine mutatione|Ala|Reparatio|Corpus|Suspensio|Machina|Adhaesio|Aer|Ventus|Optiones vehiculi|Ita|Non|Directio sursum|Opacitas retis|Flexus|Sinistra|Dextra|Tempus totum|Intervallum|Camera|Profilum|Calculator|Verticalis|Fons|Publicus|Volutatio|Colores classium tantum in sessionibus plurium classium valent.|Aspectus in electronicis et consilio pit impeditur.|Nota: eaedem claves pro MFD et ad circumspiciendum|Cursus (min) × 60 ÷ Probatio / Optimus (s) = Circuitus|Circuitus: Rotunda sursum (+1: Automatice / Manu)|Circuitus × Consumptio (L/Circuitus) = Cibus (L) · Rotunda sursum|Renovatio praesto|Renovationes quaere|Quaeritur…|Editio recentissima|Renovationes inspici non potuerunt|Editiones GitHub|Renovationes OverTake|Motor otiosus ante initium|Optiones|Lingua|Discrimen luminis auctum|In cursu calculator tantum in probatione temporum apparet.|Gamepad|Formae|Serva ordinem praesentem|Serva ut novam|Nomen breve inscribe.|Nomen iam in usu est.|Dele|Substitue|Huic currui adhibe|Restitue ordinem MyHud|Constitue ut normam novis curribus|Novi currus|Pressio turbinis|Vis FFB|Servatum|Adhibitum|Omnia|(Ad libitum) Iisdem clavibus circumspice et MFD rege.|Clavis propria camerae in eam partem praevalet.|Ante|Post|Telemetry|Sinistra / dextra|Altitudo|Ante / retro|Inclinatio|Celeritas|Gradus|TAB · Solum MyHud|Magnitudo autocinetorum",
  lv="lv|Latviešu|Izvēlne|Logrīki|Taustiņi|Izkārtojums|Degviela|Laiki|Pozīcija|Apļi|Hronometrs|Datora pulkstenis|Sesijas laiks|Trase|Mērinstrumenti|Pedāļi|Bremžu balanss|Apvērst sajūgu|Riepas|Bremzes|Spiediens|Temperatūra|Mērķis|Gāze|Bremze|Sajūgs|Labākais|Pēdējais|Prognoze|APĻI|Degviela/aplis|BOKSI|Treniņš|Kvalifikācija|Ātrais aplis|Uz laiku|Drifts|Dragreiss|Sesija|Poz.|Braucējs|Auto|Nr.|Apļa laiks|Starpība|Visa trase|Klases|Krāsas|Auto|Nezināma|Mīkstas|Vidējas|Cietas|Lietus|Pārejas|Sausas|Radars|Kopvērtējums|Aptumšojums|Karte|Fiksēta|Diapazons|Pagrieziens|Caurspīdīgums|Brīdinājums|Atkārtojums|Ierakstīt|Lapa|Nākamā lapa|Iepriekšējā lapa|Slēpt|Augšup|Lejup|Samazināt|Palielināt|Lietot|Turēt nospiestu, lai rādītu|Apaļa|Stūre|Taustiņš|Darbība|Nospiediet pogu|Dzēst|Atcelt|Piešķirts|Jau aizņemts|Kļūda|Skats atpakaļ|Sānskati|Parasti|Pretēji|Vilkt ar peli|Gatavs|Izplūdums|Mērogs|Atiestatīt|Sacīkstes|Manuāli|Patēriņš|Nepieciešams|Bāka|Rezerve|Aplis|Tikai brauciena laikā|Atstarpes|Kopvērtējums|Elektronika|Pitstops|Dzinēja karte|Dzinēja bremze|Gaismas|Stikla tīrītāji|Pagrieziena signāls|Boksu ierobežotājs|Boksu stratēģija|Papildināt degvielu|Sastāvs|Bez maiņas|Spārns|Remonts|Virsbūve|Piekare|Dzinējs|Saķere|Gaiss|Vējš|Auto iestatījumi|Iesl.|Izsl.|Braukšanas virziens uz augšu|Režģa necaurredzamība|Pagrieziens|Pa kreisi|Pa labi|Kopējais laiks|Atstarpe|Kamera|Profils|Kalkulators|Vertikāli|Avots|Oficiāls|Ritināšana|Klašu krāsas darbojas tikai vairāku klašu sesijās.|Skata vadība ir bloķēta elektronikas un boksu stratēģijas sadaļās.|Piezīme: tās pašas pogas MFD un apskatei apkārt|Sacīkstes (min) × 60 ÷ Kvalifikācija / Labākais (s) = Apļi|Apļi: Noapaļo uz augšu (+1: Auto / Manuāli)|Apļi × Patēriņš (L/Aplis) = Degviela (L) · Noapaļo uz augšu|Pieejams atjauninājums|Pārbaudīt atjauninājumus|Pārbauda…|Jaunākā versija|Neizdevās pārbaudīt atjauninājumus|GitHub laidieni|OverTake atjauninājumi|Tukšgaita pirms starta|Iestatījumi|Valoda|Augsts kontrasts|Braucot kalkulators ir redzams tikai kvalifikācijā.|Spēļu pults|Profili|Saglabāt pašreizējo izkārtojumu|Saglabāt kā jaunu|Ievadiet īsu nosaukumu.|Nosaukums jau tiek lietots.|Dzēst|Pārrakstīt|Lietot šim auto|Atjaunot MyHud noklusējumu|Iestatīt kā noklusējumu jauniem auto|Jauni auto|Turbospiediens|FFB stiprums|Saglabāts|Lietots|Visi|(Neobligāti) Izmanto tās pašas pogas, lai skatītos apkārt un vadītu MFD.|Atsevišķai kameras pogai šajā virzienā ir priekšroka.|Priekšā|Aizmugurē|Telemetry|Pa kreisi / pa labi|Augstums|Uz priekšu / atpakaļ|Slīpums|Ātrums|Pārnesums|TAB · Tikai MyHud|Auto izmērs",
  lb="lb|Lëtzebuergesch|Menü|Elementer|Tasten|Opdeelung|Bensin|Zäiten|Positioun|Ronnen|Stoppauer|PC-Auer|Sessiounszäit|Streck|Instrumenter|Pedallen|Bremsbalance|Kupplung ëmdréinen|Pneuen|Bremsen|Drock|Temperatur|Zil|Gas|Brems|Kupplung|Bescht|Lescht|Prognos|RONN|Bensin/Ronn|BOX|Training|Qualifikatioun|Séier Ronn|Zäitfueren|Drift|Sprint|Sessioun|Pos.|Chauffer|Auto|Nr.|Ronnenzäit|Ënnerscheed|Ganz Streck|Klassen|Faarwen|Auto|Onbekannt|Mëll|Mëttel|Haart|Reen|Iwwergang|Dréchen|Radar|Klassement|Verdäischterung|Kaart|Fix|Reechwäit|Dréiung|Transparenz|Warnung|Widderhuelung|Ophuelen|Säit|Nächst Säit|Säit virdrun|Verstoppen|Erop|Erof|Erofsetzen|Erhéijen|Uwenden|Gedréckt hale fir ze weisen|Ronn|Steierrad|Tast|Aktioun|Dréck eng Tast|Läschen|Ofbriechen|Zougewisen|Scho besat|Feeler|No hanne kucken|Säitebléck|Normal|Ëmgedréint|Mat der Maus zéien|Fäerdeg|Onschäerft|Skala|Zerécksetzen|Course|Manuell|Verbrauch|Néideg|Tank|Reserv|Ronn|Nëmme wärend der Faart|Ofstänn|Gesamtklassement|Elektronik|Boxestopp|Motorkaart|Motorbrems|Luuchten|Scheiwewëscher|Blinker|Boxelimitt|Boxestrategie|Notanken|Mëschung|Kee Wiessel|Flillek|Reparatur|Karosserie|Ophänkung|Motor|Grëff|Loft|Wand|Autoastellungen|Un|Aus|Fuerrichtung no uewen|Deckkraaft vum Gitter|Kéier|Lénks|Riets|Gesamtzäit|Ofstand|Kamera|Profil|Rechner|Vertikal|Quell|Offiziell|Scrollen|Klassefaarwe gëllen nëmme bei Sessioune mat méi Klassen.|D’Blécksteierung ass an Elektronik a Boxestrategie gespaart.|Hiweis: déiselwecht Tasten fir MFD an ëmkucken|Course (min) × 60 ÷ Qualifikatioun / Bescht (s) = Ronnen|Ronnen: Opronnen (+1: Auto / Manuell)|Ronnen × Verbrauch (L/Ronn) = Bensin (L) · Opronnen|Update verfügbar|No Updates sichen|Iwwerpréiwung…|Aktuell Versioun|Updatesich feelgeschloen|GitHub-Versiounen|OverTake-Updates|Leerlaf virum Start|Astellungen|Sprooch|Héije Kontrast|Beim Fueren ass de Rechner nëmmen an der Qualifikatioun ze gesinn.|Gamepad|Profiler|Aktuell Opdeelung späicheren|Als neie Profil späicheren|Gitt e kuerzen Numm an.|Den Numm gëtt scho benotzt.|Läschen|Iwwerschreiwen|Fir dësen Auto benotzen|MyHud-Standard restauréieren|Als Standard fir nei Autoe setzen|Nei Autoen|Turbodrock|FFB-Stäerkt|Gespäichert|Ugewannt|Alles|(Fakultativ) Benotz déiselwecht Knäppercher fir dech ëmzekucken an de MFD ze steieren.|E separate Kameraknäppche fir déi Richtung huet Virrang.|Vir|Hannen|Telemetry|Lénks / riets|Héicht|Vir / zeréck|Neigung|Vitesse|Gang|TAB · Nëmmen MyHud|Autosgréisst",
  lt="lt|Lietuvių|Meniu|Valdikliai|Klavišai|Išdėstymas|Degalai|Laikai|Pozicija|Ratai|Chronometras|Kompiuterio laikrodis|Sesijos laikas|Trasa|Prietaisai|Pedalai|Stabdžių balansas|Apversti sankabos rodmenį|Padangos|Stabdžiai|Slėgis|Temperatūra|Tikslas|Gazas|Stabdis|Sankaba|Geriausias|Paskutinis|Prognozė|RAT.|Degalai/ratui|BOKSAI|Treniruotė|Kvalifikacija|Greitas ratas|Laiko iššūkis|Šonaslydis|Greitėjimas|Sesija|Poz.|Vairuotojas|Automobilis|Nr.|Rato laikas|Skirtumas|Visa trasa|Klasės|Spalvos|Auto|Nežinoma|Minkštos|Vidutinės|Kietos|Lietaus|Tarpinės|Sausos|Radaras|Rezultatai|Pritemdymas|Žemėlapis|Fiksuotas|Nuotolis|Pasukimas|Skaidrumas|Įspėjimas|Pakartojimas|Įrašyti|Puslapis|Kitas puslapis|Ankstesnis puslapis|Slėpti|Aukštyn|Žemyn|Mažinti|Didinti|Taikyti|Laikyti nuspaudus, kad rodytų|Apvalus|Vairas|Klavišas|Veiksmas|Paspauskite mygtuką|Išvalyti|Atšaukti|Priskirta|Jau naudojama|Klaida|Žiūrėti atgal|Vaizdas į šonus|Įprastai|Atvirkščiai|Vilkite pele|Baigta|Suliejimas|Mastelis|Atkurti|Lenktynės|Rankiniu būdu|Sąnaudos|Reikia|Bakas|Atsarga|Ratas|Tik važiuojant|Intervalai|Bendra įskaita|Elektronika|Sustojimas boksuose|Variklio režimas|Stabdymas varikliu|Žibintai|Valytuvai|Posūkio signalas|Boksų ribotuvas|Sustojimo strategija|Papildyti degalų|Mišinys|Nekeisti|Sparnas|Remontas|Kėbulas|Pakaba|Variklis|Sukibimas|Oras|Vėjas|Automobilio nuostatos|Įj.|Išj.|Važiavimo kryptis viršuje|Tinklelio nepermatomumas|Posūkis|Kairėn|Dešinėn|Bendras laikas|Tarpas|Kamera|Profilis|Skaičiuoklė|Vertikaliai|Šaltinis|Oficialus|Slinkimas|Klasių spalvos taikomos tik kelių klasių sesijose.|Žvilgsnis blokuojamas elektronikos ir sustojimo strategijos puslapiuose.|Pastaba: tie patys mygtukai MFD ir apsižvalgymui|Lenktynės (min) × 60 ÷ Kvalifikacija / Geriausias (s) = Ratai|Ratai: Apvalinti aukštyn (+1: Auto / Rankiniu būdu)|Ratai × Sąnaudos (L/Ratas) = Degalai (L) · Apvalinti aukštyn|Yra naujinys|Tikrinti naujinimus|Tikrinama…|Naujausia versija|Nepavyko patikrinti naujinimų|GitHub leidimai|OverTake naujinimai|Tuščioji eiga prieš startą|Nustatymai|Kalba|Didelis kontrastas|Važiuojant skaičiuoklė matoma tik per kvalifikaciją.|Valdiklis|Profiliai|Įrašyti dabartinį išdėstymą|Įrašyti kaip naują|Įveskite trumpą pavadinimą.|Pavadinimas jau naudojamas.|Ištrinti|Perrašyti|Taikyti šiam automobiliui|Atkurti MyHud numatytąjį išdėstymą|Nustatyti kaip numatytąjį naujiems automobiliams|Nauji automobiliai|Turbinos slėgis|FFB stiprumas|Įrašyta|Pritaikyta|Visi|(Pasirinktinai) Tais pačiais mygtukais galite dairytis ir valdyti MFD.|Atskiram kameros mygtukui ta kryptimi teikiama pirmenybė.|Priekyje|Gale|Telemetry|Kairė / dešinė|Aukštis|Pirmyn / atgal|Posvyris|Greitis|Pavara|TAB · Tik MyHud|Automobilių dydis",
  hu="hu|Magyar|Menü|Elemek|Gombok|Elrendezés|Üzemanyag|Időmérés|Helyezés|Körök|Stopper|PC órája|Szakasz ideje|Pálya|Műszerek|Pedálok|Fékerőelosztás|Kuplung megfordítása|Gumik|Fékek|Nyomás|Hőmérséklet|Célérték|Gáz|Fék|Kuplung|Legjobb|Utolsó|Becsült|KÖR|Üzemanyag/kör|BOX|Edzés|Időmérő|Gyors kör|Időfutam|Drift|Gyorsulás|Szakasz|Hely|Versenyző|Autó|Szám|Köridő|Eltérés|Teljes pálya|Osztályok|Színek|Auto|Ismeretlen|Lágy|Közepes|Kemény|Eső|Átmeneti|Száraz|Radar|Eredménylista|Sötétítés|Térkép|Rögzített|Hatótáv|Forgatás|Átlátszóság|Riasztás|Visszajátszás|Rögzítés|Oldal|Következő oldal|Előző oldal|Elrejtés|Fel|Le|Csökkentés|Növelés|Alkalmaz|Mutatás nyomva tartva|Kerek|Kormány|Billentyű|Művelet|Nyomj meg egy gombot|Törlés|Mégse|Hozzárendelve|Már foglalt|Hiba|Hátranézés|Oldalnézet|Normál|Fordított|Mozgatás egérrel|Kész|Elmosás|Méret|Visszaállítás|Verseny|Kézi|Fogyasztás|Szükséges|Tank|Tartalék|Kör|Csak élő menetben|Különbségek|Összesített|Elektronika|Bokszkiállás|Motortérkép|Motorfék|Világítás|Ablaktörlő|Irányjelző|Bokszlimiter|Bokszstratégia|Tankolás|Keverék|Nincs csere|Szárny|Javítás|Karosszéria|Felfüggesztés|Motor|Tapadás|Levegő|Szél|Autóbeállítások|Be|Ki|Menetirány felfelé|Rács fedettsége|Kanyar|Balra|Jobbra|Összidő|Időköz|Kamera|Profil|Kalkulátor|Függőleges|Forrás|Hivatalos|Görgetés|Az osztályszínek csak többosztályos menetekben érvényesek.|A körbenézés az Elektronika és a Boxstratégia oldalon le van tiltva.|Megjegyzés: ugyanazok a gombok az MFD-hez és a körbenézéshez|Verseny (min) × 60 ÷ Időmérő / Legjobb (s) = Körök|Körök: Kerekítés felfelé (+1: Auto / Kézi)|Körök × Fogyasztás (L/Kör) = Üzemanyag (L) · Kerekítés felfelé|Frissítés elérhető|Frissítések keresése|Ellenőrzés…|Naprakész|Nem sikerült ellenőrizni a frissítéseket|GitHub-kiadások|OverTake-frissítések|Alapjárat a rajt előtt|Beállítások|Nyelv|Erős kontraszt|Menet közben a kalkulátor csak az időmérőn látható.|Kontroller|Profilok|Jelenlegi elrendezés mentése|Mentés újként|Adj meg rövid nevet.|Ez a név már foglalt.|Törlés|Felülírás|Alkalmazás erre az autóra|MyHud alapbeállítás visszaállítása|Legyen alapértelmezett az új autóknál|Új autók|Turbónyomás|FFB erőssége|Mentve|Alkalmazva|Mind|(Opcionális) Ugyanazokkal a gombokkal nézhetsz körül és kezelheted az MFD-t.|Az adott irányhoz rendelt külön kameragomb elsőbbséget élvez.|Elöl|Hátul|Telemetry|Balra / jobbra|Magasság|Előre / hátra|Dőlés|Sebesség|Fokozat|TAB · Csak MyHud|Autók mérete",
  mt="mt|Malti|Menu|Elementi|Buttuni|Tqassim|Fjuwil|Ħinijiet|Pożizzjoni|Dawriet|Kronometru|Arloġġ tal-PC|Ħin tas-sessjoni|Korsa|Strumenti|Pedali|Bilanċ tal-brejkijiet|Aqleb il-klaċċ|Tajers|Brejkijiet|Pressjoni|Temperatura|Mira|Gass|Brejk|Klaċċ|L-aħjar|L-aħħar|Tbassir|DAW.|Fjuwil/dawra|PIT|Taħriġ|Kwalifikazzjoni|Dawra veloċi|Kontra l-ħin|Drift|Aċċellerazzjoni|Sessjoni|Poż.|Sewwieq|Karozza|Nru|Ħin tad-dawra|Differenza|Korsa sħiħa|Klassijiet|Kuluri|Auto|Mhux magħrufa|Rotob|Medji|Ibsin|Xita|Intermedji|Niexfa|Radar|Klassifika|Tiskurament|Mappa|Fissa|Firxa|Rotazzjoni|Trasparenza|Twissija|Repetizzjoni|Irrekordja|Paġna|Paġna li jmiss|Paġna ta’ qabel|Aħbi|Fuq|Isfel|Naqqas|Żid|Applika|Żomm magħfus biex turi|Tond|Steering|Tast|Azzjoni|Agħfas buttuna|Ħassar|Ikkanċella|Assenjat|Diġà użat|Żball|Ħares lura|Veduti tal-ġenb|Normali|Bil-maqlub|Iġbed bil-maws|Lest|Ċajpir|Skala|Irrisettja|Tellieqa|Manwali|Konsum|Meħtieġ|Tank|Riżerva|Dawra|F’sessjoni diretta biss|Differenzi|Ġenerali|Elettronika|Waqfa fil-pit|Mappa tal-magna|Brejk tal-magna|Dwal|Wajpers|Indikatur|Limitatur tal-pit|Strateġija tal-pit|Fjuwil żejjed|Taħlita|Bla bidla|Ġewnaħ|Tiswija|Karozzerija|Sospensjoni|Magna|Qabda|Arja|Riħ|Settings tal-karozza|Mixgħul|Mitfi|Direzzjoni tas-sewqan 'il fuq|Opaċità tal-grilja|Dawra|Xellug|Lemin|Ħin totali|Intervall|Kamera|Profil|Kalkolatur|Vertikali|Sors|Uffiċjali|Skrollja|Il-kuluri tal-klassijiet japplikaw biss f’sessjonijiet b’diversi klassijiet.|Il-ħarsa hija mblukkata fl-Elettronika u fl-Istrateġija tal-pit.|Nota: l-istess buttuni għall-MFD u biex tħares madwarek|Tellieqa (min) × 60 ÷ Kwalifikazzjoni / L-aħjar (s) = Dawriet|Dawriet: Arrotonda ’l fuq (+1: Auto / Manwali)|Dawriet × Konsum (L/Dawra) = Fjuwil (L) · Arrotonda ’l fuq|Aġġornament disponibbli|Iċċekkja għal aġġornamenti|Qed jiċċekkja…|L-aħħar verżjoni|Ma setgħux jiġu ċċekkjati l-aġġornamenti|Verżjonijiet GitHub|Aġġornamenti OverTake|Magna wieqfa qabel it-tluq|Settings|Lingwa|Kuntrast għoli|Waqt is-sewqan, il-kalkulatur jidher biss fil-kwalifikazzjoni.|Gamepad|Profili|Issejvja t-tqassim attwali|Issejvja bħala ġdid|Daħħal isem qasir.|L-isem diġà qed jintuża.|Ħassar|Ikteb fuqu|Applika għal din il-karozza|Irrestawra t-tqassim oriġinali ta’ MyHud|Uża bħala standard għal karozzi ġodda|Karozzi ġodda|Pressjoni tat-turbo|Saħħa tal-FFB|Issejvjat|Applikat|Kollox|(Fakultattiv) Uża l-istess buttuni biex tħares madwarek u tikkontrolla l-MFD.|Buttuna apposta tal-kamera tieħu prijorità għal dik id-direzzjoni.|Quddiem|Wara|Telemetry|Xellug / lemin|Għoli|Quddiem / lura|Inklinazzjoni|Veloċità|Ger|TAB · MyHud biss|Daqs tal-karozzi",
  nl="nl|Nederlands|Menu|Widgets|Toetsen|Indeling|Brandstof|Tijden|Positie|Ronden|Stopwatch|Pc-klok|Sessietijd|Baan|Meters|Pedalen|Rembalans|Koppeling omkeren|Banden|Remmen|Druk|Temperatuur|Streefwaarde|Gas|Rem|Koppeling|Beste|Laatste|Prognose|RND|Brandstof/ronde|PIT|Training|Kwalificatie|Snelle ronde|Tijdrit|Drift|Sprint|Sessie|Pos.|Coureur|Auto|Nr.|Rondetijd|Verschil|Hele circuit|Klassen|Kleuren|Auto|Onbekend|Zacht|Medium|Hard|Regen|Intermediates|Droog|Radar|Klassement|Verduistering|Kaart|Vast|Bereik|Rotatie|Transparantie|Waarschuwing|Herhaling|Opnemen|Pagina|Volgende pagina|Vorige pagina|Verbergen|Omhoog|Omlaag|Verlagen|Verhogen|Toepassen|Ingedrukt houden om te tonen|Rond|Stuur|Toets|Actie|Druk op een knop|Wissen|Annuleren|Toegewezen|Al in gebruik|Fout|Achterom kijken|Opzij kijken|Normaal|Omgekeerd|Slepen met de muis|Klaar|Vervaging|Schaal|Herstellen|Race|Handmatig|Verbruik|Benodigd|Tank|Reserve|Ronde|Alleen in live sessies|Verschillen|Algemeen|Elektronica|Pitstop|Motormapping|Motorrem|Verlichting|Ruitenwissers|Richtingaanwijzer|Pitbegrenzer|Pitstrategie|Bijtanken|Compound|Geen wissel|Vleugel|Reparatie|Carrosserie|Ophanging|Motor|Grip|Lucht|Wind|Auto-instellingen|Aan|Uit|Rijrichting boven|Dekking raster|Bocht|Links|Rechts|Totale tijd|Interval|Camera|Profiel|Rekenmachine|Verticaal|Bron|Officieel|Scrollen|Klassekleuren gelden alleen in multiclass-sessies.|Rondkijken is geblokkeerd bij Elektronica en Pitstrategie.|Let op: dezelfde knoppen voor de MFD en om rond te kijken|Race (min) × 60 ÷ Kwalificatie / Beste (s) = Ronden|Ronden: Naar boven afronden (+1: Auto / Handmatig)|Ronden × Verbruik (L/Ronde) = Brandstof (L) · Naar boven afronden|Update beschikbaar|Controleren op updates|Controleren…|Up-to-date|Controleren op updates mislukt|GitHub-releases openen|OverTake-updates openen|Stationair draaien voor de start|Instellingen|Taal|Hoog contrast|Tijdens het rijden is de calculator alleen zichtbaar in de kwalificatie.|Controller|Profielen|Huidige indeling opslaan|Als nieuw opslaan|Voer een korte naam in.|Naam al in gebruik.|Verwijderen|Overschrijven|Toepassen op deze auto|MyHud-standaard herstellen|Als standaard voor nieuwe auto's instellen|Nieuwe auto's|Turbodruk|FFB-sterkte|Opgeslagen|Toegepast|Alles|(Optioneel) Gebruik dezelfde knoppen om rond te kijken en het MFD te bedienen.|Een aparte cameraknop heeft voor die richting voorrang.|Voor|Achter|Telemetry|Links / rechts|Hoogte|Vooruit / achteruit|Helling|Snelheid|Versnelling|TAB · Alleen MyHud|Autogrootte",
  no="no|Norsk|Meny|Paneler|Snarveier|Oppsett|Drivstoff|Tider|Plassering|Runder|Stoppeklokke|PC-klokke|Økttid|Bane|Instrumenter|Pedaler|Bremsebalanse|Snu clutchsignal|Dekk|Bremser|Trykk|Temperatur|Mål|Gass|Brems|Clutch|Beste|Siste|Prognose|RND|Drivstoff/runde|DEPOT|Trening|Kvalifisering|Rask runde|Tidskjøring|Drift|Dragrace|Økt|Plass|Fører|Bil|Nr.|Rundetid|Forskjell|Hele banen|Klasser|Farger|Auto|Ukjent|Myke|Middels|Harde|Regn|Mellomdekk|Tørt|Radar|Resultatliste|Demping|Kart|Fast|Rekkevidde|Rotasjon|Gjennomsiktighet|Varsel|Reprise|Ta opp|Side|Neste side|Forrige side|Skjul|Opp|Ned|Reduser|Øk|Bruk|Hold inne for å vise|Rundt|Ratt|Tast|Handling|Trykk på en knapp|Fjern|Avbryt|Tildelt|Allerede i bruk|Feil|Se bakover|Sideblikk|Normal|Omvendt|Dra med musen|Ferdig|Uskarphet|Skala|Tilbakestill|Løp|Manuelt|Forbruk|Behov|Tank|Reserve|Runde|Kun under kjøring|Avstander|Totalt|Elektronikk|Depotstopp|Motorkart|Motorbrems|Lys|Vindusviskere|Blinklys|Depotbegrenser|Depotstrategi|Drivstoff å fylle|Gummiblanding|Ingen endring|Vinge|Reparasjon|Karosseri|Hjuloppheng|Motor|Grep|Luft|Vind|Bilinnstillinger|På|Av|Kjøreretning opp|Rutenettets opasitet|Sving|Venstre|Høyre|Totaltid|Intervall|Kamera|Profil|Kalkulator|Vertikal|Kilde|Offisiell|Rull|Klassefarger gjelder bare i økter med flere klasser.|Kamerastyring er blokkert i Elektronikk og Pitstrategi.|Merk: samme knapper for MFD og for å se seg rundt|Løp (min) × 60 ÷ Kvalifisering / Beste (s) = Runder|Runder: Rund opp (+1: Auto / Manuelt)|Runder × Forbruk (L/Runde) = Drivstoff (L) · Rund opp|Oppdatering tilgjengelig|Se etter oppdateringer|Sjekker…|Oppdatert|Kunne ikke se etter oppdateringer|GitHub-utgivelser|OverTake-oppdateringer|Tomgang før start|Innstillinger|Språk|Høy kontrast|Under kjøring vises kalkulatoren bare i kvalifiseringen.|Kontroller|Profiler|Lagre gjeldende oppsett|Lagre som ny|Skriv inn et kort navn.|Navnet er i bruk.|Slett|Overskriv|Bruk på denne bilen|Gjenopprett MyHud-standard|Bruk som standard for nye biler|Nye biler|Ladetrykk|FFB-styrke|Lagret|Tatt i bruk|Alle|(Valgfritt) Bruk de samme knappene til å se deg rundt og styre MFD-et.|En egen kameraknapp har prioritet i den retningen.|Foran|Bak|Telemetry|Venstre / høyre|Høyde|Frem / tilbake|Helning|Hastighet|Gir|TAB · Kun MyHud|Bilstørrelse",
  pl="pl|Polski|Menu|Widżety|Skróty|Układ|Paliwo|Czasy|Pozycja|Okrążenia|Stoper|Zegar komputera|Zegar sesji|Tor|Zegary|Pedały|Balans hamulców|Odwróć sprzęgło|Opony|Hamulce|Ciśnienie|Temperatura|Optimum|Gaz|Hamulec|Sprzęgło|Najlepsze|Ostatnie|Prognoza|OKR.|Paliwo/okr.|BOKS|Trening|Kwalifikacje|Szybkie okr.|Próba czasowa|Drift|Sprint|Sesja|Poz.|Kierowca|Samochód|Nr|Czas okrążenia|Delta|Cały tor|Klasy|Kolory|Auto|Nieznana|Miękkie|Pośrednie|Twarde|Deszczowe|Przejściowe|Suche|Radar|Tabela graczy|Przyciemnienie|Mapa|Stała|Zasięg|Obrót|Przezroczystość|Alarm|Powtórka|Zapisuj|Strona|Następna strona|Poprzednia strona|Ukryj|Wiersz wyżej|Wiersz niżej|Zmniejsz|Zwiększ|Zmień|Pokazuj przy przytrzymaniu|Okrągła|Kierownica|Klawisz|Funkcja|Naciśnij przycisk|Usuń|Anuluj|Przypisano|Już zajęte|Błąd|Widok do tyłu|Widok na boki|Normalnie|Odwrotnie|Przesuwaj myszką|Gotowe|Rozmycie|Skala|Resetuj|Wyścig|Ręcznie|Spalanie|Potrzebne paliwo|W baku|Rezerwa|Okrążenie|Kalkulator działa tylko podczas sesji na żywo|Odstępy|Klasyfikacja|Elektronika|Pit stop|Mapa silnika|Hamowanie silnikiem|Światła|Wycieraczki|Kierunkowskaz|Ogranicznik w pit lane|Strategia pit stopu|Paliwo do dolania|Mieszanka|Bez zmian|Skrzydło|Naprawa|Nadwozie|Zawieszenie|Silnik|Przyczepność|Powietrze|Wiatr|Ustawienia samochodu|Wł.|Wył.|Kierunek jazdy u góry|Krycie siatki|Zakręt|Spójrz w lewo|Spójrz w prawo|Czas całkowity|Odstęp|Kamera|Profil|Kalkulator|Pionowo|Źródło|Oficjalne|Przewijanie|Kolory klas na mapie działają tylko w sesjach multiclass.|Rozglądanie jest blokowane na ekranach Elektronika i Strategia pit stopu.|Wspólne przyciski MFD i kamery|Czas wyścigu ÷ najlepsze okrążenie kwalifikacji (te same jednostki).|Zaokrąglij liczbę okrążeń w górę (+1, jeśli włączone).|Okrążenia × spalanie na okrążenie; zaokrąglij litry w górę.|Dostępna aktualizacja|Sprawdź aktualizacje|Sprawdzanie…|Wersja aktualna|Nie udało się sprawdzić aktualizacji|Wydania GitHub|Aktualizacje OverTake|Postój przed startem|Ustawienia|Język|Wysoki kontrast|Podczas jazdy kalkulator jest widoczny tylko w kwalifikacjach.|Pad|Presety|Zapisz bieżący układ|Zapisz jako nowy|Wpisz krótką nazwę.|Ta nazwa już istnieje.|Usuń|Nadpisz|Zastosuj do tego auta|Przywróć domyślny układ MyHud|Ustaw jako domyślny dla nowych aut|Nowe auta|Doładowanie turbo|Siła FFB|Zapisano|Zastosowano|Wszystko|Wspólne przyciski kamery i MFD są opcjonalne. Możesz nimi rozglądać się i obsługiwać MFD.|Osobny skrót kamery ma pierwszeństwo w danym kierunku.|Przód|Tył|Telemetry|Lewo / prawo|Wysokość|Przód / tył|Pochylenie|Prędkość|Bieg|TAB · Pokaż tylko MyHud|Rozmiar aut",
  pt="pt|Português|Menu|Elementos|Atalhos|Disposição|Combustível|Tempos|Posição|Voltas|Cronómetro|Relógio do PC|Tempo de sessão|Pista|Instrumentos|Pedais|Equilíbrio de travagem|Inverter embraiagem|Pneus|Travões|Pressão|Temperatura|Alvo|Acelerador|Travão|Embraiagem|Melhor|Última|Previsão|VTS|Comb./volta|BOXES|Treino|Qualificação|Volta rápida|Contrarrelógio|Drift|Arranque|Sessão|Pos.|Piloto|Carro|N.º|Tempo por volta|Diferença|Circuito inteiro|Classes|Cores|Auto|Desconhecida|Macios|Médios|Duros|Chuva|Intermédios|Seco|Radar|Classificação|Escurecimento|Mapa|Fixo|Alcance|Rotação|Transparência|Alerta|Repetição|Gravar|Página|Página seguinte|Página anterior|Ocultar|Cima|Baixo|Diminuir|Aumentar|Aplicar|Manter premido para mostrar|Redondo|Volante|Tecla|Ação|Prima um botão|Limpar|Cancelar|Atribuído|Já em uso|Erro|Olhar para trás|Vistas laterais|Normal|Invertido|Arrastar com o rato|Concluído|Desfoque|Escala|Repor|Corrida|Manual|Consumo|Necessário|Depósito|Reserva|Volta|Apenas em direto|Intervalos|Geral|Eletrónica|Paragem nas boxes|Mapa do motor|Travão motor|Luzes|Limpa-vidros|Pisca|Limitador nas boxes|Estratégia de boxes|Combustível a adicionar|Composto|Sem alteração|Asa|Reparação|Carroçaria|Suspensão|Motor|Aderência|Ar|Vento|Definições do carro|Sim|Não|Sentido da marcha para cima|Opacidade da grelha|Curva|Esquerda|Direita|Tempo total|Intervalo|Câmara|Perfil|Calculadora|Vertical|Fonte|Oficial|Deslocar|As cores das classes só se aplicam em sessões multiclasse.|O olhar fica bloqueado em Eletrónica e Estratégia de boxes.|Nota: os mesmos botões para o MFD e para olhar à volta|Corrida (min) × 60 ÷ Qualificação / Melhor (s) = Voltas|Voltas: Arredondar para cima (+1: Auto / Manual)|Voltas × Consumo (L/Volta) = Combustível (L) · Arredondar para cima|Atualização disponível|Procurar atualizações|A verificar…|Versão atualizada|Não foi possível procurar atualizações|Versões do GitHub|Atualizações do OverTake|Marcha lenta antes da partida|Definições|Idioma|Alto contraste|Em pista, a calculadora só é visível durante a qualificação.|Comando|Predefinições|Guardar disposição atual|Guardar como nova|Indique um nome curto.|Nome já utilizado.|Eliminar|Substituir|Aplicar a este carro|Restaurar a disposição do MyHud|Usar por defeito em carros novos|Carros novos|Pressão do turbo|Ganho de FFB|Guardado|Aplicado|Tudo|(Opcional) Usa os mesmos botões para olhar em redor e controlar o MFD.|O botão de câmara dedicado tem prioridade nessa direção.|Frente|Trás|Telemetry|Esquerda / direita|Altura|Frente / trás|Inclinação|Velocidade|Marcha|TAB · Apenas MyHud|Tamanho dos carros",
  ro="ro|Română|Meniu|Elemente|Taste|Aspect|Carburant|Timpi|Poziție|Tururi|Cronometru|Ceas PC|Timp sesiune|Pistă|Instrumente|Pedale|Repartiție frânare|Inversează ambreiajul|Pneuri|Frâne|Presiune|Temperatură|Țintă|Accelerație|Frână|Ambreiaj|Cel mai bun|Ultimul|Estimare|TUR.|Carb./tur|BOXE|Antrenament|Calificări|Tur rapid|Contratimp|Drift|Accelerare|Sesiune|Poz.|Pilot|Mașină|Nr.|Timp pe tur|Diferență|Tot circuitul|Clase|Culori|Auto|Necunoscută|Moi|Medii|Dure|Ploaie|Intermediare|Uscat|Radar|Clasament|Întunecare|Hartă|Fixă|Rază|Rotație|Transparență|Alertă|Reluare|Înregistrează|Pagină|Pagina următoare|Pagina anterioară|Ascunde|Sus|Jos|Redu|Mărește|Aplică|Ține apăsat pentru afișare|Rotund|Volan|Tastă|Acțiune|Apasă un buton|Șterge|Anulează|Atribuit|Deja utilizat|Eroare|Privire în spate|Vederi laterale|Normal|Invers|Trage cu mouse-ul|Gata|Estompare|Scară|Resetează|Cursă|Manual|Consum|Necesar|Rezervor|Rezervă|Tur|Doar în sesiuni live|Diferențe|General|Electronică|Oprire la boxe|Hartă motor|Frână de motor|Lumini|Ștergătoare|Semnalizare|Limitator la boxe|Strategie la boxe|Carburant de adăugat|Compoziție|Fără schimb|Aripă|Reparație|Caroserie|Suspensie|Motor|Aderență|Aer|Vânt|Setări mașină|Pornit|Oprit|Direcția de mers în sus|Opacitatea grilei|Viraj|Stânga|Dreapta|Timp total|Interval|Cameră|Profil|Calculator|Vertical|Sursă|Oficial|Derulare|Culorile claselor se aplică doar în sesiuni cu mai multe clase.|Privirea este blocată în Electronică și Strategia boxelor.|Notă: aceleași butoane pentru MFD și pentru privit în jur|Cursă (min) × 60 ÷ Calificări / Cel mai bun (s) = Tururi|Tururi: Rotunjire în sus (+1: Auto / Manual)|Tururi × Consum (L/Tur) = Carburant (L) · Rotunjire în sus|Actualizare disponibilă|Verifică actualizările|Se verifică…|Versiune actualizată|Verificarea actualizărilor a eșuat|Versiuni GitHub|Actualizări OverTake|Ralanti înainte de start|Setări|Limbă|Contrast ridicat|În mers, calculatorul este vizibil doar în calificări.|Controler|Presetări|Salvează aspectul actual|Salvează ca nouă|Introdu un nume scurt.|Numele este deja folosit.|Șterge|Suprascrie|Aplică acestei mașini|Restabilește aspectul inițial MyHud|Setează ca implicit pentru mașinile noi|Mașini noi|Presiune turbo|Intensitate FFB|Salvat|Aplicat|Toate|(Opțional) Folosește aceleași butoane pentru a privi în jur și a controla MFD-ul.|Butonul dedicat camerei are prioritate pentru direcția respectivă.|Față|Spate|Telemetry|Stânga / dreapta|Înălțime|Înainte / înapoi|Înclinare|Viteză|Treaptă|TAB · Doar MyHud|Mărimea mașinilor",
  sq="sq|Shqip|Menyja|Elementet|Tastet|Renditja|Karburanti|Kohët|Pozicioni|Xhirot|Kronometri|Ora e kompjuterit|Koha e seancës|Pista|Instrumentet|Pedalet|Balanca e frenave|Përmbys friksionin|Gomat|Frenat|Presioni|Temperatura|Synimi|Gaz|Frena|Friksioni|Më e mira|E fundit|Parashikim|XH.|Karburant/xhiro|BOKS|Stërvitje|Kualifikime|Xhiro e shpejtë|Me kohë|Drift|Përshpejtim|Seancë|Poz.|Piloti|Makina|Nr.|Koha e xhiros|Diferenca|E gjithë pista|Klasat|Ngjyrat|Auto|E panjohur|Të buta|Mesatare|Të forta|Për shi|Të ndërmjetme|Të thata|Radari|Klasifikimi|Errësimi|Harta|Fikse|Rrezja|Rrotullimi|Tejdukshmëria|Alarmi|Rishikimi|Regjistro|Faqja|Faqja tjetër|Faqja e mëparshme|Fshih|Lart|Poshtë|Zvogëlo|Rrit|Zbato|Mbaje shtypur për ta shfaqur|Rrethor|Timoni|Tasti|Veprimi|Shtyp një buton|Fshi|Anulo|Caktuar|Në përdorim|Gabim|Shiko prapa|Pamjet anësore|Normal|Anasjelltas|Tërhiq me maus|U krye|Turbullimi|Shkalla|Rivendos|Gara|Me dorë|Konsumi|Nevojiten|Rezervuari|Rezerva|Xhiro|Vetëm gjatë garës|Diferencat|Klasifikimi|Elektronika|Ndalimi në bokse|Harta e motorit|Frenimi me motor|Dritat|Fshirëset|Sinjali i kthimit|Kufizuesi i bokseve|Strategjia e bokseve|Shto karburant|Përbërja|Pa ndryshim|Krahu|Riparimi|Karroceria|Pezullimi|Motori|Kapja|Ajri|Era|Cilësimet e makinës|Ndezur|Fikur|Drejtimi i lëvizjes lart|Dukshmëria e rrjetës|Kthesë|Majtas|Djathtas|Koha totale|Intervali|Kamera|Profili|Llogaritësi|Vertikal|Burimi|Zyrtar|Lëvizje|Ngjyrat e klasave vlejnë vetëm në seanca me shumë klasa.|Pamja bllokohet te Elektronika dhe Strategjia e pit-stopit.|Shënim: të njëjtat butona për MFD dhe për të parë përreth|Gara (min) × 60 ÷ Kualifikime / Më e mira (s) = Xhirot|Xhirot: Rrumbullakos lart (+1: Auto / Me dorë)|Xhirot × Konsumi (L/Xhiro) = Karburanti (L) · Rrumbullakos lart|Përditësim i disponueshëm|Kontrollo për përditësime|Duke kontrolluar…|Versioni më i fundit|Kontrolli i përditësimeve dështoi|Versionet GitHub|Përditësimet OverTake|Punë boshe para nisjes|Cilësimet|Gjuha|Kontrast i lartë|Gjatë drejtimit, llogaritësi shfaqet vetëm në kualifikime.|Gamepad|Profilet|Ruaj renditjen aktuale|Ruaj si të ri|Shkruaj një emër të shkurtër.|Emri është në përdorim.|Fshi|Mbishkruaj|Zbato për këtë makinë|Rikthe renditjen fillestare të MyHud|Cakto si standard për makinat e reja|Makina të reja|Presioni i turbos|Forca e FFB|U ruajt|U zbatua|Të gjitha|(Opsionale) Përdor të njëjtët butona për të parë përreth dhe për të kontrolluar MFD-në.|Butoni i veçantë i kamerës ka përparësi për atë drejtim.|Përpara|Prapa|Telemetry|Majtas / djathtas|Lartësia|Para / prapa|Pjerrësia|Shpejtësia|Marshi|TAB · Vetëm MyHud|Madhësia e makinave",
  sk="sk|Slovenčina|Menu|Prvky|Skratky|Rozloženie|Palivo|Časy|Pozícia|Kolá|Stopky|Hodiny PC|Čas relácie|Trať|Budíky|Pedále|Rozdelenie brzdnej sily|Obrátiť spojku|Pneumatiky|Brzdy|Tlak|Teplota|Cieľ|Plyn|Brzda|Spojka|Najlepšie|Posledné|Odhad|KOLÁ|Palivo/kolo|BOX|Tréning|Kvalifikácia|Rýchle kolo|Časovka|Drift|Šprint|Relácia|Poz.|Jazdec|Auto|Č.|Čas kola|Rozdiel|Celá trať|Triedy|Farby|Auto|Neznáma|Mäkké|Stredné|Tvrdé|Dažďové|Prechodné|Suché|Radar|Poradie|Stmavenie|Mapa|Pevná|Dosah|Otočenie|Priehľadnosť|Výstraha|Záznam|Uložiť|Strana|Ďalšia strana|Predchádzajúca strana|Skryť|Hore|Dole|Znížiť|Zvýšiť|Použiť|Zobraziť pri podržaní|Okrúhly|Volant|Kláves|Funkcia|Stlač tlačidlo|Vymazať|Zrušiť|Priradené|Už obsadené|Chyba|Pohľad dozadu|Pohľad do strán|Normálne|Obrátene|Presúvať myšou|Hotovo|Rozmazanie|Mierka|Obnoviť|Preteky|Ručne|Spotreba|Potrebné palivo|Nádrž|Rezerva|Kolo|Len počas jazdy|Odstupy|Celkové poradie|Elektronika|Zastávka v boxoch|Mapa motora|Brzdenie motorom|Svetlá|Stierače|Smerovka|Obmedzovač v boxoch|Stratégia boxov|Doplniť palivo|Zmes|Bez zmeny|Krídlo|Oprava|Karoséria|Zavesenie|Motor|Priľnavosť|Vzduch|Vietor|Nastavenia auta|Zap.|Vyp.|Smer jazdy nahor|Krytie mriežky|Zákruta|Vľavo|Vpravo|Celkový čas|Odstup|Kamera|Profil|Kalkulačka|Zvislo|Zdroj|Oficiálne|Posun|Farby tried platia iba v reláciách s viacerými triedami.|Pohľad je blokovaný v elektronike a stratégii boxov.|Poznámka: rovnaké tlačidlá pre MFD a rozhliadanie sa|Preteky (min) × 60 ÷ Kvalifikácia / Najlepšie (s) = Kolá|Kolá: Zaokrúhli nahor (+1: Auto / Ručne)|Kolá × Spotreba (L/Kolo) = Palivo (L) · Zaokrúhli nahor|Dostupná aktualizácia|Skontrolovať aktualizácie|Kontrola…|Aktuálna verzia|Kontrola aktualizácií zlyhala|Vydania GitHub|Aktualizácie OverTake|Voľnobeh pred štartom|Nastavenia|Jazyk|Vysoký kontrast|Počas jazdy je kalkulačka viditeľná iba v kvalifikácii.|Gamepad|Predvoľby|Uložiť aktuálne rozloženie|Uložiť ako novú|Zadajte krátky názov.|Názov už existuje.|Vymazať|Prepísať|Použiť pre toto auto|Obnoviť pôvodné rozloženie MyHud|Nastaviť ako predvolené pre nové autá|Nové autá|Plniaci tlak|Sila FFB|Uložené|Použité|Všetko|(Voliteľné) Rovnakými tlačidlami sa môžete rozhliadať aj ovládať MFD.|Samostatné tlačidlo kamery má pre daný smer prednosť.|Vpredu|Vzadu|Telemetry|Do strán|Výška|Dopredu / dozadu|Sklon|Rýchlosť|Prevod|TAB · Iba MyHud|Veľkosť áut",
  sl="sl|Slovenščina|Meni|Gradniki|Bližnjice|Razpored|Gorivo|Časi|Položaj|Krogi|Štoparica|Ura računalnika|Čas seje|Steza|Merilniki|Pedala|Porazdelitev zaviranja|Obrni sklopko|Pnevmatike|Zavore|Tlak|Temperatura|Cilj|Plin|Zavora|Sklopka|Najboljši|Zadnji|Napoved|KR.|Gorivo/krog|BOKSI|Trening|Kvalifikacije|Hitri krog|Na čas|Drift|Pospeševanje|Seja|Pol.|Voznik|Avto|Št.|Čas kroga|Razlika|Celotna steza|Razredi|Barve|Samodejno|Neznan|Mehke|Srednje|Trde|Dežne|Vmesne|Suhe|Radar|Razvrstitev|Zatemnitev|Zemljevid|Fiksen|Doseg|Zasuk|Prosojnost|Opozorilo|Posnetek|Snemaj|Stran|Naslednja stran|Prejšnja stran|Skrij|Gor|Dol|Zmanjšaj|Povečaj|Uporabi|Drži za prikaz|Okrogel|Volan|Tipka|Dejanje|Pritisni gumb|Počisti|Prekliči|Dodeljeno|Že zasedeno|Napaka|Pogled nazaj|Stranski pogled|Običajno|Obrnjeno|Povleci z miško|Končano|Zameglitev|Merilo|Ponastavi|Dirka|Ročno|Poraba|Potrebno|Rezervoar|Rezerva|Krog|Samo med vožnjo|Razmiki|Skupni vrstni red|Elektronika|Postanek v boksih|Mapa motorja|Zaviranje z motorjem|Luči|Brisalci|Smernik|Omejevalnik v boksih|Strategija postankov|Dolij gorivo|Zmes|Brez menjave|Krilce|Popravilo|Karoserija|Vzmetenje|Motor|Oprijem|Zrak|Veter|Nastavitve vozila|Vklop|Izklop|Smer vožnje navzgor|Neprosojnost mreže|Zavoj|Levo|Desno|Skupni čas|Razmik|Kamera|Profil|Kalkulator|Navpično|Vir|Uradno|Drsenje|Barve razredov veljajo le v sejah z več razredi.|Pogled je blokiran v elektroniki in strategiji postanka.|Opomba: isti gumbi za MFD in za ogledovanje okoli|Dirka (min) × 60 ÷ Kvalifikacije / Najboljši (s) = Krogi|Krogi: Zaokroži navzgor (+1: Samodejno / Ročno)|Krogi × Poraba (L/Krog) = Gorivo (L) · Zaokroži navzgor|Na voljo je posodobitev|Preveri posodobitve|Preverjanje…|Najnovejša različica|Preverjanje posodobitev ni uspelo|Izdaje GitHub|Posodobitve OverTake|Prosti tek pred startom|Nastavitve|Jezik|Visok kontrast|Med vožnjo je kalkulator viden le v kvalifikacijah.|Igralni plošček|Predloge|Shrani trenutno postavitev|Shrani kot novo|Vnesite kratko ime.|Ime je že v uporabi.|Izbriši|Prepiši|Uporabi za ta avto|Obnovi privzeto postavitev MyHud|Nastavi kot privzeto za nove avtomobile|Novi avtomobili|Tlak turbine|Moč FFB|Shranjeno|Uporabljeno|Vse|(Neobvezno) Z istimi gumbi se lahko razgleduješ in upravljaš MFD.|Ločen gumb kamere ima prednost za izbrano smer.|Spredaj|Zadaj|Telemetry|Levo / desno|Višina|Naprej / nazaj|Nagib|Hitrost|Prestava|TAB · Samo MyHud|Velikost vozil",
  fi="fi|Suomi|Valikko|Osiot|Painikkeet|Asettelu|Polttoaine|Ajat|Sijoitus|Kierrokset|Sekuntikello|Tietokoneen kello|Jakson kello|Rata|Mittarit|Polkimet|Jarrutasapaino|Käännä kytkin|Renkaat|Jarrut|Paine|Lämpötila|Tavoite|Kaasu|Jarru|Kytkin|Paras|Viimeisin|Arvio|KRS|Polttoaine/krs|VARIKKO|Harjoitus|Aika-ajo|Nopea kierros|Kelloa vastaan|Driftaus|Kiihdytys|Jakso|Sija|Kuljettaja|Auto|Nro|Kierrosaika|Ero|Koko rata|Luokat|Värit|Auto|Tuntematon|Pehmeät|Keskikovat|Kovat|Sade|Välikeli|Kuiva|Tutka|Tulostaulu|Tummennus|Kartta|Kiinteä|Kantama|Kierto|Läpinäkyvyys|Varoitus|Uusinta|Tallenna|Sivu|Seuraava sivu|Edellinen sivu|Piilota|Ylös|Alas|Vähennä|Lisää|Käytä|Näytä pitämällä pohjassa|Pyöreä|Ratti|Näppäin|Toiminto|Paina painiketta|Tyhjennä|Peruuta|Määritetty|Jo käytössä|Virhe|Katso taakse|Sivunäkymät|Normaali|Käänteinen|Vedä hiirellä|Valmis|Sumennus|Skaala|Palauta|Kilpailu|Käsin|Kulutus|Tarve|Säiliö|Vara|Kierros|Vain ajon aikana|Aikaerot|Yhteistulos|Elektroniikka|Varikkokäynti|Moottorikartta|Moottorijarru|Valot|Pyyhkimet|Vilkku|Varikkorajoitin|Varikkostrategia|Lisättävä polttoaine|Seos|Ei vaihtoa|Siipi|Korjaus|Kori|Jousitus|Moottori|Pito|Ilma|Tuuli|Auton asetukset|Päällä|Pois|Ajosuunta ylös|Ruudukon peittävyys|Mutka|Vasemmalle|Oikealle|Kokonaisaika|Väli|Kamera|Profiili|Laskin|Pystysuora|Lähde|Virallinen|Vieritys|Luokkavärit toimivat vain moniluokkaisissa istunnoissa.|Katseenohjaus on estetty elektroniikka- ja varikkostrategiasivuilla.|Huomio: samat painikkeet MFD:lle ja ympärilleen katsomiseen|Kilpailu (min) × 60 ÷ Aika-ajo / Paras (s) = Kierrokset|Kierrokset: Pyöristä ylöspäin (+1: Auto / Käsin)|Kierrokset × Kulutus (L/Kierros) = Polttoaine (L) · Pyöristä ylöspäin|Päivitys saatavilla|Tarkista päivitykset|Tarkistetaan…|Ajan tasalla|Päivitysten tarkistus epäonnistui|GitHub-julkaisut|OverTake-päivitykset|Tyhjäkäynti ennen lähtöä|Asetukset|Kieli|Suuri kontrasti|Ajon aikana laskuri näkyy vain aika-ajossa.|Peliohjain|Profiilit|Tallenna nykyinen asettelu|Tallenna uutena|Anna lyhyt nimi.|Nimi on jo käytössä.|Poista|Korvaa|Käytä tässä autossa|Palauta MyHudin oletusasettelu|Aseta uusien autojen oletukseksi|Uudet autot|Ahtopaine|FFB-voimakkuus|Tallennettu|Käytössä|Kaikki|(Valinnainen) Voit katsella ympärillesi ja käyttää MFD:tä samoilla painikkeilla.|Erillinen kameranäppäin on ensisijainen kyseisessä suunnassa.|Edessä|Takana|Telemetry|Vasen / oikea|Korkeus|Eteen / taakse|Kallistus|Nopeus|Vaihde|TAB · Vain MyHud|Autojen koko",
  sv="sv|Svenska|Meny|Paneler|Knappar|Layout|Bränsle|Tider|Placering|Varv|Stoppur|Datorklocka|Passklocka|Bana|Mätare|Pedaler|Bromsbalans|Invertera koppling|Däck|Bromsar|Tryck|Temperatur|Mål|Gas|Broms|Koppling|Bästa|Senaste|Prognos|VARV|Bränsle/varv|DEPÅ|Träning|Kval|Snabbvarv|Tidkörning|Drift|Dragracing|Pass|Plats|Förare|Bil|Nr|Varvtid|Skillnad|Hela banan|Klasser|Färger|Auto|Okänd|Mjuka|Medel|Hårda|Regn|Mellan|Torrt|Radar|Ställning|Nedtoning|Karta|Fast|Räckvidd|Rotation|Genomskinlighet|Varning|Repris|Spela in|Sida|Nästa sida|Föregående sida|Dölj|Upp|Ner|Minska|Öka|Verkställ|Håll inne för att visa|Rund|Ratt|Tangent|Funktion|Tryck på en knapp|Rensa|Avbryt|Tilldelad|Redan upptagen|Fel|Titta bakåt|Sidovyer|Normal|Omvänd|Dra med musen|Klar|Oskärpa|Skala|Återställ|Lopp|Manuellt|Förbrukning|Behov|Tank|Reserv|Varv|Endast under körning|Avstånd|Totalt|Elektronik|Depåstopp|Motormapp|Motorbroms|Ljus|Vindrutetorkare|Blinkers|Depåbegränsare|Depåstrategi|Bränsle att fylla på|Gummiblandning|Inget byte|Vinge|Reparation|Kaross|Hjulupphängning|Motor|Grepp|Luft|Vind|Bilinställningar|På|Av|Körriktning uppåt|Rutnätets opacitet|Kurva|Vänster|Höger|Totaltid|Intervall|Kamera|Profil|Kalkylator|Vertikal|Källa|Officiell|Rulla|Klassfärger gäller bara i sessioner med flera klasser.|Blickstyrning är blockerad i Elektronik och Depåstrategi.|Obs: samma knappar för MFD och för att se sig omkring|Lopp (min) × 60 ÷ Kval / Bästa (s) = Varv|Varv: Avrunda uppåt (+1: Auto / Manuellt)|Varv × Förbrukning (L/Varv) = Bränsle (L) · Avrunda uppåt|Uppdatering tillgänglig|Sök efter uppdateringar|Söker…|Uppdaterad|Kunde inte söka efter uppdateringar|GitHub-versioner|OverTake-uppdateringar|Tomgång före start|Inställningar|Språk|Hög kontrast|Under körning visas kalkylatorn bara under kvalet.|Handkontroll|Profiler|Spara aktuell layout|Spara som ny|Ange ett kort namn.|Namnet används redan.|Ta bort|Skriv över|Använd för den här bilen|Återställ MyHud-standard|Använd som standard för nya bilar|Nya bilar|Laddtryck|FFB-styrka|Sparad|Tillämpad|Alla|(Valfritt) Använd samma knappar för att se dig omkring och styra MFD:n.|En separat kameraknapp har företräde i den riktningen.|Fram|Bak|Telemetry|Vänster / höger|Höjd|Framåt / bakåt|Lutning|Hastighet|Växel|TAB · Endast MyHud|Bilstorlek",
  tr="tr|Türkçe|Menü|Öğeler|Tuşlar|Düzen|Yakıt|Zamanlar|Sıra|Turlar|Kronometre|Bilgisayar saati|Seans saati|Pist|Göstergeler|Pedallar|Fren dengesi|Debriyajı ters çevir|Lastikler|Frenler|Basınç|Sıcaklık|Hedef|Gaz|Fren|Debriyaj|En iyi|Son|Tahmin|TUR|Yakıt/tur|PİT|Antrenman|Sıralama|Hızlı tur|Zamana karşı|Drift|Kalkış|Seans|Sıra|Sürücü|Araç|No.|Tur zamanı|Fark|Tüm pist|Sınıflar|Renkler|Otomatik|Bilinmiyor|Yumuşak|Orta|Sert|Yağmur|Geçiş|Kuru|Radar|Sıralama|Karartma|Harita|Sabit|Menzil|Döndürme|Şeffaflık|Uyarı|Tekrar|Kaydet|Sayfa|Sonraki sayfa|Önceki sayfa|Gizle|Yukarı|Aşağı|Azalt|Artır|Uygula|Göstermek için basılı tut|Yuvarlak|Direksiyon|Tuş|İşlev|Bir tuşa bas|Sil|İptal|Atandı|Zaten kullanımda|Hata|Arkaya bak|Yan görünümler|Normal|Ters|Fareyle sürükle|Bitti|Bulanıklık|Ölçek|Sıfırla|Yarış|Elle|Tüketim|Gereken|Depo|Yedek|Tur|Yalnızca canlı seansta|Farklar|Genel sıralama|Elektronik|Pit stop|Motor haritası|Motor freni|Farlar|Silecekler|Sinyal|Pit hız sınırı|Pit stratejisi|Eklenecek yakıt|Hamur|Değişiklik yok|Kanat|Onarım|Kaporta|Süspansiyon|Motor|Yol tutuşu|Hava|Rüzgâr|Araç ayarları|Açık|Kapalı|Sürüş yönü yukarı|Izgara opaklığı|Viraj|Sol|Sağ|Toplam süre|Aralık|Kamera|Profil|Hesaplayıcı|Dikey|Kaynak|Resmî|Kaydır|Sınıf renkleri yalnızca çok sınıflı seanslarda geçerlidir.|Elektronik ve Pit Stratejisi ekranlarında bakış engellenir.|Not: MFD ve etrafa bakma için aynı düğmeler|Yarış (min) × 60 ÷ Sıralama / En iyi (s) = Turlar|Turlar: Yukarı yuvarla (+1: Otomatik / Elle)|Turlar × Tüketim (L/Tur) = Yakıt (L) · Yukarı yuvarla|Güncelleme mevcut|Güncellemeleri denetle|Denetleniyor…|Güncel|Güncellemeler denetlenemedi|GitHub sürümleri|OverTake güncellemeleri|Start öncesi rölanti|Ayarlar|Dil|Yüksek karşıtlık|Sürüş sırasında hesap makinesi yalnızca sıralama turlarında görünür.|Oyun kolu|Profiller|Geçerli düzeni kaydet|Yeni olarak kaydet|Kısa bir ad girin.|Ad zaten kullanımda.|Sil|Üzerine yaz|Bu araca uygula|MyHud varsayılanını geri yükle|Yeni araçlar için varsayılan yap|Yeni araçlar|Turbo basıncı|FFB gücü|Kaydedildi|Uygulandı|Tümü|(İsteğe bağlı) Etrafa bakmak ve MFD'yi kontrol etmek için aynı düğmeleri kullanabilirsiniz.|O yöne özel kamera tuşu önceliklidir.|Ön|Arka|Telemetry|Sol / sağ|Yükseklik|İleri / geri|Eğim|Hız|Vites|TAB · Yalnızca MyHud|Araç boyutu",
  el="el|Ελληνικά|Μενού|Στοιχεία|Πλήκτρα|Διάταξη|Καύσιμα|Χρόνοι|Θέση|Γύροι|Χρονόμετρο|Ρολόι υπολογιστή|Χρόνος περιόδου|Πίστα|Όργανα|Πεντάλ|Κατανομή πέδησης|Αντιστροφή συμπλέκτη|Ελαστικά|Φρένα|Πίεση|Θερμοκρασία|Στόχος|Γκάζι|Φρένο|Συμπλέκτης|Καλύτερος|Τελευταίος|Πρόβλεψη|ΓΥΡ.|Καύσιμο/γύρο|ΠΙΤ|Δοκιμές|Κατατακτήριες|Γρήγορος γύρος|Χρονομέτρηση|Ντριφτ|Επιτάχυνση|Περίοδος|Θέση|Οδηγός|Αυτοκίνητο|Αρ.|Χρόνος γύρου|Διαφορά|Ολόκληρη πίστα|Κατηγορίες|Χρώματα|Αυτόματο|Άγνωστη|Μαλακά|Μεσαία|Σκληρά|Βροχής|Ενδιάμεσα|Στεγνά|Ραντάρ|Κατάταξη|Σκίαση|Χάρτης|Σταθερός|Εμβέλεια|Περιστροφή|Διαφάνεια|Προειδοποίηση|Επανάληψη|Εγγραφή|Σελίδα|Επόμενη σελίδα|Προηγούμενη σελίδα|Απόκρυψη|Πάνω|Κάτω|Μείωση|Αύξηση|Εφαρμογή|Κράτημα για εμφάνιση|Στρογγυλό|Τιμόνι|Πλήκτρο|Ενέργεια|Πατήστε κουμπί|Διαγραφή|Ακύρωση|Ανατέθηκε|Σε χρήση|Σφάλμα|Πίσω όψη|Πλευρικές όψεις|Κανονικά|Αντίστροφα|Σύρετε με το ποντίκι|Τέλος|Θόλωση|Κλίμακα|Επαναφορά|Αγώνας|Χειροκίνητα|Κατανάλωση|Απαιτούνται|Ρεζερβουάρ|Απόθεμα|Γύρος|Μόνο σε ζωντανή περίοδο|Διαφορές|Γενική κατάταξη|Ηλεκτρονικά|Στάση στα πιτ|Χάρτης κινητήρα|Πέδηση κινητήρα|Φώτα|Υαλοκαθαριστήρες|Φλας|Περιοριστής πιτ|Στρατηγική πιτ|Προσθήκη καυσίμου|Γόμα|Χωρίς αλλαγή|Αεροτομή|Επισκευή|Αμάξωμα|Ανάρτηση|Κινητήρας|Πρόσφυση|Αέρας|Άνεμος|Ρυθμίσεις αυτοκινήτου|Ενεργό|Ανενεργό|Κατεύθυνση κίνησης προς τα πάνω|Αδιαφάνεια πλέγματος|Στροφή|Αριστερά|Δεξιά|Συνολικός χρόνος|Διαφορά|Κάμερα|Προφίλ|Υπολογιστής|Κατακόρυφα|Πηγή|Επίσημο|Κύλιση|Τα χρώματα κατηγοριών ισχύουν μόνο σε περιόδους πολλών κατηγοριών.|Η θέα μπλοκάρεται στα Ηλεκτρονικά και στη Στρατηγική πιτ.|Σημείωση: τα ίδια κουμπιά για το MFD και για να κοιτάτε γύρω|Αγώνας (min) × 60 ÷ Κατατακτήριες / Καλύτερος (s) = Γύροι|Γύροι: Στρογγυλοποίηση προς τα πάνω (+1: Αυτόματο / Χειροκίνητα)|Γύροι × Κατανάλωση (L/Γύρος) = Καύσιμα (L) · Στρογγυλοποίηση προς τα πάνω|Διαθέσιμη ενημέρωση|Έλεγχος ενημερώσεων|Έλεγχος…|Ενημερωμένο|Αποτυχία ελέγχου ενημερώσεων|Εκδόσεις GitHub|Ενημερώσεις OverTake|Ρελαντί πριν την εκκίνηση|Ρυθμίσεις|Γλώσσα|Υψηλή αντίθεση|Κατά την οδήγηση, η αριθμομηχανή εμφανίζεται μόνο στις κατατακτήριες δοκιμές.|Χειριστήριο|Προφίλ|Αποθήκευση τρέχουσας διάταξης|Αποθήκευση ως νέο|Δώστε σύντομο όνομα.|Το όνομα χρησιμοποιείται ήδη.|Διαγραφή|Αντικατάσταση|Εφαρμογή σε αυτό το όχημα|Επαναφορά προεπιλογής MyHud|Ορισμός ως προεπιλογής για νέα οχήματα|Νέα οχήματα|Πίεση τούρμπο|Ένταση FFB|Αποθηκεύτηκε|Εφαρμόστηκε|Όλα|(Προαιρετικό) Χρησιμοποίησε τα ίδια κουμπιά για να κοιτάς γύρω σου και να χειρίζεσαι το MFD.|Το ξεχωριστό κουμπί κάμερας έχει προτεραιότητα για τη συγκεκριμένη κατεύθυνση.|Μπροστά|Πίσω|Telemetry|Αριστερά / δεξιά|Ύψος|Εμπρός / πίσω|Κλίση|Ταχύτητα|Σχέση|TAB · Μόνο MyHud|Μέγεθος οχημάτων",
  be="be|Беларуская|Меню|Элементы|Клавішы|Макет|Паліва|Час|Пазіцыя|Кругі|Секундамер|Гадзіннік ПК|Час сесіі|Траса|Прыборы|Педалі|Баланс тармазоў|Інвертаваць счапленне|Шыны|Тармазы|Ціск|Тэмпература|Аптымум|Газ|Тормаз|Счапленне|Найлепшы|Апошні|Прагноз|КРУГ|Паліва/круг|БОКСЫ|Трэніроўка|Кваліфікацыя|Хуткі круг|На час|Дрыфт|Драг|Сесія|Паз.|Кіроўца|Аўто|№|Час круга|Розніца|Уся траса|Класы|Колеры|Аўта|Невядомы|Мяккія|Сярэднія|Цвёрдыя|Дажджавыя|Прамежкавыя|Сухія|Радар|Табліца|Зацямненне|Карта|Нерухомая|Радыус|Паварот|Празрыстасць|Папярэджанне|Паўтор|Запісваць|Старонка|Наступная старонка|Папярэдняя старонка|Схаваць|Уверх|Уніз|Зменшыць|Павялічыць|Ужыць|Утрымліваць для паказу|Круглы|Руль|Клавіша|Дзеянне|Націсніце кнопку|Ачысціць|Скасаваць|Прызначана|Ужо занята|Памылка|Погляд назад|Погляд убок|Звычайна|Наадварот|Перацягнуць мышшу|Гатова|Размыццё|Маштаб|Скінуць|Гонка|Уручную|Выдатак|Патрэбна|Бак|Запас|Круг|Толькі падчас заезду|Інтэрвалы|Агульны залік|Электроніка|Піт-стоп|Карта рухавіка|Тармажэнне рухавіком|Фары|Шклоачышчальнікі|Паказальнік павароту|Абмежавальнік у боксах|Стратэгія піт-стопу|Даліць паліва|Склад шын|Без змен|Антыкрыло|Рамонт|Кузаў|Падвеска|Рухавік|Счапленне|Паветра|Вецер|Налады аўто|Укл.|Выкл.|Кірунак руху ўверх|Непразрыстасць сеткі|Паварот|Налева|Направа|Агульны час|Інтэрвал|Камера|Профіль|Калькулятар|Вертыкальна|Крыніца|Афіцыйна|Пракрутка|Колеры класаў дзейнічаюць толькі ў шматкласавых сесіях.|Агляд заблакаваны ў электроніцы і стратэгіі піт-стопу.|Заўвага: тыя ж кнопкі для MFD і агляду вакол|Гонка (min) × 60 ÷ Кваліфікацыя / Найлепшы (s) = Кругі|Кругі: Акругліць уверх (+1: Аўта / Уручную)|Кругі × Выдатак (L/Круг) = Паліва (L) · Акругліць уверх|Даступна абнаўленне|Праверыць абнаўленні|Праверка…|Актуальная версія|Не ўдалося праверыць абнаўленні|Выпускі GitHub|Абнаўленні OverTake|Халасты ход перад стартам|Налады|Мова|Высокая кантраснасць|Падчас руху калькулятар бачны толькі ў кваліфікацыі.|Геймпад|Профілі|Захаваць бягучы макет|Захаваць як новы|Увядзіце кароткую назву.|Назва ўжо існуе.|Выдаліць|Перазапісаць|Ужыць для гэтага аўто|Аднавіць стандартны макет MyHud|Зрабіць стандартным для новых аўто|Новыя аўто|Ціск наддуву|Сіла FFB|Захавана|Ужыта|Усё|(Неабавязкова) Карыстайцеся тымі ж кнопкамі для агляду і кіравання MFD.|Асобная кнопка камеры мае перавагу для гэтага кірунку.|Спераду|Ззаду|Telemetry|Улева / управа|Вышыня|Наперад / назад|Нахіл|Хуткасць|Перадача|TAB · Толькі MyHud|Памер аўто",
  bg="bg|Български|Меню|Елементи|Бутони|Подредба|Гориво|Времена|Позиция|Обиколки|Хронометър|Часовник на ПК|Време на сесията|Писта|Уреди|Педали|Баланс на спирачките|Обърни съединителя|Гуми|Спирачки|Налягане|Температура|Цел|Газ|Спирачка|Съединител|Най-добра|Последна|Прогноза|ОБ.|Гориво/об.|БОКС|Тренировка|Квалификация|Бърза обиколка|За време|Дрифт|Драг|Сесия|Поз.|Пилот|Кола|№|Време за обиколка|Разлика|Цяло трасе|Класове|Цветове|Авто|Неизвестен|Меки|Средни|Твърди|За дъжд|Междинни|За сухо|Радар|Класиране|Затъмняване|Карта|Неподвижна|Обхват|Завъртане|Прозрачност|Предупреждение|Повторение|Записвай|Страница|Следваща страница|Предишна страница|Скрий|Нагоре|Надолу|Намали|Увеличи|Приложи|Задръж за показване|Кръгъл|Волан|Клавиш|Действие|Натиснете бутон|Изчисти|Отказ|Зададено|Вече е заето|Грешка|Поглед назад|Поглед встрани|Нормално|Обратно|Премести с мишката|Готово|Размазване|Мащаб|Нулирай|Състезание|Ръчно|Разход|Необходимо|Резервоар|Резерв|Обиколка|Само на живо|Разлики|Общо класиране|Електроника|Питстоп|Карта на двигателя|Моторна спирачка|Фарове|Чистачки|Мигач|Ограничител в бокса|Стратегия за бокса|Добавяне на гориво|Смес|Без смяна|Крило|Ремонт|Каросерия|Окачване|Двигател|Сцепление|Въздух|Вятър|Настройки на колата|Вкл.|Изкл.|Посока на движение нагоре|Непрозрачност на мрежата|Завой|Наляво|Надясно|Общо време|Интервал|Камера|Профил|Калкулатор|Вертикално|Източник|Официално|Превъртане|Цветовете на класовете важат само в сесии с няколко класа.|Оглеждането е блокирано в Електроника и Стратегия за бокса.|Забележка: същите бутони за MFD и за оглеждане|Състезание (min) × 60 ÷ Квалификация / Най-добра (s) = Обиколки|Обиколки: Закръгли нагоре (+1: Авто / Ръчно)|Обиколки × Разход (L/Обиколка) = Гориво (L) · Закръгли нагоре|Налична актуализация|Провери за обновления|Проверка…|Актуална версия|Неуспешна проверка за обновления|Версии в GitHub|Обновления в OverTake|Празен ход преди старта|Настройки|Език|Висок контраст|По време на шофиране калкулаторът се вижда само в квалификацията.|Геймпад|Профили|Запази текущата подредба|Запази като нов|Въведете кратко име.|Името вече се използва.|Изтрий|Презапиши|Приложи за тази кола|Възстанови стандартната подредба на MyHud|Задай по подразбиране за нови коли|Нови коли|Турбо налягане|Сила на FFB|Запазено|Приложено|Всички|(По избор) Използвай едни и същи бутони за оглеждане и управление на MFD.|Отделният бутон за камерата има предимство за съответната посока.|Отпред|Отзад|Telemetry|Ляво / дясно|Височина|Напред / назад|Наклон|Скорост|Предавка|TAB · Само MyHud|Размер на колите",
  kk="kk|Қазақша|Мәзір|Бөліктер|Пернелер|Орналасу|Отын|Уақыт|Орын|Айналымдар|Секундомер|Компьютер сағаты|Сессия уақыты|Трасса|Аспаптар|Педальдар|Тежегіш теңгерімі|Іліністі кері бұру|Шиналар|Тежегіштер|Қысым|Температура|Мақсат|Газ|Тежегіш|Ілініс|Үздік|Соңғы|Болжам|АЙН.|Отын/айналым|БОКС|Жаттығу|Іріктеу|Жылдам айналым|Уақытқа жарыс|Дрифт|Үдеу|Сессия|Орын|Жүргізуші|Көлік|№|Айналым уақыты|Айырма|Толық трасса|Санаттар|Түстер|Авто|Белгісіз|Жұмсақ|Орташа|Қатты|Жаңбыр|Аралық|Құрғақ|Радар|Кесте|Күңгірттеу|Карта|Бекітілген|Ауқым|Бұру|Мөлдірлік|Ескерту|Қайталау|Жазу|Бет|Келесі бет|Алдыңғы бет|Жасыру|Жоғары|Төмен|Азайту|Арттыру|Қолдану|Көрсету үшін басып ұстау|Дөңгелек|Рөл|Перне|Әрекет|Түймені басыңыз|Өшіру|Бас тарту|Тағайындалды|Бос емес|Қате|Артқа қарау|Жанға қарау|Қалыпты|Кері|Тінтуірмен жылжыту|Дайын|Бұлыңғырлық|Масштаб|Қалпына келтіру|Жарыс|Қолмен|Шығын|Қажет|Бак|Қор|Айналым|Тек жарыс кезінде|Аралықтар|Жалпы есеп|Электроника|Пит-стоп|Қозғалтқыш картасы|Қозғалтқышпен тежеу|Шамдар|Әйнек тазалағыштар|Бұрылыс шамы|Пит шектегіші|Пит стратегиясы|Қосылатын отын|Қоспа|Өзгеріссіз|Қанат|Жөндеу|Шанақ|Аспа|Қозғалтқыш|Ілінісу|Ауа|Жел|Көлік баптаулары|Қос.|Өш.|Жүру бағыты жоғары|Тордың көрінуі|Бұрылыс|Солға|Оңға|Жалпы уақыт|Аралық|Камера|Профиль|Калькулятор|Тік|Дереккөз|Ресми|Айналдыру|Сынып түстері тек көпсыныпты сессияларда қолданылады.|Электроника мен пит стратегиясында камера бұғатталады.|Ескертпе: MFD және айналаға қарау үшін бірдей түймелер|Жарыс (min) × 60 ÷ Іріктеу / Үздік (s) = Айналымдар|Айналымдар: Жоғары қарай дөңгелектеу (+1: Авто / Қолмен)|Айналымдар × Шығын (L/Айналым) = Отын (L) · Жоғары қарай дөңгелектеу|Жаңарту қолжетімді|Жаңартуларды тексеру|Тексерілуде…|Соңғы нұсқа|Жаңартуларды тексеру сәтсіз аяқталды|GitHub шығарылымдары|OverTake жаңартулары|Старт алдындағы бос жүріс|Баптаулар|Тіл|Жоғары контраст|Жүріс кезінде калькулятор тек іріктеу кезеңінде көрінеді.|Геймпад|Профильдер|Ағымдағы орналасуды сақтау|Жаңа профильге сақтау|Қысқа атау енгізіңіз.|Бұл атау қолданыста.|Жою|Үстінен жазу|Осы көлікке қолдану|MyHud әдепкі орналасуын қалпына келтіру|Жаңа көліктер үшін әдепкі ету|Жаңа көліктер|Турбо қысымы|FFB күші|Сақталды|Қолданылды|Барлығы|(Міндетті емес) Айналаға қарау және MFD басқару үшін бірдей түймелерді пайдаланыңыз.|Осы бағытқа арналған бөлек камера түймесі басымдыққа ие.|Алда|Артта|Telemetry|Солға / оңға|Биіктік|Алға / артқа|Көлбеу|Жылдамдық|Беріліс|TAB · Тек MyHud|Көлік өлшемі",
  mk="mk|Македонски|Мени|Елементи|Кратенки|Распоред|Гориво|Времиња|Позиција|Кругови|Штоперица|Часовник на ПК|Време на сесија|Патека|Инструменти|Педали|Баланс на сопирачките|Обрати ја спојката|Гуми|Сопирачки|Притисок|Температура|Цел|Гас|Сопирачка|Спојка|Најдобар|Последен|Процена|КР.|Гориво/круг|БОКС|Тренинг|Квалификации|Брз круг|На време|Дрифт|Забрзување|Сесија|Поз.|Возач|Автомобил|Бр.|Време на круг|Разлика|Цела патека|Класи|Бои|Авто|Непозната|Меки|Средни|Тврди|Дождовни|Преодни|Суви|Радар|Пласман|Затемнување|Мапа|Фиксна|Досег|Ротација|Проѕирност|Предупредување|Снимка|Снимај|Страница|Следна страница|Претходна страница|Сокриј|Горе|Долу|Намали|Зголеми|Примени|Држи за приказ|Тркалезен|Волан|Копче|Дејство|Притисни копче|Избриши|Откажи|Доделено|Веќе зафатено|Грешка|Поглед назад|Страничен поглед|Нормално|Обратно|Повлечи со глувчето|Готово|Замаглување|Размер|Ресетирај|Трка|Рачно|Потрошувачка|Потребно|Резервоар|Резерва|Круг|Само во возење|Разлики|Вкупен пласман|Електроника|Стоп во бокс|Мапа на моторот|Моторно сопирање|Светла|Бришачи|Трепкач|Ограничувач во бокс|Стратегија за бокс|Додај гориво|Смеса|Без промена|Крило|Поправка|Каросерија|Суспензија|Мотор|Прилепување|Воздух|Ветер|Поставки на возилото|Вкл.|Искл.|Насока на возење нагоре|Непроѕирност на мрежата|Свиок|Лево|Десно|Вкупно време|Интервал|Камера|Профил|Калкулатор|Вертикално|Извор|Официјално|Лизгање|Боите на класите важат само во сесии со повеќе класи.|Погледот е блокиран во електроника и стратегија за бокс.|Забелешка: исти копчиња за MFD и за гледање наоколу|Трка (min) × 60 ÷ Квалификации / Најдобар (s) = Кругови|Кругови: Заокружи нагоре (+1: Авто / Рачно)|Кругови × Потрошувачка (L/Круг) = Гориво (L) · Заокружи нагоре|Достапно ажурирање|Провери за ажурирања|Проверка…|Најнова верзија|Проверката не успеа|Изданија на GitHub|Ажурирања на OverTake|Празен од пред стартот|Поставки|Јазик|Висок контраст|При возење калкулаторот се прикажува само во квалификациите.|Гејмпад|Профили|Зачувај го тековниот распоред|Зачувај како нов|Внесете кратко име.|Името веќе се користи.|Избриши|Презапиши|Примени на ова возило|Врати го почетниот распоред на MyHud|Постави како стандарден за нови возила|Нови возила|Турбо притисок|Јачина на FFB|Зачувано|Применето|Сите|(Изборно) Користи ги истите копчиња за да гледаш наоколу и да управуваш со MFD.|Посебното копче за камерата има предност за таа насока.|Напред|Назад|Telemetry|Лево / десно|Висина|Напред / назад|Наклон|Брзина|Брзински степен|TAB · Само MyHud|Големина на возилата",
  ru="ru|Русский|Меню|Виджеты|Клавиши|Макет|Топливо|Время|Позиция|Круги|Секундомер|Часы ПК|Время сессии|Трасса|Приборы|Педали|Баланс тормозов|Инвертировать сцепление|Шины|Тормоза|Давление|Температура|Оптимум|Газ|Тормоз|Сцепление|Лучший|Последний|Прогноз|КРУГ|Топливо/круг|БОКСЫ|Тренировка|Квалификация|Быстрый круг|На время|Дрифт|Драг|Сессия|Поз.|Пилот|Машина|№|Время круга|Разница|Вся трасса|Классы|Цвета|Авто|Неизвестный|Мягкие|Средние|Жёсткие|Дождевые|Промежуточные|Сухие|Радар|Таблица|Затемнение|Карта|Неподвижная|Радиус|Поворот|Прозрачность|Предупреждение|Повтор|Записывать|Страница|Следующая страница|Предыдущая страница|Скрыть|Вверх|Вниз|Уменьшить|Увеличить|Применить|Удерживать для показа|Круглый|Руль|Клавиша|Действие|Нажмите кнопку|Очистить|Отмена|Назначено|Уже занято|Ошибка|Вид назад|Вид по сторонам|Обычно|Наоборот|Перетащить мышью|Готово|Размытие|Масштаб|Сбросить|Гонка|Вручную|Расход|Требуется|Бак|Запас|Круг|Только во время заезда|Интервалы|Общий зачёт|Электроника|Пит-стоп|Карта двигателя|Торможение двигателем|Фары|Стеклоочистители|Поворотник|Лимитер на пит-лейне|Стратегия пит-стопа|Долить топливо|Состав шин|Без замены|Антикрыло|Ремонт|Кузов|Подвеска|Двигатель|Сцепление|Воздух|Ветер|Настройки машины|Вкл.|Выкл.|Направление движения вверх|Непрозрачность сетки|Поворот|Влево|Вправо|Общее время|Интервал|Камера|Профиль|Калькулятор|Вертикально|Источник|Официально|Прокрутка|Цвета классов действуют только в многоклассовых сессиях.|Обзор заблокирован в электронике и стратегии пит-стопа.|Примечание: одни и те же кнопки для MFD и обзора|Гонка (min) × 60 ÷ Квалификация / Лучший (s) = Круги|Круги: Округлить вверх (+1: Авто / Вручную)|Круги × Расход (L/Круг) = Топливо (L) · Округлить вверх|Доступно обновление|Проверить обновления|Проверка…|Актуальная версия|Не удалось проверить обновления|Выпуски GitHub|Обновления OverTake|Холостой ход перед стартом|Настройки|Язык|Высокая контрастность|Во время езды калькулятор виден только в квалификации.|Геймпад|Профили|Сохранить текущий макет|Сохранить как новый|Введите короткое имя.|Имя уже занято.|Удалить|Перезаписать|Применить к этой машине|Вернуть стандартный макет MyHud|Использовать по умолчанию для новых машин|Новые машины|Давление наддува|Сила FFB|Сохранено|Применено|Все|(Необязательно) Используйте одни и те же кнопки для обзора и управления MFD.|Отдельная кнопка камеры имеет приоритет для этого направления.|Спереди|Сзади|Telemetry|Влево / вправо|Высота|Вперёд / назад|Наклон|Скорость|Передача|TAB · Только MyHud|Размер машин",
  sr="sr|Српски|Мени|Елементи|Пречице|Распоред|Гориво|Времена|Позиција|Кругови|Штоперица|Сат рачунара|Време сесије|Стаза|Инструменти|Педале|Баланс кочница|Обрни квачило|Гуме|Кочнице|Притисак|Температура|Циљ|Гас|Кочница|Квачило|Најбољи|Последњи|Процена|КР.|Гориво/круг|БОКС|Тренинг|Квалификације|Брзи круг|На време|Дрифт|Убрзање|Сесија|Поз.|Возач|Ауто|Бр.|Време круга|Разлика|Цела стаза|Класе|Боје|Ауто|Непозната|Меке|Средње|Тврде|Кишне|Прелазне|Суве|Радар|Пласман|Затамњење|Мапа|Фиксна|Домет|Ротација|Провидност|Упозорење|Снимак|Сними|Страница|Следећа страница|Претходна страница|Сакриј|Горе|Доле|Смањи|Повећај|Примени|Држи за приказ|Округли|Волан|Тастер|Радња|Притисни дугме|Обриши|Откажи|Додељено|Заузето|Грешка|Поглед назад|Бочни погледи|Нормално|Обрнуто|Превуци мишем|Готово|Замућење|Размера|Врати поставке|Трка|Ручно|Потрошња|Потребно|Резервоар|Резерва|Круг|Само током вожње|Размаци|Укупни пласман|Електроника|Улазак у бокс|Мапа мотора|Кочење мотором|Светла|Брисачи|Мигавац|Ограничавач у боксу|Стратегија бокса|Додај гориво|Смеша|Без промене|Крило|Поправка|Каросерија|Вешање|Мотор|Приањање|Ваздух|Ветар|Подешавања возила|Укљ.|Искљ.|Смер вожње нагоре|Непрозирност мреже|Кривина|Лево|Десно|Укупно време|Размак|Камера|Профил|Калкулатор|Усправно|Извор|Званично|Померање|Боје класа важе само у сесијама са више класа.|Поглед је блокиран у електроници и стратегији бокса.|Напомена: исте тастере за MFD и поглед около себе|Трка (min) × 60 ÷ Квалификације / Најбољи (s) = Кругови|Кругови: Заокружи навише (+1: Ауто / Ручно)|Кругови × Потрошња (L/Круг) = Гориво (L) · Заокружи навише|Доступно ажурирање|Провери ажурирања|Провера…|Најновија верзија|Провера ажурирања није успела|GitHub издања|OverTake ажурирања|Празан ход пре старта|Подешавања|Језик|Висок контраст|Током вожње калкулатор је видљив само у квалификацијама.|Гејмпад|Профили|Сачувај тренутни распоред|Сачувај као нови|Унесите кратко име.|Име већ постоји.|Обриши|Препиши|Примени на овај ауто|Врати почетни распоред MyHud|Постави као подразумевано за нова возила|Нова возила|Притисак турбине|Јачина FFB-а|Сачувано|Примењено|Све|(Опционо) Истим тастерима можеш да гледаш око себе и управљаш MFD-ом.|Посебан тастер камере има предност за тај смер.|Спреда|Позади|Telemetry|Лево / десно|Висина|Напред / назад|Нагиб|Брзина|Степен преноса|TAB · Само MyHud|Величина возила",
  uk="uk|Українська|Меню|Елементи|Клавіші|Макет|Пальне|Час|Позиція|Кола|Секундомір|Годинник ПК|Час сесії|Траса|Прилади|Педалі|Баланс гальм|Інвертувати зчеплення|Шини|Гальма|Тиск|Температура|Оптимум|Газ|Гальмо|Зчеплення|Найкраще|Останнє|Прогноз|КІЛ|Пальне/коло|БОКСИ|Тренування|Кваліфікація|Швидке коло|На час|Дрифт|Драг|Сесія|Поз.|Пілот|Авто|№|Час кола|Різниця|Уся траса|Класи|Кольори|Авто|Невідомий|М’які|Середні|Тверді|Дощові|Проміжні|Сухі|Радар|Таблиця|Затемнення|Мапа|Нерухома|Дальність|Поворот|Прозорість|Попередження|Повтор|Записувати|Сторінка|Наступна сторінка|Попередня сторінка|Сховати|Вгору|Вниз|Зменшити|Збільшити|Застосувати|Утримувати для показу|Кругле|Кермо|Клавіша|Дія|Натисніть кнопку|Очистити|Скасувати|Призначено|Вже зайнято|Помилка|Погляд назад|Погляд убік|Звичайно|Навпаки|Перетягнути мишею|Готово|Розмиття|Масштаб|Скинути|Перегони|Вручну|Витрата|Потрібно|Бак|Запас|Коло|Лише під час заїзду|Інтервали|Загальний залік|Електроніка|Піт-стоп|Карта двигуна|Гальмування двигуном|Фари|Склоочисники|Покажчик повороту|Обмежувач у боксах|Стратегія піт-стопу|Долити пальне|Склад шин|Без змін|Антикрило|Ремонт|Кузов|Підвіска|Двигун|Зчеплення|Повітря|Вітер|Налаштування авто|Увімк.|Вимк.|Напрямок руху вгорі|Непрозорість сітки|Поворот|Ліворуч|Праворуч|Загальний час|Інтервал|Камера|Профіль|Калькулятор|Вертикально|Джерело|Офіційно|Прокручування|Кольори класів діють лише в багатокласових сесіях.|Огляд заблоковано в електроніці та стратегії піт-стопу.|Примітка: одні й ті самі кнопки для MFD та огляду|Перегони (min) × 60 ÷ Кваліфікація / Найкраще (s) = Кола|Кола: Округлити вгору (+1: Авто / Вручну)|Кола × Витрата (L/Коло) = Пальне (L) · Округлити вгору|Доступне оновлення|Перевірити оновлення|Перевірка…|Актуальна версія|Не вдалося перевірити оновлення|Випуски GitHub|Оновлення OverTake|Холостий хід перед стартом|Налаштування|Мова|Висока контрастність|Під час їзди калькулятор видно лише у кваліфікації.|Геймпад|Профілі|Зберегти поточний макет|Зберегти як новий|Введіть коротку назву.|Назва вже зайнята.|Видалити|Перезаписати|Застосувати до цього авто|Відновити стандартний макет MyHud|Зробити типовим для нових авто|Нові авто|Тиск наддуву|Сила FFB|Збережено|Застосовано|Усе|(Необов’язково) Використовуйте ті самі кнопки для огляду й керування MFD.|Окрема кнопка камери має пріоритет для цього напрямку.|Спереду|Ззаду|Telemetry|Ліворуч / праворуч|Висота|Вперед / назад|Нахил|Швидкість|Передача|TAB · Лише MyHud|Розмір авто",
  ka="ka|ქართული|მენიუ|ელემენტები|ღილაკები|განლაგება|საწვავი|დროები|ადგილი|წრეები|წამზომი|კომპიუტერის საათი|სესიის დრო|ტრასა|მაჩვენებლები|პედლები|მუხრუჭების ბალანსი|გადაბმულობის შებრუნება|საბურავები|მუხრუჭები|წნევა|ტემპერატურა|მიზანი|გაზი|მუხრუჭი|გადაბმულობა|საუკეთესო|ბოლო|პროგნოზი|წრე|საწვავი/წრე|ბოქსი|ვარჯიში|კვალიფიკაცია|სწრაფი წრე|დროზე რბოლა|დრიფტი|აჩქარება|სესია|ადგილი|მძღოლი|მანქანა|№|წრის დრო|სხვაობა|მთელი ტრასა|კლასები|ფერები|ავტო|უცნობი|რბილი|საშუალო|მაგარი|წვიმის|გარდამავალი|მშრალი|რადარი|ცხრილი|ჩაბნელება|რუკა|ფიქსირებული|რადიუსი|მობრუნება|გამჭვირვალობა|გაფრთხილება|გამეორება|ჩაწერა|გვერდი|შემდეგი გვერდი|წინა გვერდი|დამალვა|ზემოთ|ქვემოთ|შემცირება|გაზრდა|გამოყენება|საჩვენებლად გეჭიროთ|მრგვალი|საჭე|ღილაკი|მოქმედება|დააჭირეთ ღილაკს|წაშლა|გაუქმება|მინიჭებულია|უკვე დაკავებულია|შეცდომა|უკან გახედვა|გვერდზე გახედვა|ჩვეულებრივი|შებრუნებული|მაუსით გადატანა|მზადაა|დაბინდვა|მასშტაბი|აღდგენა|რბოლა|ხელით|ხარჯი|საჭიროა|ავზი|მარაგი|წრე|მხოლოდ პირდაპირ ეთერში|ინტერვალები|საერთო შედეგები|ელექტრონიკა|პიტსტოპი|ძრავის რუკა|ძრავით დამუხრუჭება|ფარები|მინასაწმენდები|მოსახვევის სიგნალი|პიტის შემზღუდველი|პიტის სტრატეგია|დასამატებელი საწვავი|ნაერთი|უცვლელად|ფრთა|შეკეთება|ძარა|საკიდარი|ძრავა|მოჭიდება|ჰაერი|ქარი|მანქანის პარამეტრები|ჩართ.|გამორთ.|მოძრაობის მიმართულება ზემოთ|ბადის გაუმჭვირვალობა|მოსახვევი|მარცხნივ|მარჯვნივ|საერთო დრო|ინტერვალი|კამერა|პროფილი|კალკულატორი|ვერტიკალურად|წყარო|ოფიციალური|გადახვევა|კლასების ფერები მხოლოდ მრავალკლასიან სესიებში მოქმედებს.|ხედვის მართვა დაბლოკილია ელექტრონიკისა და პიტის სტრატეგიის გვერდებზე.|შენიშვნა: ერთი და იგივე ღილაკები MFD-სა და გარშემო მოხედვისთვის|რბოლა (min) × 60 ÷ კვალიფიკაცია / საუკეთესო (s) = წრეები|წრეები: დამრგვალება ზემოთ (+1: ავტო / ხელით)|წრეები × ხარჯი (L/წრე) = საწვავი (L) · დამრგვალება ზემოთ|განახლება ხელმისაწვდომია|განახლებების შემოწმება|მოწმდება…|უახლესი ვერსია|განახლებების შემოწმება ვერ მოხერხდა|GitHub-ის გამოშვებები|OverTake-ის განახლებები|უქმი სვლა სტარტამდე|პარამეტრები|ენა|მაღალი კონტრასტი|მართვისას კალკულატორი მხოლოდ კვალიფიკაციის დროს ჩანს.|გეიმპადი|პროფილები|მიმდინარე განლაგების შენახვა|ახლად შენახვა|შეიყვანეთ მოკლე სახელი.|სახელი უკვე გამოიყენება.|წაშლა|გადაწერა|ამ მანქანაზე გამოყენება|MyHud-ის საწყისი განლაგების აღდგენა|ახალი მანქანებისთვის ნაგულისხმევად დაყენება|ახალი მანქანები|ტურბოს წნევა|FFB-ის ძალა|შენახულია|გამოყენებულია|ყველა|(სურვილისამებრ) გამოიყენეთ ერთი და იგივე ღილაკები გარშემო გასახედად და MFD-ის სამართავად.|ამ მიმართულებისთვის კამერის ცალკე ღილაკს აქვს უპირატესობა.|წინ|უკან|Telemetry|მარცხნივ / მარჯვნივ|სიმაღლე|წინ / უკან|დახრა|სიჩქარე|გადაცემა|TAB · მხოლოდ MyHud|მანქანის ზომა",
  hy="hy|Հայերեն|Մենյու|Տարրեր|Ստեղներ|Դասավորություն|Վառելիք|Ժամանակներ|Դիրք|Շրջաններ|Վայրկյանաչափ|Համակարգչի ժամ|Փուլի ժամանակ|Ուղեգիծ|Սարքեր|Ոտնակներ|Արգելակների բալանս|Շրջել կցորդիչը|Անվադողեր|Արգելակներ|Ճնշում|Ջերմաստիճան|Նպատակ|Գազ|Արգելակ|Կցորդիչ|Լավագույն|Վերջին|Կանխատեսում|ՇՐՋ.|Վառել./շրջ.|ԲՈՔՍ|Մարզում|Որակավորում|Արագ շրջան|Ժամանակով|Դրիֆթ|Արագացում|Սեսիա|Տեղ|Վարորդ|Մեքենա|Հմ.|Շրջանի ժամանակ|Տարբերություն|Ամբողջ ուղեգիծը|Դասեր|Գույներ|Ավտո|Անհայտ|Փափուկ|Միջին|Կոշտ|Անձրևային|Անցումային|Չոր|Ռադար|Աղյուսակ|Մգացում|Քարտեզ|Անշարժ|Շառավիղ|Պտույտ|Թափանցիկություն|Զգուշացում|Կրկնություն|Գրանցել|Էջ|Հաջորդ էջը|Նախորդ էջը|Թաքցնել|Վերև|Ներքև|Նվազեցնել|Ավելացնել|Կիրառել|Սեղմած պահել ցուցադրելու համար|Կլոր|Ղեկ|Ստեղն|Գործողություն|Սեղմեք կոճակը|Ջնջել|Չեղարկել|Նշանակված է|Արդեն զբաղված է|Սխալ|Հետ նայել|Կողային տեսք|Սովորական|Հակառակ|Տեղափոխել մկնիկով|Պատրաստ է|Լղոզում|Մասշտաբ|Վերակայել|Մրցավազք|Ձեռքով|Ծախս|Պահանջվում է|Բաք|Պահուստ|Շրջան|Միայն ընթացիկ մրցման ժամանակ|Միջակայքեր|Ընդհանուր|Էլեկտրոնիկա|Կանգառ|Շարժիչի քարտեզ|Շարժիչով արգելակում|Լույսեր|Ապակեմաքրիչներ|Թարթիչ|Արագության սահմանափակիչ|Կանգառի ռազմավարություն|Ավելացնել վառելիք|Խառնուրդ|Առանց փոփոխության|Թև|Վերանորոգում|Թափք|Կախոց|Շարժիչ|Կպչունություն|Օդ|Քամի|Մեքենայի կարգավորումներ|Միաց.|Անջ.|Շարժման ուղղությունը վերև|Ցանցի անթափանցություն|Շրջադարձ|Ձախ|Աջ|Ընդհանուր ժամանակ|Միջակայք|Տեսախցիկ|Պրոֆիլ|Հաշվիչ|Ուղղահայաց|Աղբյուր|Պաշտոնական|Ոլորում|Դասերի գույները գործում են միայն բազմադաս սեսիաներում։|Տեսադաշտն արգելափակված է էլեկտրոնիկայի և փիթ ռազմավարության էջերում։|Ծանոթություն. նույն կոճակները MFD-ի և շուրջը նայելու համար|Մրցավազք (min) × 60 ÷ Որակավորում / Լավագույն (s) = Շրջաններ|Շրջաններ: Կլորացնել դեպի վեր (+1: Ավտո / Ձեռքով)|Շրջաններ × Ծախս (L/Շրջան) = Վառելիք (L) · Կլորացնել դեպի վեր|Թարմացումը հասանելի է|Ստուգել թարմացումները|Ստուգվում է…|Վերջին տարբերակ|Չհաջողվեց ստուգել թարմացումները|GitHub թողարկումներ|OverTake թարմացումներ|Պարապ ընթացք մեկնարկից առաջ|Կարգավորումներ|Լեզու|Բարձր հակադրություն|Վարելիս հաշվիչը երևում է միայն որակավորման փուլում։|Գեյմփադ|Պրոֆիլներ|Պահել ընթացիկ դասավորությունը|Պահել որպես նոր|Մուտքագրեք կարճ անուն։|Անունն արդեն օգտագործվում է։|Ջնջել|Վերագրել|Կիրառել այս մեքենայի համար|Վերականգնել MyHud-ի սկզբնական դասավորությունը|Սահմանել լռելյայն նոր մեքենաների համար|Նոր մեքենաներ|Տուրբոյի ճնշում|FFB-ի ուժ|Պահված է|Կիրառված է|Բոլորը|(Ըստ ցանկության) Օգտագործեք նույն կոճակները շուրջը նայելու և MFD-ն կառավարելու համար։|Տվյալ ուղղության համար տեսախցիկի առանձին կոճակն առաջնահերթ է։|Առջևում|Հետևում|Telemetry|Ձախ / աջ|Բարձրություն|Առաջ / հետ|Թեքություն|Արագություն|Փոխանցում|TAB · Միայն MyHud|Մեքենայի չափ",
}
local telemetryLabels={
  az={"Əl əyləci","FFB aşağıdan yuxarı","Göstəricilərin sırası", "FFB zolağı","FFB qrafiki"},
  bs={"Ručna kočnica","FFB odozdo prema gore","Redoslijed indikatora", "FFB traka","FFB grafikon"},
  ca={"Fre de mà","FFB de baix a dalt","Ordre dels indicadors", "Barra FFB","Gràfic FFB"},
  cs={"Ruční brzda","FFB zdola nahoru","Pořadí ukazatelů", "Sloupec FFB","Graf FFB"},
  cnr={"Ručna kočnica","FFB odozdo nagore","Redoslijed indikatora", "FFB traka","FFB grafikon"},
  da={"Håndbremse","FFB nedefra og op","Rækkefølge", "FFB-søjle","FFB-graf"},
  de={"Handbremse","FFB von unten nach oben","Reihenfolge der Anzeigen", "FFB-Balken","FFB-Diagramm"},
  et={"Käsipidur","FFB alt üles","Näidikute järjestus", "FFB riba","FFB graafik"},
  en={"Handbrake","FFB from bottom up","Indicator order", "FFB bar","FFB graph"},
  es={"Freno de mano","FFB de abajo hacia arriba","Orden de indicadores", "Barra FFB","Gráfico FFB"},
  fr={"Frein à main","FFB de bas en haut","Ordre des indicateurs", "Barre FFB","Graphique FFB"},
  ga={"Coscán láimhe","FFB ón mbun aníos","Ord na dtáscairí", "Barra FFB","Graf FFB"},
  hr={"Ručna kočnica","FFB odozdo prema gore","Redoslijed pokazivača", "FFB traka","FFB grafikon"},
  is={"Handbremsa","FFB neðan frá og upp","Röð mæla", "FFB súla","FFB-graf"},
  it={"Freno a mano","FFB dal basso verso l’alto","Ordine indicatori", "Barra FFB","Grafico FFB"},
  la={"Frenum manuale","FFB ab imo sursum","Ordo indicum", "Columna FFB","Graphium FFB"},
  lv={"Rokasbremze","FFB no apakšas uz augšu","Indikatoru secība", "FFB josla","FFB grafiks"},
  lb={"Handbrems","FFB vun ënnen no uewen","Reiefolleg vun den Indicateuren", "FFB-Balken","FFB-Grafik"},
  lt={"Rankinis stabdys","FFB iš apačios į viršų","Indikatorių tvarka", "FFB juosta","FFB grafikas"},
  hu={"Kézifék","FFB alulról felfelé","Jelzők sorrendje", "FFB-oszlop","FFB-grafikon"},
  mt={"Brejk tal-idejn","FFB minn isfel għal fuq","Ordni tal-indikaturi", "Barra FFB","Grafika FFB"},
  nl={"Handrem","FFB van onder naar boven","Volgorde van indicatoren", "FFB-balk","FFB-grafiek"},
  no={"Håndbrems","FFB nedenfra og opp","Rekkefølge på indikatorer", "FFB-søyle","FFB-graf"},
  pl={"Hamulec ręczny","FFB od dołu do góry","Kolejność wskaźników", "Pasek FFB","Wykres FFB"},
  pt={"Travão de mão","FFB de baixo para cima","Ordem dos indicadores", "Barra FFB","Gráfico FFB"},
  ro={"Frână de mână","FFB de jos în sus","Ordinea indicatoarelor", "Bară FFB","Grafic FFB"},
  sq={"Frena e dorës","FFB nga poshtë lart","Renditja e treguesve", "Shiriti FFB","Grafiku FFB"},
  sk={"Ručná brzda","FFB zdola nahor","Poradie ukazovateľov", "Stĺpec FFB","Graf FFB"},
  sl={"Ročna zavora","FFB od spodaj navzgor","Vrstni red kazalnikov", "Stolpec FFB","Graf FFB"},
  fi={"Käsijarru","FFB alhaalta ylös","Ilmaisimien järjestys", "FFB-palkki","FFB-kuvaaja"},
  sv={"Handbroms","FFB nedifrån och upp","Indikatorernas ordning", "FFB-stapel","FFB-graf"},
  tr={"El freni","FFB aşağıdan yukarıya","Gösterge sırası", "FFB çubuğu","FFB grafiği"},
  el={"Χειρόφρενο","FFB από κάτω προς τα πάνω","Σειρά ενδείξεων", "Μπάρα FFB","Γράφημα FFB"},
  be={"Ручны тормаз","FFB знізу ўверх","Парадак індыкатараў", "Паласа FFB","Графік FFB"},
  bg={"Ръчна спирачка","FFB отдолу нагоре","Ред на индикаторите", "Лента FFB","Графика FFB"},
  kk={"Қол тежегіші","FFB төменнен жоғарыға","Индикаторлар реті", "FFB жолағы","FFB графигі"},
  mk={"Рачна сопирачка","FFB од долу нагоре","Редослед на индикаторите", "Лента FFB","Графикон FFB"},
  ru={"Ручной тормоз","FFB снизу вверх","Порядок индикаторов", "Полоса FFB","График FFB"},
  sr={"Ручна кочница","FFB одоздо нагоре","Редослед индикатора", "FFB трака","Графикон FFB"},
  uk={"Ручне гальмо","FFB знизу вгору","Порядок індикаторів", "Шкала FFB","Графік FFB"},
  ka={"ხელის მუხრუჭი","FFB ქვემოდან ზემოთ","ინდიკატორების რიგი", "FFB ზოლი","FFB გრაფიკი"},
  hy={"Ձեռքի արգելակ","FFB ներքևից վերև","Ցուցիչների հերթականություն", "FFB սանդղակ","FFB գրաֆիկ"},
}
local list={}
for _,id in ipairs({"az","bs","ca","cs","cnr","da","de","et","en","es","fr","ga","hr","is","it","la","lv","lb","lt","hu","mt","nl","no","pl","pt","ro","sq","sk","sl","fi","sv","tr","el","be","bg","kk","mk","ru","sr","uk","ka","hy"}) do
  list[#list+1]={id,data[id]:match('^[^|]+|([^|]+)')}
end
return setmetatable({list=list},{__index=function(self,key)
  if not data[key] then return nil end
  local dict,i={},1
  for value in data[key]:gmatch('[^|]+') do
    dict[fields[i]]=value
    i=i+1
  end
  dict.handbrake,dict.ffbBottom,dict.telOrder,dict.ffbBar,dict.ffbGraph=unpack(telemetryLabels[key])
  self[key]=dict
  return dict
end})

end)()
local T,M
local function useLanguage()
  T=L[cfg.language] or L.en
  if type(T.menu)~='string' then T=L.en end
  M=cfg.translateMFD and T or L.en
end
useLanguage()
-- IDs are never derived from translated labels. DWrite supports non-Latin
-- scripts without depending on the current CSP ImGui font atlas.
local D={menuScale=1,font='Segoe UI:@System',white=rgbm(1,1,1,1)}
function D.fit(str,size,w)
  if ui.measureDWriteText then
    local x=ui.measureDWriteText(str,size).x
    if x>w and w>0 then return size*w/x end
  end
  return size
end
function D.caption(str,left,right,align)
  local a,b=ui.itemRectMin(),ui.itemRectMax()
  a=vec2(a.x+(left or 4)*D.menuScale,a.y)
  b=vec2(b.x-(right or 4)*D.menuScale,b.y)
  ui.dwriteDrawTextClipped(str,D.fit(str,15*D.menuScale,b.x-a.x),a,b,align or ui.Alignment.Center,ui.Alignment.Center,false,D.white)
end
D.accent=rgbm(.45,.68,.88,1)
D.dark=rgbm(.025,.073,.092,1)
D.tile=rgbm(.112,.155,.211,1)
D.hover=rgbm(.17,.255,.34,1)
D.muted=rgbm(.78,.84,.91,1)
D.selected=rgbm(.075,.235,.255,1)
function D.write(str,x,y,w,h,size,col,align)
  ui.dwriteDrawTextClipped(str,D.fit(str,size,w),vec2(x,y),vec2(x+w,y+h),align or ui.Alignment.Start,ui.Alignment.Center,false,col)
end
function D.nextShade()
  D.rowIndex=(D.rowIndex or 0)+1
  return D.rowIndex%2==0 and D.shadeB or D.shadeA
end
function D.btn(id,str,w,h,active)
  local k=D.menuScale
  local height=(D.inSettings and (D.bindShade and 25 or limit(h or 28,25,32)) or max(h or 28,27))*k
  local hit=ui.invisibleButton('##'..id,vec2(w,height))
  local a,b=ui.itemRectMin(),ui.itemRectMax()
  local picked=active or str:find('^•')
  str=str:gsub('^•%s*','')
  local hover=ui.itemHovered()
  ui.drawRectFilled(a,b,picked and D.tabFill or hover and D.hover or D.bindShade or D.tile,(D.inSettings and 2 or 5)*k)
  if picked then ui.drawRectFilled(vec2(a.x,b.y-2*k),b,D.accent) end
  if D.inSettings and (id=='edit' or id=='resetPanel' or id=='resetLayout') then
    local ico=ui.Icons and (id=='edit' and ui.Icons.Crosshair or ui.Icons.Undo)
    if ico and ui.measureDWriteText(str,14*k).x<w-58*k then
      local y=a.y+(height-16*k)*.5
      ui.drawIcon(ico,vec2(a.x+9*k,y),vec2(a.x+25*k,y+16*k),D.white)
    end
  end
  local empty=D.bindShade and (str=='+' or str=='—')
  local tint=empty and not hover and D.muted or D.white
  D.write(empty and (hover and '+' or '—') or str,a.x+5*k,a.y,w-10*k,height,(empty and 12 or D.inSettings and 14 or 15)*k,tint,ui.Alignment.Center)
  if hover and not id:match('^bind%d_') and ui.measureDWriteText(str,15*k).x>w-10*k then ui.setTooltip(str) end
  return hit
end
function D.text(str,w,c)
  if not w and D.width and ui.measureDWriteText(str,15*D.menuScale).x>D.width then
    local h=ui.measureDWriteText(str,15*D.menuScale,D.width).y
    ui.dwriteTextAligned(str,15*D.menuScale,ui.Alignment.Start,ui.Alignment.Center,vec2(D.width,h+5*D.menuScale),true,c or D.white)
    return
  end
  w=w or D.width
  local size=D.fit(str,15*D.menuScale,w)
  ui.dwriteTextAligned(str,size,ui.Alignment.Start,ui.Alignment.Center,vec2(w,24*D.menuScale),false,c or D.white)
  if size<14*D.menuScale and ui.itemHovered() then ui.setTooltip(str) end
end
function D.toggle(id,str,active,w)
  local k=D.menuScale
  w=w or D.width
  local h=(D.inSettings and id=="enabled" and 28 or 30)*k
  local hit=ui.invisibleButton('##'..id,vec2(w,h))
  local a,b=ui.itemRectMin(),ui.itemRectMax()
  local hover=ui.itemHovered()
  local shade=D.inSettings and id~='enabled' and D.nextShade()
  if hover or shade then ui.drawRectFilled(a,b,hover and D.hover or shade,2*k)
  elseif not D.inSettings then ui.drawRectFilled(a,b,active and D.selected or D.tile,5*k) end
  local x,y=b.x-18*k,a.y+h*.5
  ui.drawRectFilled(vec2(x-8*k,y-8*k),vec2(x+8*k,y+8*k),active and D.accent or D.edge,1)
  if active then
    ui.drawLine(vec2(x-5*k,y),vec2(x-1*k,y+4*k),D.white,2*k)
    ui.drawLine(vec2(x-1*k,y+4*k),vec2(x+5*k,y-4*k),D.white,2*k)
  else
    ui.drawRectFilled(vec2(x-6.5*k,y-6.5*k),vec2(x+6.5*k,y+6.5*k),D.field,1)
  end
  if str~="" then D.write(str,a.x+10*k,a.y,w-42*k,h,15*k,active and D.white or D.muted) end
  if hover then ui.setTooltip((str~='' and str..'  ·  ' or '')..(active and T.on or T.off)) end
  return hit
end
function D.panel(id)
  if id=='fuelPlan' then return T.fuel..' / '..T.calculator end
  if id=='replayDashLayout' then return T.dash or 'Instruments' end
  if id=='replayRelativeLayout' then return T.overall end
  if id=='replayPedalsLayout' then return T.pedals or 'Pedals' end
  if id=='replayMapLayout' then return T.map or 'Track map' end
  if id=='replaySessionLayout' then return T.session end
  if id=='replayInfoLayout' then return T.lap..' / '..T.turn end
  if id=='leds' then return 'LED / RPM' end
  if id=='traces' or id=='replayTracesLayout' then return T.traces end
  if id=='radar' then return T.radar end
  if id=='mfd' then return 'MFD' end
  if id=='tyres' or id=='replayTyresLayout' then return T.tyres..' / '..T.brakes end
  return T[id]
end
function D.action(id)
  if id=='lookLeft' then return T.lookLeft end
  if id=='lookRight' then return T.lookRight end
  if id=='lookBack' then return T.rear end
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
    local ps=cfg[b.id..'_pad']
    -- Older profiles used the wheel slot for CSP gamepad buttons.
    if ws:match('^P:%d+:%d+:PAD$') then
      if ps=='' then
        cfg[b.id..'_pad']=ws
        ps=cfg[b.id..'_pad']
      end
      if ps==ws then cfg[b.id..'_wheel']='' end
      ws=''
    end
    local pad,bit=ps:match('^P:(%d+):(%d+):PAD$')
    b.pad,b.padBit=tonumber(pad),tonumber(bit)
    b.padText=b.pad and ((b.pad+1)..' · '..(padNames[b.padBit+1] or '?')) or '+'
    local m,k=ks:match('^(%d+):(%d+)$')
    b.mod,b.key=tonumber(m),tonumber(k)
    b.keyText=b.key and (modNames[b.mod] or '')..keyLabel(b.key) or '—'
    local kind,idx,d,id=ws:match('^(%a):(%d+):(%d+):(.+)$')
    b.kind,b.idx,b.dir,b.guid=kind,tonumber(idx),tonumber(d),id
    if kind=='B' then b.wheelText='B '..(b.idx+1)
    elseif kind=='D' then b.wheelText='POV '..(b.idx+1)..' '..(dirs[b.dir+1] or '?')
    else b.wheelText='+' end
  end
  local function wheelDown(b)
    if not b.kind then return false end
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
    if self.pad then return T.gamepad..' '..self.padText end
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
        local camera={lookLeft=true,lookRight=true,lookBack=true}
        local navigation={up=true,down=true,less=true,more=true}
        local shared=(camera[b.name] and navigation[other.name]) or (navigation[b.name] and camera[other.name])
        if other~=b and not shared and cfg[other.id..suffix]==value then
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
  local function heldButtons(suffix)
    local hits={}
    if suffix=='_pad' then
      for p=0,7 do
        for d=0,15 do
          if ac.isGamepadButtonPressed(p,2^d) then hits[#hits+1]='P:'..p..':'..d..':PAD' end
        end
      end
      return hits
    end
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
      local hits=heldButtons(l.suffix)
      for _,id in ipairs(hits) do
        if not l.initial[id] then commit(profile,id) return end
      end
      l.initial={}
      for _,id in ipairs(hits) do l.initial[id]=true end
    end
  end
  function input.listening() return listening~=nil end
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
      local wheel=wheelDown(b)
      local pad=b.pad and ac.isGamepadButtonPressed(b.pad,2^b.padBit) or false
      local held=wheel or pad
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
      if b==profile.board and b.key==9 and b.mod==0 then
        -- Also detect a physical transition when CSP consumes the pressed event.
        local fresh=not ignore and not capture and match and not gui.superDown
          and not b.keyHeld and (keyEdge or keyDown)
        keyEdge=fresh
        if gui.superDown then keyDown=false end
        b.tabPress=fresh
        if not keyDown or blocked then b.tabHeld=false
        elseif fresh then b.tabHeld=true end
      elseif b==profile.board then b.tabPress,b.tabHeld=false,false end
      b.edge=not ignore and ((wheel and not b.prev) or (pad and not b.padHeld) or keyEdge) or false
      b.active=not ignore and (held or (keyDown and not capture))
      b.prev,b.padHeld=wheel,pad
      b.keyHeld=keyDown
    end
    return capturing
  end
  function input.stopHeld(profile)
    for _,b in pairs(profile) do b.blocked=true b.active=false b.edge=false end
  end
  function input.status()
    if not listening and noticeTTL<=0 then return end
    local k=D.menuScale
    local msg=not listening and noticeTTL>0 and notice or T.press..'   /   '..D.footer()
    local col=listening and D.accent or D.white
    local width=D.width-20*k
    local h=max(32*k,ui.measureDWriteText(msg,15*k,width).y+10*k)
    ui.dummy(vec2(D.width,h))
    local a,b=ui.itemRectMin(),ui.itemRectMax()
    ui.drawRectFilled(a,b,D.tile,4*k)
    ui.dwriteDrawTextClipped(msg,15*k,vec2(a.x+10*k,a.y),vec2(b.x-10*k,b.y),ui.Alignment.Start,ui.Alignment.Center,true,col)
  end
  -- Same fixed widths and item spacing for the pinned row and scrolling cells.
  function input.cell(text,w,heading,first)
    local k=D.menuScale
    local h=25*k
    ui.dummy(vec2(w,h))
    local a,b=ui.itemRectMin(),ui.itemRectMax()
    ui.drawRectFilled(a,b,heading and D.selected or D.bindShade or D.tile,2*k)
    local inset=(first and 8 or 3)*k
    D.write(text,a.x+inset,a.y,w-2*inset,h,(first and 14 or 15)*k,D.white,first and ui.Alignment.Start or ui.Alignment.Center)
    if ui.itemHovered() and ui.measureDWriteText(text,15*k).x>w-2*inset then ui.setTooltip(text) end
  end
  function input.columns()
    local w=floor(D.width-24*D.menuScale)
    input.bindingWidth=w
    input.deviceWidth=floor((w-24*D.menuScale)*.215)
    input.actionWidth=floor(w-24*D.menuScale-3*input.deviceWidth)
    input.cell(T.action,input.actionWidth,true,true)
    for _,text in ipairs({T.key,T.wheel,T.gamepad}) do
      ui.sameLine()
      input.cell(text,input.deviceWidth,true,false)
    end
  end
  local function field(b,suffix,label,w)
    local armed=listening and listening.button==b and listening.suffix==suffix
    if D.btn(b.id..suffix,armed and T.press or label,w,32,armed) then
      if armed then input.cancel() return end
      listening={button=b,suffix=suffix,timeout=12,initial={}}
      if suffix~='_key' then
        if suffix=='_wheel' then scanDevices() end
        for _,id in ipairs(heldButtons(suffix)) do listening.initial[id]=true end
      end
    end
    if ui.itemHovered() then
      local dev=b.guid and devices[b.guid]
      local extra=suffix=='_wheel' and b.kind and ('  /  '..(dev and dev.name or T.wheel..' — '..T.off)) or ''
      ui.setTooltip(D.action(b.name)..'  /  '..label..extra..'\n'..T.press..'   /   '..D.footer())
    end
  end
  function input.row(title,b)
    D.bindShade=D.nextShade()
    input.cell(title,input.actionWidth,false,true)
    ui.sameLine()
    field(b,'_key',b.keyText,input.deviceWidth)
    ui.sameLine()
    local offline=b.kind and not devices[b.guid]
    field(b,'_wheel',(offline and '! ' or '')..b.wheelText,input.deviceWidth)
    ui.sameLine()
    field(b,'_pad',b.padText,input.deviceWidth)
    D.bindShade=nil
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
  return allowed and not key.waitLook
end
local function sharedLook(allowed)
  local choice=sharedChoice()
  local back=wantLook(choice==1 and keys.up or choice==2 and keys.down or nil,allowed)
  local sides=sideChoice()
  local left=wantLook(sides==1 and keys.less or sides==2 and keys.more or nil,allowed)
  local right=wantLook(sides==1 and keys.more or sides==2 and keys.less or nil,allowed)
  local explicitBack=wantLook(keys.lookBack,allowed)
  local explicitLeft=wantLook(keys.lookLeft,allowed)
  local explicitRight=wantLook(keys.lookRight,allowed)
  if keys.lookBack:boundTo() then back=explicitBack end
  if keys.lookLeft:boundTo() then left=explicitLeft end
  if keys.lookRight:boundTo() then right=explicitRight end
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
local function replaying(sim) return sim.isReplayActive == true or sim.isReplayOnlyMode == true end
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
-- Separate player-only channel. Zero means no data in an older replay.
function P.forceStream(c,r,rep)
  r.ffbFinal=nil
  if not ac.ReplayStream or not ac.StructItem or (not rep and not cfg.record and not P.ffStream) then return end
  if P.ffStream==nil then
    local ok,stream=pcall(function()
      local T=ac.StructItem
      return ac.ReplayStream({T.key('MyHud.playerFFB.1'),force=T.uint16()},nil,2)
    end)
    P.ffStream=ok and stream or false
  end
  local st=P.ffStream
  if not st then return end
  if rep then
    if st.force>0 then r.ffbFinal=(st.force-32768)/32767 end
  else
    local f=c.ffbFinal
    st.force=cfg.record and c.physicsAvailable and type(f)=='number' and f==f
      and 32768+floor(limit(f,-1,1)*32767+.5) or 0
  end
end
-- Separate key keeps both older replay streams byte-compatible.
function P.handStream(c,r,rep)
  r.handbrake=nil
  if not ac.ReplayStream or not ac.StructItem or (not rep and not cfg.record and not P.hbStream) then return end
  if P.hbStream==nil then
    local ok,stream=pcall(function()
      local T=ac.StructItem
      return ac.ReplayStream({T.key('MyHud.playerHandbrake.1'),level=T.uint16()},nil,2)
    end)
    P.hbStream=ok and stream or false
  end
  local st=P.hbStream
  if not st then return end
  if rep then
    if st.level>0 then r.handbrake=(st.level-1)/65534 end
  else
    local x=c.handbrake
    st.level=cfg.record and type(x)=='number' and x>=0 and x<=1.001 and 1+floor(min(1,x)*65534+.5) or 0
  end
end
local function extra(sim,c,i,r)
  if i==0 then P.forceStream(c,r,replay) P.handStream(c,r,replay) end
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
  local racing=sim.isOnlineRace and not replay and sim.raceSessionType==ac.SessionType.Race
  if practice or racing then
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
    if offline then laps=max(laps,completed(car.sessionLapCount)) end
    local row=snapshot[i] or {sid=live.sessionID,laps=0,best=0}
    snapshot[i]=row
    row.laps=max(row.laps,laps)
    if e then row.hasOfficial=true; row.raceMode=e.raceMode end
    if e and valid(e.totalTimeMs) and e.totalTimeMs>(row.total or 0) then row.total=e.totalTimeMs end
    if valid(best) and (not valid(row.best) or best<row.best) then row.best=best end
  end
  local sess=ac.getSession(sim.currentSessionIndex)
  if (practice or racing or offline) and (not sess or sess.type and sess.type~=sim.raceSessionType) then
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
  if offline and type(ac.getCar)=='table' and ac.getCar.leaderboard then
    local function readRank(k) take(ac.getCar.leaderboard(k),nil) end
    for k=0,sim.carsCount-1 do pcall(readRank,k) end
  end
  return snapshot
end
local lastLB,lbSession,lbAge,lbType=-1e9,-1,0,nil
local finishes,age={},1
-- Only for a live online race. The session table can contain race totals and
-- zero PBs. Keep each finish separately, including equal lap times.
local race={inbox={},retired={},rp=(function()
-- MyHud
-- Read-only experimental Real Penalty client log integration.
local P={rows={},elapsed=0,offset=0,carry=''}
local function kind(s)
  s=s:lower()
  if s:find('stop%s*[&%-]?%s*go') or s:find('stop%s+and%s+go') or s:match('^sg[%s%d]*$') then return 'SG' end
  if s:find('drive[%s_%-]*through') or s:match('^dt%s*$') then return 'DT' end
  if s:find('dsq',1,true) or s:find('disqualif',1,true) then return 'DSQ' end
end
-- RP 4.09 logs local cuts by race lap, and local crossings by AC car index.
-- A warning rules a lap out. A logged crossing with no warning is inferred clean.
P.revision=0
local run,stamp,enabled,track,layout
local function resetRun()
  run=nil
  P.revision=P.revision+1
end
local function resetFile()
  resetRun()
  P.rows,P.path,P.offset,P.carry={},nil,0,''
  stamp,enabled,track,layout=nil,false,nil,nil
end
function P.newSession()
  P.elapsed=1
  resetRun()
end
local function raceLine(line)
  if line:find(' - Cutting - _read_settings - cutting enabled -',1,true) then enabled=true end
  if line:find(' - RP_Main - _reset_new_session',1,true) then
    resetRun()
    stamp=nil
  end
  local t=line:match(' %- RP_Main %- _new_session: (%d+)')
  if t then stamp=tonumber(t) end
  local session=line:match(' %- RP_Main %- New session: (%S+)')
  if session then
    resetRun()
    track,layout=nil,nil
    if session=='Race' and stamp and enabled then
      run={stamp=stamp,cuts={},finished={},remote={}}
    end
  end
  if not run then return end
  track=line:match(' %- RP_Main %- Track: (.+)$') or track
  layout=line:match(' %- RP_Main %- Track layout: (.+)$') or layout
  -- Remote warnings have no lap number. Only associate them with the
  -- next sequential AC crossing, using the exact client index and name.
  local car,name=line:match(' %- RP_Main %- Cutting warning %- car_id: (%d+) %- driver name: (.+)$')
  local index,count=line:match(' %- Cars_List %- _ac_update %- add AC lap %- car_id: (%d+) %- laps: (%d+)%s*$')
  if not car and not index then
    local slot,num=line:match(' %- Cars_List %- _ac_update %- add lap server count %- car_id: (%d+) %- laps: (%d+)%s*$')
    local entry=slot and run.remote[tonumber(slot)]
    if entry and entry.finished[tonumber(num)] then
      entry.confirmed=entry.confirmed or {}
      entry.confirmed[tonumber(num)]=true
      P.revision=P.revision+1
    end
  end
  local id=tonumber(car or index)
  if id and id>0 then
    local r=run.remote[id]
    if not r then
      r={cuts={},finished={},last=0}
      run.remote[id]=r
    end
    if name then
      if r.name and r.name~=name then r.ambiguous=true end
      r.name,r.pending=name,true
    else
      local n=tonumber(count)
      if n~=r.last then
        if n~=r.last+1 then r.ambiguous=true end
        if r.pending then r.cuts[n]=true end
        r.last,r.finished[n],r.pending=n,true,false
      end
    end
    P.revision=P.revision+1
    return
  end
  local cut=tonumber(line:match(' %- Cutting %- _ac_update %- Cutting warning .- %- Lap: (%d+)%s*$'))
  local lap=tonumber(line:match(' %- Cars_List %- _ac_update %- add AC lap %- car_id: 0 %- laps: (%d+)%s*$'))
  if cut or lap then
    if cut then run.cuts[cut]=true else run.finished[lap]=true end
    P.revision=P.revision+1
  end
end
function P.localRace(sim)
  if not run or not track or sim.raceSessionType~=ac.SessionType.Race then return end
  local now=sim.systemTime
  if not now or run.stamp<now-sim.time/1000-15 or run.stamp>now+5 then return end
  if ac.getTrackID and track~=ac.getTrackID() then return end
  local current=ac.getTrackLayout and ac.getTrackLayout()
  if current and current~='' and layout and layout~=current then return end
  return run
end
function P.line(line)
  raceLine(line)
  if line:find(' - RP_Main - New session:',1,true) or line:find(' - RP_Main - _reset_new_session',1,true) then P.rows={} return end
  local event,id,rest=line:match(' %- RP_Main %- (.-) %- car_id: (%d+) %- driver name: (.+)$')
  if not id then return end
  local name,detail=rest:match('^(.-) %- (.+)$')
  name=name or rest; detail=detail or ''
  id=tonumber(id)
  local k,remove
  if event:match('^DSQ for ') then k='DSQ'; name=rest
  elseif event=='New penalty' then k=kind(detail)
  elseif event=='New time penalty' then k='P'
  elseif event=='Penalty taken' or event=='Penalty cleared by RD' then k=kind(detail); remove=true
  elseif event=='Time penalty cleared by RD' then k='P'; remove=true end
  if not k then return end
  local r=P.rows[id]
  if not r or r.name~=name then r={name=name}; P.rows[id]=r end
  if k=='P' then
    if remove then
      r.seconds=nil
    else
      -- RP writes one "New time penalty" per award. Ignore the final race recap.
      local value,unit=detail:lower():match('^%s*%+?(%d+[.,]?%d*)%s*(%a*)%.?%s*$')
      local sec=value and tonumber((value:gsub(',','.')))
      if sec and sec>0 and (unit=='sec' or unit=='s' or unit=='seconds' or unit=='second' or unit=='')
          and (not r.P or r.seconds) then
        r.seconds=(r.seconds or 0)+sec
      else
        r.seconds=nil
      end
    end
  end
  if remove then r[k]=nil else r[k]=(r[k] or 0)+1 end
  if remove and k~='P' and k~='DSQ' then r[k]=nil end
end
local function latest(dir)
  local newest
  local function consider(name)
    if type(name)~='string' then return end
    name=name:match('[^/\\]+$')
    if name and name:match('^session_%d%d%d%d%d%d%d%d_%d%d%d%d%d%d%.log$') and (not newest or name>newest) then newest=name end
  end
  local files=io.scanDir(dir,'session_*.log',consider)
  if type(files)=='table' then for _,name in pairs(files) do consider(name) end end
  return newest and dir..'/'..newest
end
local function readMore(path)
  local size=io.fileSize and io.fileSize(path)
  if size and size==P.offset then return end
  if size and size>=0 and size<P.offset then resetFile() P.path=path end
  local chunk
  if io.open then
    local ok,f=pcall(io.open,path,'rb')
    if ok and f then
      local success,data=pcall(function()
        local len=f:seek('end')
        if len<P.offset then resetFile() P.path=path end
        assert(f:seek('set',P.offset))
        return f:read('*a')
      end)
      f:close()
      if success then chunk=data end
    end
  end
  if not chunk and io.load then
    local data=io.load(path)
    if not data then return end
    if #data<P.offset then resetFile() P.path=path end
    chunk=data:sub(P.offset+1)
  end
  if not chunk or #chunk==0 then return end
  local data=P.carry..chunk
  local last=0
  for line,pos in data:gmatch('([^\n]*)\n()') do P.line((line:gsub('\r$',''))); last=pos-1 end
  P.carry=data:sub(last+1)
  P.offset=P.offset+#chunk
end
function P.poll(sim,dt,rep)
  if rep or not sim.isOnlineRace then
    if P.path or run or next(P.rows) then resetFile() end
    P.elapsed=1
    return
  end
  P.elapsed=P.elapsed+dt
  local c=ac.getCar(0)
  local n=c and c.lapCount
  local crossed=n~=P.count
  P.count=n
  -- Python can flush the finish just after the Lua update. For a short
  -- period retry the current file only, without rescanning the directory.
  if crossed then P.retryUntil=sim.time+1500 end
  if P.elapsed<1 and not crossed then
    if run and P.path and n and n>0 and not run.finished[n]
        and sim.time<(P.retryUntil or 0) and P.elapsed>=(P.retryAt or 0) then
      P.retryAt=P.elapsed+.1
      pcall(readMore,P.path)
    end
    return
  end
  P.retryAt=.1
  P.elapsed=0
  pcall(function()
    local dir=ac.getFolder(ac.FolderID.Root)..'/apps/python/RealPenalty/logs'
    local path=latest(dir)
    if path~=P.path then resetFile() P.path=path end
    if path then readMore(path) end
  end)
end
function P.get(id,name)
  local r=P.rows[id]
  if not r or r.name~=name then return nil end
  return r.DSQ and 'DSQ' or r.SG and 'SG' or r.DT and 'DT' or r.P and (r.seconds and (tostring(r.seconds)..'s') or 'P') or nil
end
return P

end)()}
do
  -- At a grid change CSP can still expose the previous occupant's times.
  -- Only use this snapshot to reject stale data, never as a result.
  function race.retire(i,r,replaced)
    if not r then return end
    race.retired[i]={last=r.last,best=r.best,replaced=replaced~=false}
  end
  local function append(b,now)
    local lap={at=now}
    b.laps[#b.laps+1]=lap
    b.last,b.dirty=lap,true
    return lap
  end
  local function recent(lap,now)
    return lap and now-lap.at<2500
  end
  function race.queue(i,ms,legal,n,sim)
    local car=ac.getCar(i)
    if not car then return end
    local q=race.inbox[i] or {}
    race.inbox[i]=q
    q[#q+1]={n=completed(n),ms=ms,legal=legal,index=sim.currentSessionIndex,
      sid=car.sessionID,name=ac.getDriverName(i)}
  end
  local function event(b,e,now)
    local n=e.n>0 and e.n or nil
    local lap=n and b.events[n]
    if not lap and n then
      local known=b.counts[n]
      if known and not known.event and (not known.raw or known.raw==e.ms or recent(known,now)) then
        lap=known
      end
    end
    local last=b.last
    if not lap and last and not last.event and
        (recent(last,now) or last.raw==e.ms) and
        (not n or not last.n or last.n==n or last.sn==n) then lap=last end
    if not lap then
      -- A correction for an earlier lap must never replace LAST.
      if n and last and n<(last.id or last.n or 0) then
        lap={at=now}
        b.laps[#b.laps+1]=lap
      else lap=append(b,now) end
    end
    if n then b.events[n]=lap end
    lap.event,lap.id,lap.ms,lap.legal=true,n,e.ms,e.legal
    b.dirty=true
  end
  local function choose(b,r,i)
    -- The RP fallback must use the exact clean lap, including tied times.
    local best,ref=b.server,nil
    if i==0 and best then
      for _,lap in ipairs(b.laps) do
        if lap.points and (not b.rpSource or b.rpLap==lap) and (lap.ms==best or lap.raw==best) then
          ref=lap.points
          break
        end
      end
    end
    if r.official~=best then age=1 end
    r.official,r.best,r.approx=best,best or 0,false
    if i==0 then
      r.deltaProfile=r.deltaProfile or {}
      r.deltaProfile.ref=nil
      if ref then
        local pts={}
        -- The timer can reach the final millisecond just before spline wrap.
        for j,q in ipairs(ref) do
          if q[2]>=best then break end
          pts[j]=q
        end
        if #pts>10 and pts[#pts][1]>.8 then
          pts[#pts+1]={1,best}
          r.deltaProfile.ref={ms=best,points=pts}
        end
      end
    end
    b.dirty=false
  end

  -- Attach a trace to the finish it belongs to, never to a similar lap time.
  local function trace(b,c,now)
    local p,t=c.splinePosition,c.lapTimeMs
    if not p or not t or p<0 or p>1 then return end
    local a=b.trace
    if not a then
      a={p=p,t=t,points={{0,0}},whole=p<.05}
      b.trace=a
    end
    local wrap=a.p>.8 and p<.2
    local reset=t+1000<a.t
    if wrap then
      if a.whole and #a.points>10 and not a.wait then
        local lap=b.last
        if not recent(lap,now) or lap.points then lap=append(b,now) end
        lap.points,b.dirty=a.points,true
      end
      a.points,a.whole={{0,0}},true
      a.wait=not reset and not a.early and t>3000
      a.early=nil
    elseif reset then
      if a.p>.8 and p>.8 then
        a.early=true
      else
        a.points,a.whole,a.wait={{0,0}},p<.05,false
      end
    elseif p<a.p-.05 or p>a.p+.2 then a.whole=false end
    if c.isInPitlane then a.whole=false end
    local q=a.points[#a.points]
    if not a.early and not a.wait and p>q[1]+.002 and p<1 and t>=q[2] then
      a.points[#a.points+1]={p,t}
    end
    a.p,a.t=p,t
  end

  -- Read-only telemetry for online race BEST decisions. No driver names.
  local function value(x)
    if x==nil then return '-' end
    if x==false then return '0' end
    if x==true then return '1' end
    return tostring(x)
  end
  function race.diag(r,c,i,prev,n,info,sim,now,b,lap,run,board,useRP)
    local d=b.diag
    if not d then d={}; b.diag=d end
    local rp=race.activeRP
    if rp and i~=0 then rp=rp.remote[i] end
    local rpState=not race.activeRP and 'inactive' or not rp and 'no-slot'
      or i==0 and 'local' or rp.ambiguous and 'ambiguous' or not rp.name and 'no-name'
      or rp.name~=r.name and 'name-mismatch' or not rp.finished[1] and 'no-first-RP'
      or not b.counts[1] and 'no-first-AC' or n<rp.last and 'RP-ahead'
      or not run and 'unmatched' or 'matched'
    local raw=c.bestLapTimeMs
    local reason=b.inferred and b.inferredSource or board and 'AC-table' or useRP and (b.rpLap and 'RP' or 'RP-no-clean')
      or b.published and (b.server and 'AC-cache' or 'AC-cleared')
      or info and not info.raceMode and 'row-not-race'
      or not valid(raw) and 'no-car-best'
      or (n==0 and b.sn==0 and not (info and info.laps>0)) and 'no-count'
      or b.ignoreBest==raw and 'old-driver'
      or b.accepted~=raw and 'car-rejected' or 'car'
    local row=info and info.best
    local laps=info and info.laps
    local ms=lap and lap.ms
    local legal=lap and lap.legal
    local ev=lap and lap.event
    local id=lap and (lap.n or lap.id)
    local cut=rp and id and rp.cuts[id]
    local done=rp and id and rp.finished[id]
    local changed=d.n~=n or d.laps~=laps or d.sn~=b.sn or d.row~=row or d.raw~=raw
      or d.best~=r.best or d.reason~=reason or d.state~=rpState or d.last~=prev
      or d.ms~=ms or d.ev~=ev or d.legal~=legal or d.cut~=cut or d.done~=done
      or d.bad~=r.lastBad or d.pending~=r.pending or d.mode~=(info and info.raceMode)
    if not changed then return end
    if d.at and now-d.at<300 and d.best==r.best and d.n==n then return end
    d.at,d.n,d.laps,d.sn,d.row,d.raw,d.best=now,n,laps,b.sn,row,raw,r.best
    d.reason,d.state,d.last,d.ms,d.ev,d.legal=reason,rpState,prev,ms,ev,legal
    d.cut,d.done,d.bad,d.pending,d.mode=cut,done,r.lastBad,r.pending,info and info.raceMode
    local _,num=D.entry(r.name or '')
    if not num and ac.getDriverNumber then num=ac.getDriverNumber(i) end
    ac.log('[MyHud BEST] t='..value(now)..' session='..value(sim.currentSessionIndex)
      ..' slot='..i..' #'..value(num)..' lap='..n..' sessionLaps='..value(b.sn)
      ..' rowLaps='..value(laps)..' total='..value(info and info.total)..' mode='..value(d.mode)
      ..' row='..value(row)..' car='..value(raw)..' LAST='..value(prev)
      ..' finish='..value(ms)..' id='..value(id)..' callback='..value(ev)..' legal='..value(legal)
      ..' bad='..value(r.lastBad)..' pending='..value(r.pending)..' RP='..rpState
      ..' confirmed='..value(rp and rp.confirmed and id and rp.confirmed[id])..' done='..value(done)..' cut='..value(cut)..' rpBest='..value(b.rpLap and b.rpLap.ms)
      ..' reason='..reason..' HUD='..value(r.best))
  end
  function race.update(r,c,i,prev,n,info,sim,now)
    local b=r.race
    local sn=completed(c.sessionLapCount)
    if not b then
      b={laps={},counts={},events={},n=0,sn=0,dirty=true}
      r.race=b
      local old=race.retired[i]
      race.retired[i]=nil
      if old then b.ignoreBest,b.replaced=old.best,old.replaced end
      if valid(prev) and ((old and old.last==prev) or
          (n==0 and sn==0 and not (info and info.laps>0))) then
        b.prev,b.n,b.sn=prev,n,sn
      end
    end
    local inc=n>b.n or (n==0 and sn>b.sn)
    local changed=valid(prev) and prev~=b.prev
    local lap=b.last
    -- Ignore zero counters and transient zero LAST packets. Count, LAST and
    -- the callback can arrive in any order around the same crossing.
    if inc then
      if not recent(lap,now) or lap.n then
        lap=b.events[n] or append(b,now)
      end
      lap.n,lap.sn,b.dirty=n,sn,true
      if n>0 then b.counts[n]=lap end
      if not changed and valid(prev) and not lap.raw then lap.tie=prev end
    end
    if changed and (inc or b.prev or r.t or lap or (info and info.laps>0)) then
      local delayed=lap and lap.assumed and recent(lap,now)
      if not lap or (lap.raw and not inc and not delayed) or (not inc and not recent(lap,now) and lap.ms~=prev) then
        lap=append(b,now)
      end
      lap.raw,lap.tie,lap.assumed=prev,nil,nil
      b.prev=prev
      b.dirty=true
    end
    if n>b.n then b.n=n end
    if sn>b.sn then b.sn=sn end
    local queue=race.inbox[i]
    if queue then
      race.inbox[i]=nil
      for _,e in ipairs(queue) do
        if e.sid==r.sid and e.name==r.name and e.index==sim.currentSessionIndex then
          event(b,e,now)
        end
      end
    end
    lap=b.last
    if lap and not lap.event then
      -- If the count arrived first, do not attach the previous lap's time
      -- immediately. An actual tie has no change to the LAST field.
      if lap.tie and prev==lap.tie and now-lap.at>=350 then
        lap.raw,lap.tie,lap.assumed=prev,nil,true
      end
      if valid(lap.raw) and lap.raw==prev and
          (lap.ms~=prev or lap.legal~=c.isLastLapValid) then
        -- A validity flag can lead the next crossing by a network packet.
        -- Do not rewrite an older lap unless the change persists.
        lap.flagAt=lap.flagAt or now
        if not lap.ms or recent(lap,now) or now-lap.flagAt>=2500 then
          lap.ms,lap.legal=prev,c.isLastLapValid
          lap.flagAt,b.dirty=nil,true
        end
      else
        lap.flagAt=nil
      end
    end
    -- Match the active RP log by AC finish number, not by lap time.
    -- RP supplies cuts and crossings; AC supplies the measured milliseconds.
    local run=race.activeRP
    if run and i~=0 then
      run=run.remote[i]
      if run and (run.ambiguous or not run.name or run.name~=r.name or not run.finished[1]
          or not b.counts[1] or n<run.last) then run=nil end
    end
    local board=info and info.hasOfficial and valid(info.best)
    -- RP can report a crossing without a cut on an invalid opening lap.
    -- Remember a remote opening PB only when AC actually confirms its time.
    local first=i~=0 and b.counts[1]
    if first and valid(first.ms) and first.ms~=b.confirmedFirst and
        ((board and info.best==first.ms) or (not board and c.bestLapTimeMs==first.ms
          and c.bestLapTimeMs~=b.ignoreBest)) then
      b.confirmedFirst,b.dirty=first.ms,true
    end
    local result=b.server
    if b.rpSource then result=nil end
    if b.rpRun~=run or (run and (b.dirty or b.rpRevision~=race.rp.revision)) then
      b.rpRun,b.rpRevision,b.rpKnown,b.rpLap=run,race.rp.revision,false,nil
      if run then
        for _,finish in ipairs(b.laps) do
          local id=finish.n and finish.n>0 and finish.n or finish.id
          if id and valid(finish.ms) and (run.cuts[id] or run.finished[id]) then
            b.rpKnown=true
            if run.finished[id] and not run.cuts[id]
                and (i==0 or id~=1 or finish.ms==b.confirmedFirst) then
              local pick=b.rpLap
              if not pick or finish.ms<pick.ms or
                  (finish.ms==pick.ms and finish.points and not pick.points) then
                b.rpLap=finish
              end
            end
          end
        end
      end
      b.dirty=true
    end
    local useRP=not board and b.rpKnown==true
    if b.rpSource~=useRP then b.rpSource,b.dirty=useRP,true end
    if board then
      b.published=true
      result=info.best
    elseif useRP then
      -- A cut-only record deliberately returns no BEST.
      result=b.rpLap and b.rpLap.ms or nil
    elseif b.published then
      if info and info.hasOfficial then result=nil end
    elseif not info or info.raceMode then
      -- A totals-only race row has no PB yet. Only use a PB reported by AC,
      -- never promote a LAST or a callback time to BEST.
      local raw=c.bestLapTimeMs
      if valid(raw) and (n>0 or sn>0 or (info and info.laps>0)) then
        if raw~=b.ignoreBest or (lap and lap.ms==raw) then
          b.ignoreBest=nil
          if b.dirty or b.raw~=raw or b.run~=run or (run and b.rev~=race.rp.revision) then
            b.raw,b.run,b.rev=raw,run,race.rp.revision
            local rejected,accepted=false,false
            for _,finish in ipairs(b.laps) do
              if finish.ms==raw or finish.raw==raw then
                if finish.legal==true then accepted=true
                elseif finish.event or (i==0 and finish.legal==false) then rejected=true end
              end
            end
            if accepted or not rejected then
              if b.accepted~=raw then b.previous=b.accepted end
              b.accepted=raw
            elseif raw==b.accepted then
              b.accepted,b.previous=b.previous,nil
            end
          end
          result=b.accepted
        end
      end
    end
    if result~=b.server then b.server,b.dirty=result,true end
    if i==0 then
      trace(b,c,now)
      if ac.log and (b.reported~=result or b.reportCount~=n or b.reportCar~=c.bestLapTimeMs or b.reportRow~=(info and info.best)) then
        b.reported,b.reportCount,b.reportCar,b.reportRow=result,n,c.bestLapTimeMs,info and info.best
        ac.log(fmt('[MyHud] race lap=%d row=%s car=%s HUD=%s LAST=%s source=%s',n,tostring(b.reportRow),tostring(b.reportCar),tostring(result),tostring(prev),board and "AC" or useRP and "RP" or b.published and "AC-cache" or "car"))
      end
    end
    -- Only fill gaps for opponents. Never revive a withdrawn official PB,
    -- a cut-only RP verdict or a previous occupant's result.
    local eligible=i~=0 and not result and not useRP and not b.published and not b.replaced
    local remote=eligible and race.activeRP and race.activeRP.remote[i] or nil
    -- A remote callback can mark the actual car PB false and a non-PB true.
    -- An unnamed RP crossing confirms the lap number, not its validity.
    -- Never construct a PB from LAST alone. Recheck when AC publishes a PB
    -- after the callback, or when the RP log catches up.
    local anon=remote and not remote.name and not remote.ambiguous and remote.confirmed
        and remote.finished[1] and b.counts[1] and remote or nil
    local carPB=eligible and (anon or (not remote and info and not info.raceMode))
        and valid(c.bestLapTimeMs) and c.bestLapTimeMs~=b.ignoreBest and c.bestLapTimeMs or nil
    if b.anon~=anon or b.carPB~=carPB or (carPB and
        (b.dirty or b.anonRev~=race.rp.revision)) then
      b.anon,b.carPB,b.anonRev=anon,carPB,race.rp.revision
      b.inferred,b.inferredSource=nil,nil
      if carPB then
        for num,finish in pairs(b.counts) do
          if num<=n and (not finish.id or finish.id==num) and not finish.assumed
              and finish.ms==carPB then
            if anon and anon.confirmed[num] and anon.finished[num] and not anon.cuts[num] then
              b.inferred,b.inferredSource=carPB,'AC-car-RP-slot'
            elseif not anon and finish.event and finish.legal==true then
              b.inferred,b.inferredSource=carPB,'car-confirmed'
            end
          end
        end
      end
      b.dirty=true
    end
    if b.dirty then
      local oldBest=r.best
      choose(b,r,i)
      if b.inferred and not result then r.best=b.inferred end
      if oldBest~=r.best then age=1 end
    end
    lap=b.last
    if lap and valid(lap.ms) then
      r.last=lap.ms
      -- The BEST column cannot certify the validity of every slower lap.
      -- Do not colour an AC record invalid or a slower lap invalid by inference.
      local lapNo=lap.n and lap.n>0 and lap.n or lap.id
      local rejected=run and run.cuts[lapNo] or (not run and not b.published and lap.legal==false)
      r.lastBad=rejected==true and (useRP or r.last~=r.best)
      if anon and lap.event and not anon.cuts[lapNo] and lap.legal==false and not result then
        -- The remote callback alone cannot establish that a slower lap was invalid.
        r.lastBad=false
      end
      r.pending=r.last~=r.best and not r.lastBad and not (run and run.finished[lapNo])
    elseif not r.last then r.last=0 end
    if ac.log and not b.diagFailed then
      local ok=pcall(race.diag,r,c,i,prev,n,info,sim,now,b,lap,run,board,useRP)
      if not ok then
        b.diagFailed=true
        pcall(ac.log,'[MyHud BEST] diagnostic error slot='..i)
      end
    end
    return lap and lap.id or 0
  end
end

-- CSP 0.2.11 supplies a per-finish verdict. Older CSP builds expose only state flags.
if ac.onLapCompleted then
  ac.onLapCompleted(-1,function(i,ms,legal,_,n)
    if not replay and valid(ms) and type(legal)=='boolean' then
      local sim=ac.getSim()
      if sim.isOnlineRace and sim.raceSessionType==ac.SessionType.Race and not replaying(sim) then
        race.queue(i,ms,legal,n,sim)
      elseif i~=0 then finishes[i]={ms=ms,bad=not legal,n=n} end
    end
  end)
end
-- Personal laps are individual finishes. Only the player's confirmed laps can
-- improve BEST. AC's raw car and session best can include a provisional first lap.
local personal={}
do
  local playerQueue={}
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
      if not lap.ms and lap.same then lap.ms=lap.same end
      if valid(lap.ms) and lap.ms==prev then
        local flag=c.isLastLapValid
        if lap.flag~=flag then lap.flag,lap.flagAt=flag,now end
        if flag~=nil and lap.legal~=flag then
          lap.legal=flag
          rebuild()
        end
      end
    end
    book.n,book.prev=n,prev
    -- The built-in standings are authoritative for the local player.
    local official=info and info.hasOfficial and info.best or 0
    if valid(official) then
      book.best=official
      if lap and valid(lap.ms) and abs(lap.ms-official)<=1 then lap.legal=true end
    end
    r.official=valid(official) and official or nil
    r.last=lap and lap.ms or 0
    r.lastBad=lap and lap.legal==false or false
    r.pending=lap and lap.legal==nil or false
    r.flashUntil=lap and lap.legal==true and not lap.initial and lap.at+5000 or -1
    r.deltaLapUntil=lap and not lap.initial and valid(lap.ms) and lap.at+5000 or -1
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
  if not replay and next(results) then
    race.retired={}
    for i,r in pairs(results) do race.retire(i,r,false) end
  end
  bestInSession=nil
  finishes,age={},1
  results,lb,lastLB,lbSession,lbAge={},{},-1e9,-1,0
end
-- Keep a sampled profile of completed laps independently of CSP's raw PB.
local function updateDeltaProfile(r,c)
  local p,t,n=c.splinePosition,c.lapTimeMs,c.lapCount
  if not p or not t or not n then return end
  local a=r.deltaProfile
  if not a then
    a={p=p,t=t,n=n,points={{0,0}},complete=p<.05,finished={},pending={},prev=c.previousLapTimeMs}
    r.deltaProfile=a
  end
  local wrap=a.p>.8 and p<.2
  local reset=t+1000<a.t
  -- A spline wrap and timer reset can arrive on different frames.
  if wrap or (reset and not a.awaitReset and a.p>.8) then
    if a.complete and #a.points>10 then
      a.pending[#a.pending+1]={points=a.points,estimate=a.t+(reset and t or 0),prev=a.prev,n=a.n}
    end
    a.points,a.complete={{0,0}},true
    a.awaitReset=not reset
  elseif reset then
    if not a.awaitReset then a.complete=p<.05 end
    a.points={{0,0}}
    a.awaitReset=false
  end
  local ms=c.previousLapTimeMs
  for j=#a.pending,1,-1 do
    local q=a.pending[j]
    if valid(ms) and abs(ms-q.estimate)<2000 and (ms~=q.prev or n~=q.n or abs(ms-q.estimate)<=10) then
      q.points[#q.points+1]={1,ms}
      a.finished[#a.finished+1]={ms=ms,points=q.points}
      table.remove(a.pending,j)
    elseif n>q.n+2 then table.remove(a.pending,j) end
  end
  if not wrap and not reset and (p<a.p-.05 or p>a.p+.2) then a.complete=false end
  if c.isInPitlane then a.complete=false end
  local last=a.points[#a.points]
  if not a.awaitReset and p>=0 and p<=1 and p>last[1]+.002 and t>=last[2] then
    a.points[#a.points+1]={p,t}
  end
  a.p,a.t,a.n,a.prev=p,t,n,ms
  -- Never discard the reference because LAST is invalid or BEST is temporarily absent.
  if valid(r.best) and (not a.ref or abs(a.ref.ms-r.best)>10) then
    local match
    for _,lap in ipairs(a.finished) do
      if abs(lap.ms-r.best)<=10 and (not match or abs(lap.ms-r.best)<abs(match.ms-r.best)) then match=lap end
    end
    if match then a.ref=match end
  end
end
local function profileDelta(r,c)
  local a=r and r.deltaProfile
  local ref=a and a.ref
  if not ref then return nil end
  if r.race and (not valid(r.best) or ref.ms~=r.best) then return nil end
  -- If the official PB changes, do not mislabel an older profile as that PB.
  if valid(r.best) and abs(ref.ms-r.best)>10 then return nil end
  local p=c.splinePosition
  local pts=ref.points
  for j=2,#pts do
    local x,y=pts[j-1],pts[j]
    if p>=x[1] and p<=y[1] and y[1]>x[1] then
      return (c.lapTimeMs-x[2]-(y[2]-x[2])*(p-x[1])/(y[1]-x[1]))/1000
    end
  end
end

-- Isolated from the legacy timing and input layouts. One 60-byte frame
-- per physics car every sixth AC replay frame. Zero means no sample.
do
  local cache,keys={},{}
  local fields={'tyrePressure','tyreCoreTemperature','tyreInsideTemperature',
    'tyreMiddleTemperature','tyreOutsideTemperature','tyreOptimumTemperature','brakeTemperature'}
  for i=0,3 do
    keys[i]={}
    for j=1,7 do keys[i][j]='w'..i..'v'..j end
  end
  local function create(index)
    local T=ac.StructItem
    local schema={T.key('MyHud.tyres.1.'..index),valid=T.uint16(),compound=T.uint16()}
    for i=0,3 do for j=1,7 do schema[keys[i][j]]=T.uint16() end end
    return ac.ReplayStream(schema,nil,6)
  end
  local function stream(index)
    local entry=cache[index]
    if entry==nil and ac.ReplayStream and ac.StructItem then
      local ok,data=pcall(create,index)
      entry=ok and data and {data=data} or false
      cache[index]=entry
    end
    return entry
  end
  local function write(st,c)
    local compound=c.compoundIndex
    st.compound=compound and compound>=0 and compound<65534 and compound+1 or 0
    local any=false
    for i=0,3 do
      local wheel=c.wheels[i]
      for j=1,7 do
        local v=wheel and wheel[fields[j]]
        local n=0
        if type(v)=='number' and v==v then
          if j==1 then
            if v>0 and v<655 then n=floor(v*100+.5) end
          elseif v>-100 and v<3000 then n=floor((v+100)*10+.5) end
        end
        st[keys[i][j]]=n
        if j==1 and n>0 then any=true end
      end
    end
    if any then st.valid=65535 end
  end
  local lastTime,active
  function P.tyreTick(now,rep)
    if rep then lastTime=nil return false end
    if not cfg.record or not cfg.recordTyres then
      if active then
        for _,e in pairs(cache) do if e and e.last then e.data.valid=0 e.last=nil end end
        lastTime,active=nil,false
      end
      return false
    end
    if lastTime and now>=lastTime and now-lastTime<100 then return false end
    lastTime,active=now,true
    return true
  end
  function P.recordTyres(index,c,now)
    if not c or not c.physicsAvailable then
      local entry=cache[index]
      if entry and entry.last then entry.data.valid=0 entry.last=nil end
      return
    end
    local entry=stream(index)
    if not entry then return end
    entry.last=now
    entry.data.valid=0
    if not pcall(write,entry.data,c) then entry.data.valid=0 end
  end
  local sample={physicsAvailable=true,wheels={[0]={},{},{},{}}}
  function P.replayTyres(index)
    local entry=stream(index)
    local st=entry and entry.data
    if not st or st.valid~=65535 then return end
    sample.compoundIndex=st.compound-1
    for i=0,3 do
      local w=sample.wheels[i]
      for j=1,7 do
        local n=st[keys[i][j]]
        w[fields[j]]=n==0 and 0 or j==1 and n/100 or n/10-100
      end
      w.hasCore=st[keys[i][2]]>0
    end
    return sample
  end
end
local function lapsUpdate(sim,dt)
  local quickest
  local now=replay and sim.replayFrameMs>0 and sim.replayCurrentFrame*sim.replayFrameMs or sim.time
  if now<clockNow or lbSession~=sim.currentSessionIndex or lbType~=sim.raceSessionType then
    clearResults()
    lbSession,lbType=sim.currentSessionIndex,sim.raceSessionType
  end
  clockNow=now
  local tyreTick=P.tyreTick(now,replay)
  local online=sim.isOnlineRace and not replay
  local raceLive=online and sim.raceSessionType==ac.SessionType.Race
  race.activeRP=raceLive and race.rp.localRace(sim) or nil
  lbAge=lbAge+(dt or 0)
  local sync=not replay or now-lastLB>=100 or (not replay and lbAge>=.1)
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
        if raceLive and r then race.retire(i,r) end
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
      if raceLive then
        count=max(count,race.update(r,c,i,prev,observed,info,sim,now))
      elseif online then
        -- Practice and qualifying continue to use the official leaderboard.
        -- No confirmed Real Penalty verdict is exposed by the client interface.
        if sync and info then r.official=valid(info.best) and info.best or nil end
        r.best,r.approx=r.official or 0,false
        if changed or increment or crossed then r.onlineFinish=now end
        r.last=valid(prev) and prev or 0
        r.lastBad=false
        r.pending=true
        if valid(prev) and valid(r.best) and prev==r.best then
          r.pending=false
        elseif valid(prev) and valid(r.best) and prev<r.best and r.onlineFinish then
          r.lastBad=true; r.pending=false
        elseif i==0 and valid(prev) and c.isLastLapValid==false and r.onlineFinish then
          r.lastBad=true; r.pending=false
        end
        finishes[i]=nil
      elseif i==0 and not replay then
        personal.update(sim,c,r,observed,prev,info,now)
        r.best,r.approx=r.official or 0,false
      else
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
        if ai then
          -- The official session result is authoritative, even if a callback
          -- or the local validity flag disagrees with it.
          if info and info.hasOfficial then
            r.gameBest=valid(info.best) and info.best or 0
          end
          r.official=valid(r.gameBest) and r.gameBest or nil
        end
        r.best=r.official or 0
        if replay and not valid(r.best) and r.measuredBest then r.best,r.approx=r.measuredBest,true end
        if r.recorded and (i==0 or (sim.raceSessionType==ac.SessionType.Race and valid(r.savedBest))) then
          -- Remote live validity flags can disagree with the recorded verdict.
          -- Old remote streams with no PB still use the legacy fallback above.
          r.best,r.approx=r.savedBest,false
          r.last,r.lastBad=r.savedLast,r.savedBad
          if r.lastBad then r.flashUntil=-1 end
        end
      end
      if i==0 and not replay and not raceLive then updateDeltaProfile(r,c) end
      if valid(r.best) and (not quickest or r.best<quickest) then quickest=r.best end
      r.laps,r.count,r.p,r.prev,r.t=count,observed,pos,prev,now
      if tyreTick then P.recordTyres(i,c,now) end
      -- Record the same session results shown in the live standings.
      if not replay and (cfg.record or streams[floor(i/8)]) then
        if not pcall(extra,sim,c,i,r) then streams[floor(i/8)]=false end
      end
    else
      if tyreTick then P.recordTyres(i,nil,now) end
      if streams[floor(i/8)] and not replay then streams[floor(i/8)]['ok'..(i%8)]=0 end
      if raceLive then race.retire(i,results[i]) end
      results[i],lb[i],finishes[i],race.inbox[i]=nil,nil,nil,nil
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
  if value>=0 then return value end
  if id:sub(1,6)=='replay' and cfg.replayOpacity>=0 then return cfg.replayOpacity end
  return cfg.opacity
end
local normal,bold=D.font,D.font..';Weight=Bold'
local start,center,finish = ui.Alignment.Start,ui.Alignment.Center,ui.Alignment.End
local ox,oy,s,W,H,unit = 0,0,1,0,0,1
G.skin={pressure=color(255,255,190),red=color(225,0,0),select=color(211,0,0,.91),black=color(0,0,0),
  fast=color(0,178,0),purple=color(188,0,180),grey=color(188,188,188),pale=color(227,227,227),
  strip=color(136,136,136,.78),neutral=color(177,177,177,.8),dial=color(218,218,218,.32),
  highlight=color(255,255,255,.32),cyan=color(4,255,222),orange=color(255,149,0),cold=color(59,0,219)}
local function panel(id, h, widthOverride)
  G.panelID=id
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
  local panelUnit=id=='radar' and min(W/1920,H/1080)*limit(cfg.radarZoom,60,160)/100 or unit
  s = min(panelUnit*cfg[id..'Scale']/100, W/width, H/h)
  ox = (W-width*s)*limit(cfg[id..'X'],0,100)/100
  oy = (H-h*s)*limit(cfg[id..'Y'],0,100)/100
  if id=='board' and cfg.session then
    local offset=42*unit*cfg.sessionScale/100
    if cfg.sessionY==0 and cfg.boardY==53 and oy<offset then
      s=min(s,(H-offset-8)/h)
      ox=(W-width*s)*limit(cfg.boardX,0,100)/100
      oy=offset+4
    end
  end
  -- Keep the tyre block next to the instruments on ultrawide monitors.
  if id=='tyres' and not cfg.tyreFree and cfg.tyresX==77 and abs(cfg.dashX-99.3)<.01 and cfg.dash then
    ox=max(0,(W-368*unit*cfg.dashScale/100)*.993-26*unit-d[5]*s)
  end
  -- Keep individual anchors intact. Apply a common screen-space offset last.
  local prefix=id=='radar' and 'radarShift' or id:sub(1,6)=='replay' and 'repShift' or 'hudShift'
  ox=limit(ox+W*cfg[prefix..'X']/100,0,max(0,W-width*s))
  oy=limit(oy+H*cfg[prefix..'Y']/100,0,max(0,H-h*s))
  if editing then rects[#rects+1]={id=id,x=ox,y=oy,w=width*s,h=h*s} end
end
local function v(x,y) return vec2(ox+x*s,oy+y*s) end
local function box(x,y,w,h,c,r)
  if w>0 and h>0 then ui.drawRectFilled(v(x,y),v(x+w,y+h),c,(r or 0)*s) end
end
local function line(x,y,x2,y2,c,t) ui.drawLine(v(x,y),v(x2,y2),c,(t or 1)*s) end
-- Bitmap font metrics generated from the bundled Roboto Condensed fonts.
-- HUD calls never enter the DWrite text layout engine. Settings use system fonts.
do
  local atlas='hud-type.png'
  local regular,heavy={},{}
  local active=heavy
  local points={}
  local function glyphs(dst,metrics)
    for k,x,y,w,h,top,advance in metrics:gmatch('(%d+),(%d+),(%d+),(%d+),(%d+),(-?%d+),(%d+);') do
      x,y,w,h=tonumber(x),tonumber(y),tonumber(w),tonumber(h)
      dst[tonumber(k)]={w=w,h=h,top=tonumber(top),advance=tonumber(advance)/64,
        a=vec2(x/2048,y/1024),b=vec2((x+w)/2048,(y+h)/1024)}
    end
  end
  glyphs(regular,'32,2,2,7,0,0,448;33,13,2,8,23,-23,512;34,25,2,10,24,-24,640;35,39,2,18,23,-23,1152;36,61,2,16,29,-26,1024;37,81,2,20,23,-23,1280;38,105,2,18,23,-23,1088;39,127,2,6,24,-24,384;40,137,2,10,33,-26,640;41,151,2,10,33,-26,640;42,165,2,14,23,-23,896;43,183,2,16,19,-19,1024;44,203,2,6,8,-3,384;45,213,2,8,11,-11,512;46,225,2,8,4,-4,512;47,237,2,12,25,-23,768;48,253,2,16,23,-23,1024;49,273,2,16,23,-23,1024;50,293,2,16,23,-23,1024;51,313,2,16,23,-23,1024;52,333,2,16,23,-23,1024;53,353,2,16,23,-23,1024;54,373,2,16,23,-23,1024;55,393,2,16,23,-23,1024;56,413,2,16,23,-23,1024;57,433,2,16,23,-23,1024;58,453,2,7,18,-18,448;59,464,2,6,23,-18,384;60,474,2,14,17,-17,896;61,492,2,15,16,-16,960;62,511,2,15,17,-17,960;63,530,2,14,23,-23,896;64,548,2,25,29,-22,1600;65,577,2,18,23,-23,1152;66,599,2,17,23,-23,1088;67,620,2,18,23,-23,1152;68,642,2,18,23,-23,1152;69,664,2,16,23,-23,1024;70,684,2,15,23,-23,960;71,703,2,19,23,-23,1216;72,726,2,20,23,-23,1280;73,750,2,8,23,-23,512;74,762,2,15,23,-23,960;75,781,2,18,23,-23,1088;76,803,2,15,23,-23,960;77,822,2,24,23,-23,1536;78,850,2,20,23,-23,1280;79,874,2,19,23,-23,1216;80,897,2,18,23,-23,1152;81,919,2,19,27,-23,1216;82,942,2,17,23,-23,1088;83,963,2,17,23,-23,1088;84,984,2,17,23,-23,1088;85,1005,2,18,23,-23,1152;86,1027,2,18,23,-23,1152;87,1049,2,24,23,-23,1536;88,1077,2,18,23,-23,1152;89,1099,2,17,23,-23,1088;90,1120,2,17,23,-23,1088;91,1141,2,8,31,-26,512;92,1153,2,12,25,-23,768;93,1169,2,8,31,-26,512;94,1181,2,12,23,-23,768;95,1197,2,13,3,0,832;96,1214,2,10,24,-24,640;97,1228,2,15,17,-17,960;98,1247,2,16,24,-24,1024;99,1267,2,15,17,-17,960;100,1286,2,16,24,-24,1024;101,1306,2,15,17,-17,960;102,1325,2,10,24,-24,640;103,1339,2,16,24,-17,1024;104,1359,2,15,24,-24,960;105,1378,2,7,24,-24,448;106,1389,2,8,31,-24,448;107,1401,2,15,24,-24,896;108,1420,2,7,24,-24,448;109,1431,2,24,17,-17,1536;110,1459,2,16,17,-17,1024;111,1479,2,16,17,-17,1024;112,1499,2,16,24,-17,1024;113,1519,2,16,24,-17,1024;114,1539,2,10,17,-17,640;115,1553,2,15,17,-17,960;116,1572,2,9,21,-21,576;117,1585,2,15,17,-17,960;118,1604,2,14,17,-17,896;119,1622,2,21,17,-17,1344;120,1647,2,14,17,-17,896;121,1665,2,13,24,-17,832;122,1682,2,14,17,-17,896;123,1700,2,10,31,-25,640;124,1714,2,8,27,-23,512;125,1726,2,10,31,-25,640;126,1740,2,19,13,-13,1216;49824,1763,2,7,0,0,448;49825,1774,2,7,23,-17,448;49826,1785,2,15,24,-20,960;49827,1804,2,16,23,-23,1024;49828,1824,2,23,21,-20,1472;49829,1851,2,15,23,-23,960;49830,1870,2,8,27,-23,512;49831,1882,2,17,31,-23,1088;49832,1903,2,13,24,-24,832;49833,1920,2,25,23,-23,1600;49834,1949,2,13,23,-23,832;49835,1966,2,13,15,-15,832;49836,1983,2,16,13,-13,1024;49837,2003,2,8,11,-11,512;49838,2015,2,25,23,-23,1600;49839,2,54,13,23,-23,832;49840,19,54,12,23,-23,768;49841,35,54,15,20,-20,960;49842,54,54,11,23,-23,704;49843,69,54,11,23,-23,704;49844,84,54,10,24,-24,640;49845,98,54,16,24,-17,1024;49846,118,54,14,23,-23,896;49847,136,54,8,14,-14,512;49848,148,54,7,7,0,448;49849,159,54,11,23,-23,704;49850,174,54,13,23,-23,832;49851,191,54,13,15,-15,832;49852,208,54,20,23,-23,1280;49853,232,54,22,23,-23,1408;49854,258,54,22,23,-23,1408;49855,284,54,14,23,-17,896;50048,302,54,18,30,-30,1152;50049,324,54,18,30,-30,1152;50050,346,54,18,29,-29,1152;50051,368,54,18,29,-29,1152;50052,390,54,18,29,-29,1152;50053,412,54,18,30,-30,1152;50054,434,54,27,23,-23,1664;50055,465,54,18,30,-23,1152;50056,487,54,16,30,-30,1024;50057,507,54,16,30,-30,1024;50058,527,54,16,29,-29,1024;50059,547,54,16,29,-29,1024;50060,567,54,10,30,-30,512;50061,581,54,9,30,-30,512;50062,594,54,9,29,-29,512;50063,607,54,11,29,-29,512;50064,622,54,19,23,-23,1216;50065,645,54,20,29,-29,1280;50066,669,54,19,30,-30,1216;50067,692,54,19,30,-30,1216;50068,715,54,19,29,-29,1216;50069,738,54,19,29,-29,1216;50070,761,54,19,28,-28,1216;50071,784,54,15,18,-18,960;50072,803,54,19,26,-24,1216;50073,826,54,18,30,-30,1152;50074,848,54,18,30,-30,1152;50075,870,54,18,29,-29,1152;50076,892,54,18,29,-29,1152;50077,914,54,17,30,-30,1088;50078,935,54,16,23,-23,1024;50079,955,54,17,24,-24,1088;50080,976,54,15,25,-25,960;50081,995,54,15,25,-25,960;50082,1014,54,15,24,-24,960;50083,1033,54,15,24,-24,960;50084,1052,54,15,23,-23,960;50085,1071,54,15,25,-25,960;50086,1090,54,23,18,-18,1472;50087,1117,54,15,24,-17,960;50088,1136,54,15,25,-25,960;50089,1155,54,15,25,-25,960;50090,1174,54,15,24,-24,960;50091,1193,54,15,23,-23,960;50092,1212,54,10,25,-25,512;50093,1226,54,9,25,-25,512;50094,1239,54,9,24,-24,512;50095,1252,54,11,24,-24,512;50096,1267,54,16,25,-25,1024;50097,1287,54,16,24,-24,1024;50098,1307,54,16,25,-25,1024;50099,1327,54,16,25,-25,1024;50100,1347,54,16,24,-24,1024;50101,1367,54,16,24,-24,1024;50102,1387,54,16,23,-23,1024;50103,1407,54,16,19,-19,1024;50104,1427,54,16,21,-19,1024;50105,1447,54,15,25,-25,960;50106,1466,54,15,25,-25,960;50107,1485,54,15,24,-24,960;50108,1504,54,15,24,-24,960;50109,1523,54,13,32,-25,832;50110,1540,54,16,31,-24,1024;50111,1560,54,13,31,-24,832;50304,1577,54,18,28,-28,1152;50305,1599,54,15,23,-23,960;50306,1618,54,18,29,-29,1152;50307,1640,54,15,23,-23,960;50308,1659,54,18,30,-23,1152;50309,1681,54,15,24,-17,960;50310,1700,54,18,30,-30,1152;50311,1722,54,15,25,-25,960;50312,1741,54,18,29,-29,1152;50313,1763,54,15,24,-24,960;50314,1782,54,18,29,-29,1152;50315,1804,54,15,23,-23,960;50316,1823,54,18,29,-29,1152;50317,1845,54,15,24,-24,960;50318,1864,54,18,29,-29,1152;50319,1886,54,18,24,-24,1152;50320,1908,54,19,23,-23,1216;50321,1931,54,17,24,-24,1088;50322,1952,54,16,28,-28,1024;50323,1972,54,15,23,-23,960;50324,1991,54,16,29,-29,1024;50325,2011,54,15,23,-23,960;50326,2,106,16,29,-29,1024;50327,22,106,15,23,-23,960;50328,41,106,16,30,-23,1024;50329,61,106,15,24,-17,960;50330,80,106,16,29,-29,1024;50331,100,106,15,24,-24,960;50332,119,106,19,29,-29,1216;50333,142,106,16,31,-24,1024;50334,162,106,19,29,-29,1216;50335,185,106,16,30,-23,1024;50336,205,106,19,29,-29,1216;50337,228,106,16,30,-23,1024;50338,248,106,19,31,-23,1216;50339,271,106,16,34,-27,1024;50340,291,106,20,29,-29,1280;50341,315,106,15,29,-29,960;50342,334,106,20,23,-23,1280;50343,358,106,16,24,-24,1024;50344,378,106,10,29,-29,512;50345,392,106,10,24,-24,512;50346,406,106,10,28,-28,512;50347,420,106,10,23,-23,512;50348,434,106,10,29,-29,512;50349,448,106,10,24,-24,512;50350,462,106,8,31,-23,512;50351,474,106,8,32,-24,448;50352,486,106,8,29,-29,512;50353,498,106,8,17,-17,512;50354,510,106,23,23,-23,1472;50355,537,106,15,31,-24,960;50356,556,106,16,29,-29,960;50357,576,106,9,30,-23,512;50358,589,106,18,30,-23,1088;50359,611,106,15,31,-24,896;50360,630,106,16,17,-17,1024;50361,650,106,15,30,-30,960;50362,669,106,9,31,-31,448;50363,682,106,15,31,-23,960;50364,701,106,7,32,-24,448;50365,712,106,15,23,-23,960;50366,731,106,10,24,-24,640;50367,745,106,15,23,-23,960;50560,764,106,11,24,-24,704;50561,779,106,15,23,-23,960;50562,798,106,8,24,-24,512;50563,810,106,20,30,-30,1280;50564,834,106,16,25,-25,1024;50565,854,106,20,31,-23,1280;50566,878,106,16,25,-17,1024;50567,898,106,20,29,-29,1280;50568,922,106,16,24,-24,1024;50569,942,106,17,24,-24,1024;50570,963,106,19,30,-23,1216;50571,986,106,16,24,-17,1024;50572,1006,106,19,28,-28,1216;50573,1029,106,16,23,-23,1024;50574,1049,106,19,28,-28,1216;50575,1072,106,16,23,-23,1024;50576,1092,106,19,29,-29,1216;50577,1115,106,16,24,-24,1024;50578,1135,106,26,23,-23,1664;50579,1165,106,25,18,-18,1600;50580,1194,106,17,30,-30,1088;50581,1215,106,11,25,-25,640;50582,1230,106,17,31,-23,1088;50583,1251,106,10,25,-17,640;50584,1265,106,17,29,-29,1088;50585,1286,106,10,24,-24,640;50586,1300,106,17,30,-30,1088;50587,1321,106,15,25,-25,960;50588,1340,106,17,29,-29,1088;50589,1361,106,15,24,-24,960;50590,1380,106,17,30,-23,1088;50591,1401,106,15,24,-17,960;50592,1420,106,17,29,-29,1088;50593,1441,106,15,24,-24,960;50594,1460,106,17,30,-23,1088;50595,1481,106,10,28,-21,576;50596,1495,106,17,29,-29,1088;50597,1516,106,11,26,-26,640;50598,1531,106,17,23,-23,1088;50599,1552,106,9,21,-21,576;50600,1565,106,18,29,-29,1152;50601,1587,106,15,24,-24,960;50602,1606,106,18,28,-28,1152;50603,1628,106,15,23,-23,960;50604,1647,106,18,29,-29,1152;50605,1669,106,15,24,-24,960;50606,1688,106,18,30,-30,1152;50607,1710,106,15,25,-25,960;50608,1729,106,18,30,-30,1152;50609,1751,106,15,25,-25,960;50610,1770,106,18,29,-23,1152;50611,1792,106,15,24,-17,960;50612,1811,106,24,29,-29,1536;50613,1839,106,21,24,-24,1344;50614,1864,106,17,29,-29,1088;50615,1885,106,13,31,-24,832;50616,1902,106,17,29,-29,1088;50617,1923,106,17,30,-30,1088;50618,1944,106,14,25,-25,896;50619,1962,106,17,29,-29,1088;50620,1983,106,14,24,-24,896;50621,2001,106,17,29,-29,1088;50622,2022,106,14,24,-24,896;50623,2,158,9,24,-24,512;50831,15,158,19,23,-23,1216;50834,38,158,10,31,-24,640;50848,52,158,20,25,-25,1216;50849,76,158,17,19,-19,1024;50863,97,158,22,24,-24,1216;50864,123,158,18,18,-18,1152;51120,145,158,10,30,-23,512;51130,159,158,18,31,-31,1152;51131,181,158,15,26,-26,960;51132,200,158,27,30,-30,1664;51133,231,158,23,25,-25,1472;51134,258,158,19,33,-31,1216;51135,281,158,16,27,-25,1024;51352,301,158,17,31,-23,1088;51353,322,158,15,25,-17,960;51354,341,158,17,31,-23,1088;51355,362,158,9,29,-21,576;51383,375,158,9,24,-17,512;51609,388,158,15,18,-17,960;51900,407,158,6,24,-24,384;52102,417,158,14,24,-24,896;52103,435,158,13,24,-24,832;52105,452,158,13,23,-23,832;52120,469,158,14,23,-23,896;52121,487,158,8,24,-24,512;52122,499,158,11,25,-25,704;52123,514,158,8,8,-1,512;52124,526,158,14,24,-24,896;52125,544,158,12,24,-24,704;52147,560,158,8,6,0,512;52868,572,158,8,25,-25,512;52869,584,158,15,26,-26,960;52870,603,158,18,25,-25,1152;52871,625,158,8,14,-14,512;52872,637,158,19,25,-25,1088;52873,660,158,23,25,-25,1344;52874,687,158,12,26,-26,640;52876,703,158,21,25,-25,1280;52878,728,158,22,25,-25,1152;52879,754,158,20,25,-25,1216;52880,778,158,12,26,-26,640;52881,794,158,18,23,-23,1152;52882,816,158,17,23,-23,1088;52883,837,158,16,23,-23,1024;52884,857,158,20,23,-23,1280;52885,881,158,16,23,-23,1024;52886,901,158,17,23,-23,1088;52887,922,158,20,23,-23,1280;52888,946,158,19,23,-23,1216;52889,969,158,8,23,-23,512;52890,981,158,18,23,-23,1088;52891,1003,158,18,23,-23,1152;52892,1025,158,24,23,-23,1536;52893,1053,158,20,23,-23,1280;52894,1077,158,16,23,-23,1024;52895,1097,158,19,23,-23,1216;52896,1120,158,20,23,-23,1280;52897,1144,158,18,23,-23,1152;52899,1166,158,16,23,-23,1024;52900,1186,158,17,23,-23,1088;52901,1207,158,17,23,-23,1088;52902,1228,158,20,23,-23,1280;52903,1252,158,18,23,-23,1152;52904,1274,158,19,23,-23,1216;52905,1297,158,19,23,-23,1216;52906,1320,158,11,29,-29,512;52907,1335,158,17,29,-29,1088;52908,1356,158,16,25,-25,1024;52909,1376,158,15,25,-25,960;52910,1395,158,16,31,-25,1024;52911,1415,158,10,25,-25,640;52912,1429,158,15,26,-26,960;52913,1448,158,16,17,-17,1024;52914,1468,158,17,29,-23,1088;52915,1489,158,14,24,-17,896;52916,1507,158,16,24,-24,1024;52917,1527,158,15,17,-17,960;52918,1546,158,15,29,-23,960;52919,1565,158,16,23,-17,1024;52920,1585,158,16,23,-23,1024;52921,1605,158,10,17,-17,640;52922,1619,158,16,17,-17,1024;52923,1639,158,16,24,-24,1024;52924,1659,158,16,24,-17,1024;52925,1679,158,14,17,-17,896;52926,1697,158,14,29,-23,896;52927,1715,158,16,17,-17,1024;53120,1735,158,17,17,-17,1088;53121,1756,158,16,24,-17,1024;53122,1776,158,15,23,-17,960;53123,1795,158,16,17,-17,1024;53124,1815,158,15,17,-17,960;53125,1834,158,15,17,-17,960;53126,1853,158,20,24,-17,1280;53127,1877,158,16,24,-17,1024;53128,1897,158,20,24,-17,1280;53129,1921,158,23,17,-17,1472;53130,1948,158,11,23,-23,640;53131,1963,158,15,23,-23,960;53132,1982,158,16,25,-25,1024;53133,2002,158,15,25,-25,960;53134,2021,158,23,25,-25,1472;53137,2,210,16,23,-23,1024;53138,22,210,17,23,-23,960;53142,43,210,22,17,-17,1408;53376,69,210,16,30,-30,1024;53377,89,210,16,29,-29,1024;53378,109,210,21,23,-23,1344;53379,134,210,16,30,-30,1024;53380,154,210,19,23,-23,1216;53381,177,210,17,23,-23,1088;53382,198,210,8,23,-23,512;53383,210,210,11,29,-29,512;53384,225,210,15,23,-23,960;53385,244,210,30,23,-23,1920;53386,278,210,30,23,-23,1920;53387,312,210,23,23,-23,1472;53388,339,210,18,30,-30,1088;53389,361,210,20,30,-30,1280;53390,385,210,18,29,-29,1152;53391,407,210,20,29,-23,1280;53392,431,210,18,23,-23,1152;53393,453,210,18,23,-23,1152;53394,475,210,17,23,-23,1088;53395,496,210,16,23,-23,1024;53396,516,210,21,29,-23,1344;53397,541,210,16,23,-23,1024;53398,561,210,25,23,-23,1600;53399,590,210,17,23,-23,1088;53400,611,210,20,23,-23,1280;53401,635,210,20,29,-29,1280;53402,659,210,18,23,-23,1152;53403,681,210,20,23,-23,1280;53404,705,210,24,23,-23,1536;53405,733,210,20,23,-23,1280;53406,757,210,19,23,-23,1216;53407,780,210,20,23,-23,1280;53408,804,210,18,23,-23,1152;53409,826,210,18,23,-23,1152;53410,848,210,17,23,-23,1088;53411,869,210,18,23,-23,1152;53412,891,210,22,24,-23,1408;53413,917,210,18,23,-23,1152;53414,939,210,20,28,-23,1280;53415,963,210,19,23,-23,1216;53416,986,210,26,23,-23,1664;53417,1016,210,27,28,-23,1728;53418,1047,210,21,23,-23,1344;53419,1072,210,24,23,-23,1536;53420,1100,210,18,23,-23,1152;53421,1122,210,19,23,-23,1216;53422,1145,210,25,23,-23,1600;53423,1174,210,18,23,-23,1152;53424,1196,210,15,17,-17,960;53425,1215,210,16,24,-24,1024;53426,1235,210,16,17,-17,1024;53427,1255,210,12,17,-17,768;53428,1271,210,17,22,-17,1088;53429,1292,210,15,17,-17,960;53430,1311,210,21,17,-17,1344;53431,1336,210,14,17,-17,896;53432,1354,210,16,17,-17,1024;53433,1374,210,16,23,-23,1024;53434,1394,210,15,17,-17,960;53435,1413,210,16,17,-17,1024;53436,1433,210,21,17,-17,1344;53437,1458,210,16,17,-17,1024;53438,1478,210,16,17,-17,1024;53439,1498,210,16,17,-17,1024;53632,1518,210,16,24,-17,1024;53633,1538,210,15,17,-17,960;53634,1557,210,14,17,-17,896;53635,1575,210,13,24,-17,832;53636,1592,210,20,31,-24,1280;53637,1616,210,14,17,-17,896;53638,1634,210,17,22,-17,1088;53639,1655,210,15,18,-18,960;53640,1674,210,23,17,-17,1472;53641,1701,210,23,22,-17,1472;53642,1728,210,17,17,-17,1088;53643,1749,210,22,17,-17,1408;53644,1775,210,15,17,-17,960;53645,1794,210,15,17,-17,960;53646,1813,210,23,17,-17,1472;53647,1840,210,15,17,-17,960;53648,1859,210,15,25,-25,960;53649,1878,210,15,23,-23,960;53650,1897,210,15,31,-24,960;53651,1916,210,12,25,-25,768;53652,1932,210,15,17,-17,960;53653,1951,210,15,17,-17,960;53654,1970,210,7,24,-24,448;53655,1981,210,11,24,-24,512;53656,1996,210,8,31,-24,448;53657,2008,210,23,17,-17,1472;53658,2,262,24,17,-17,1536;53659,30,262,16,24,-24,1024;53660,50,262,15,25,-25,960;53661,69,262,16,25,-25,1024;53662,89,262,13,31,-24,832;53663,106,262,16,23,-17,1024;53664,126,262,24,23,-23,1536;53665,154,262,21,17,-17,1344;53666,179,262,19,23,-23,1152;53667,202,262,16,24,-24,960;53668,222,262,25,23,-23,1600;53669,251,262,21,17,-17,1344;53670,276,262,17,23,-23,1088;53671,297,262,15,17,-17,960;53672,316,262,24,23,-23,1536;53673,344,262,21,17,-17,1344;53674,369,262,24,23,-23,1536;53675,397,262,21,18,-18,1344;53676,422,262,31,23,-23,1984;53677,457,262,27,18,-18,1728;53678,488,262,15,37,-30,960;53679,507,262,14,31,-24,896;53680,525,262,19,23,-23,1216;53681,548,262,20,24,-17,1280;53682,572,262,19,23,-23,1216;53683,595,262,16,17,-17,1024;53684,615,262,18,23,-23,1152;53685,637,262,14,17,-17,896;53686,655,262,18,28,-28,1152;53687,677,262,14,23,-23,896;53688,695,262,33,30,-23,2112;53689,732,262,29,24,-17,1856;53690,765,262,19,27,-25,1216;53691,788,262,16,21,-19,1024;53692,808,262,24,30,-30,1536;53693,836,262,21,25,-25,1344;53694,861,262,24,29,-29,1536;53695,889,262,21,24,-24,1344;53888,914,262,18,29,-23,1152;53889,936,262,15,23,-17,960;53890,955,262,18,21,-21,1152;53891,977,262,13,25,-25,0;53892,994,262,12,24,-24,0;53893,1010,262,9,25,-25,0;53894,1023,262,8,25,-25,0;53896,1035,262,31,28,-23,0;53897,1070,262,30,31,-24,0;53898,1104,262,21,35,-29,1344;53899,1129,262,18,29,-23,1152;53900,1151,262,19,23,-23,1152;53901,1174,262,16,26,-26,960;53902,1194,262,18,23,-23,1152;53903,1216,262,16,24,-17,1024;53904,1236,262,15,28,-28,960;53905,1255,262,13,22,-22,832;53906,1272,262,16,23,-23,1024;53907,1292,262,12,17,-17,768;53908,1308,262,17,28,-23,1088;53909,1329,262,14,21,-17,896;53910,1347,262,27,29,-23,1728;53911,1378,262,22,23,-17,1408;53912,1404,262,17,30,-23,1088;53913,1425,262,14,24,-17,896;53914,1443,262,20,29,-23,1280;53915,1467,262,17,23,-17,1088;53916,1488,262,18,23,-23,1152;53917,1510,262,16,17,-17,1024;53918,1530,262,19,23,-23,1152;53919,1553,262,16,24,-24,960;53920,1573,262,23,23,-23,1472;53921,1600,262,20,17,-17,1216;53922,1624,262,21,29,-23,1344;53923,1649,262,17,23,-17,1088;53924,1670,262,27,23,-23,1728;53925,1701,262,20,17,-17,1280;53926,1725,262,28,28,-23,1792;53927,1757,262,24,21,-17,1536;53928,1785,262,21,24,-23,1344;53929,1810,262,17,18,-18,1088;53930,1831,262,18,30,-23,1152;53931,1853,262,15,24,-17,960;53932,1872,262,17,29,-23,1088;53933,1893,262,14,23,-17,896;53934,1911,262,17,23,-23,1088;53935,1932,262,14,24,-17,896;53936,1950,262,17,23,-23,1088;53937,1971,262,14,24,-17,896;53938,1989,262,18,29,-23,1152;53939,2011,262,15,23,-17,960;53940,2,314,25,28,-23,1600;53941,31,314,19,22,-17,1216;53942,54,314,20,29,-23,1280;53943,78,314,16,24,-18,1024;53944,98,314,19,23,-23,1216;53945,121,314,15,18,-18,960;53946,140,314,19,23,-23,1216;53947,163,314,15,24,-24,960;53948,182,314,22,24,-24,1408;53949,208,314,18,17,-17,1088;53950,230,314,22,31,-24,1408;53951,256,314,18,24,-17,1088;54144,278,314,8,23,-23,512;54145,290,314,25,29,-29,1600;54146,319,314,21,23,-23,1344;54147,344,314,18,28,-23,1152;54148,366,314,15,21,-17,960;54149,385,314,21,29,-23,1344;54150,410,314,18,23,-17,1152;54151,432,314,20,30,-23,1280;54152,456,314,16,24,-17,1024;54153,476,314,22,29,-23,1408;54154,502,314,18,23,-17,1152;54155,524,314,19,29,-23,1216;54156,547,314,15,24,-18,960;54157,566,314,26,29,-23,1664;54158,596,314,22,23,-17,1408;54159,622,314,8,23,-23,512;54160,634,314,18,29,-29,1152;54161,656,314,15,23,-23,960;54162,675,314,18,29,-29,1152;54163,697,314,15,23,-23,960;54164,716,314,27,23,-23,1664;54165,747,314,23,18,-18,1472;54166,774,314,16,29,-29,1024;54167,794,314,15,23,-23,960;54168,813,314,19,24,-23,1216;54169,836,314,15,18,-17,960;54170,855,314,19,29,-28,1216;54171,878,314,15,24,-23,960;54172,897,314,25,29,-29,1600;54173,926,314,21,23,-23,1344;54174,951,314,17,29,-29,1088;54175,972,314,14,23,-23,896;54176,990,314,16,23,-23,1024;54177,1010,314,16,23,-17,1024;54178,1030,314,20,28,-28,1280;54179,1054,314,16,23,-23,1024;54180,1074,314,20,29,-29,1280;54181,1098,314,16,23,-23,1024;54182,1118,314,19,28,-28,1216;54183,1141,314,16,23,-23,1024;54184,1161,314,19,23,-23,1216;54185,1184,314,16,17,-17,1024;54186,1204,314,19,29,-29,1216;54187,1227,314,16,23,-23,1024;54188,1247,314,19,29,-29,1216;54189,1270,314,15,23,-23,960;54190,1289,314,18,28,-28,1152;54191,1311,314,13,30,-23,832;54192,1328,314,18,29,-29,1152;54193,1350,314,13,31,-24,832;54194,1367,314,18,30,-30,1152;54195,1389,314,14,32,-25,832;54196,1407,314,19,29,-29,1216;54197,1430,314,15,23,-23,960;54198,1449,314,16,29,-23,1024;54199,1469,314,12,23,-17,768;54200,1485,314,24,29,-29,1536;54201,1513,314,22,23,-23,1408;54202,1539,314,17,30,-23,1088;54203,1560,314,13,24,-17,832;54204,1577,314,18,30,-23,1152;54205,1599,314,15,24,-17,960;54206,1618,314,18,23,-23,1152;54207,1640,314,14,17,-17,896;54400,1658,314,18,23,-23,1152;54401,1680,314,16,24,-24,1024;54402,1700,314,23,23,-23,1472;54403,1727,314,24,25,-24,1536;54404,1755,314,22,24,-23,1408;54405,1781,314,18,18,-17,1152;54406,1803,314,15,28,-23,960;54407,1822,314,14,22,-17,896;54408,1840,314,27,23,-23,1728;54409,1871,314,22,17,-17,1408;54410,1897,314,28,24,-23,1792;54411,1929,314,23,18,-17,1472;54412,1956,314,17,23,-23,1088;54413,1977,314,14,17,-17,896;54414,1995,314,20,24,-23,1280;54415,2019,314,18,18,-17,1152;54416,2,366,19,23,-23,1216;54417,25,366,15,17,-17,960;54418,44,366,21,30,-23,1344;54419,69,366,18,24,-17,1152;14792832,91,366,18,30,-23,1152;14792833,113,366,15,23,-17,960;14792894,132,366,24,30,-30,1536;14792895,160,366,24,25,-25,1536;14793344,188,366,24,30,-30,1536;14793345,216,366,21,25,-25,1344;14793346,241,366,24,30,-30,1536;14793347,269,366,21,25,-25,1344;14793348,294,366,24,29,-29,1536;14793349,322,366,21,24,-24,1344;14793376,347,366,18,29,-23,1152;14793377,369,366,15,23,-17,960;14793378,388,366,18,31,-31,1152;14793379,410,366,15,26,-26,960;14793380,429,366,18,32,-32,1152;14793381,451,366,17,27,-27,960;14793382,472,366,18,32,-32,1152;14793383,494,366,17,26,-26,960;14793384,515,366,18,33,-33,1152;14793385,537,366,15,28,-28,960;14793386,556,366,18,33,-33,1152;14793387,578,366,15,27,-27,960;14793388,597,366,18,35,-29,1152;14793389,619,366,15,30,-24,960;14793390,638,366,18,32,-32,1152;14793391,660,366,15,26,-26,960;14793392,679,366,18,33,-33,1152;14793393,701,366,15,27,-27,960;14793394,720,366,18,34,-34,1152;14793395,742,366,15,29,-29,960;14793396,761,366,18,33,-33,1152;14793397,783,366,15,28,-28,960;14793398,802,366,18,35,-29,1152;14793399,824,366,15,29,-23,960;14793400,843,366,16,29,-23,1024;14793401,863,366,15,23,-17,960;14793402,882,366,16,31,-31,1024;14793403,902,366,15,26,-26,960;14793404,921,366,16,29,-29,1024;14793405,941,366,15,24,-24,960;14793406,960,366,18,32,-32,1024;14793407,982,366,17,27,-27,960;14793600,1003,366,17,32,-32,1024;14793601,1024,366,17,26,-26,960;14793602,1045,366,16,33,-33,1024;14793603,1065,366,15,28,-28,960;14793604,1084,366,16,33,-33,1024;14793605,1104,366,15,27,-27,960;14793606,1123,366,16,35,-29,1024;14793607,1143,366,15,30,-24,960;14793608,1162,366,8,31,-31,512;14793609,1174,366,8,26,-26,512;14793610,1186,366,8,29,-23,512;14793611,1198,366,7,30,-24,448;14793612,1209,366,19,29,-23,1216;14793613,1232,366,16,23,-17,1024;14793614,1252,366,19,31,-31,1216;14793615,1275,366,16,26,-26,1024;14793616,1295,366,19,32,-32,1216;14793617,1318,366,17,27,-27,1024;14793618,1339,366,19,32,-32,1216;14793619,1362,366,18,26,-26,1024;14793620,1384,366,19,33,-33,1216;14793621,1407,366,16,28,-28,1024;14793622,1427,366,19,33,-33,1216;14793623,1450,366,16,27,-27,1024;14793624,1470,366,19,35,-29,1216;14793625,1493,366,16,30,-24,1024;14793626,1513,366,20,29,-29,1216;14793627,1537,366,17,25,-25,1024;14793628,1558,366,20,29,-29,1216;14793629,1582,366,17,25,-25,1024;14793630,1603,366,20,31,-31,1216;14793631,1627,366,17,26,-26,1024;14793632,1648,366,20,29,-29,1216;14793633,1672,366,17,24,-24,1024;14793634,1693,366,20,31,-25,1216;14793635,1717,366,17,25,-19,1024;14793636,1738,366,18,29,-23,1152;14793637,1760,366,15,23,-17,960;14793638,1779,366,18,31,-31,1152;14793639,1801,366,15,26,-26,960;14793640,1820,366,22,30,-30,1216;14793641,1846,366,18,25,-25,1152;14793642,1868,366,22,30,-30,1216;14793643,1894,366,18,25,-25,1152;14793644,1916,366,22,31,-31,1216;14793645,1942,366,18,26,-26,1152;14793646,1964,366,22,29,-29,1216;14793647,1990,366,18,24,-24,1152;14793648,2012,366,22,30,-24,1216;14793649,2,418,18,24,-18,1152;14793650,24,418,17,30,-30,1088;14793651,45,418,13,32,-25,832;14793652,62,418,17,29,-23,1088;14793653,83,418,13,25,-17,832;14793654,100,418,17,31,-31,1088;14793655,121,418,13,33,-26,832;14793656,138,418,17,29,-29,1088;14793657,159,418,13,31,-24,832;14794125,176,418,26,24,-24,1280;14844032,206,418,14,0,0,896;14844033,224,418,28,0,0,1792;14844034,256,418,14,0,0,896;14844035,274,418,28,0,0,1792;14844036,306,418,10,0,0,640;14844037,320,418,7,0,0,448;14844038,331,418,5,0,0,320;14844039,340,418,16,0,0,1024;14844040,360,418,8,0,0,512;14844041,372,418,6,0,0,384;14844042,382,418,3,0,0,192;14844043,389,418,0,0,0,0;14844048,393,418,8,11,-11,512;14844049,405,418,8,11,-11,512;14844051,417,418,18,13,-13,1152;14844052,439,418,22,13,-13,1408;14844053,465,418,22,13,-13,1408;14844055,491,418,13,7,0,832;14844056,508,418,6,25,-25,384;14844057,518,418,6,24,-24,384;14844058,528,418,6,7,-3,384;14844059,538,418,6,24,-24,384;14844060,548,418,11,25,-25,704;14844061,563,418,11,24,-24,704;14844062,578,418,10,9,-4,640;14844064,592,418,15,23,-23,960;14844065,611,418,16,30,-23,1024;14844066,631,418,11,15,-15,704;14844069,646,418,13,4,-4,832;14844070,663,418,19,4,-4,1216;14844071,686,418,6,11,-11,384;14844080,696,418,26,23,-23,1664;14844082,726,418,6,24,-24,384;14844083,736,418,10,24,-24,640;14844089,750,418,9,15,-15,576;14844090,763,418,9,15,-15,576;14844092,776,418,16,23,-23,1024;14844292,796,418,13,21,-21,832;14844336,813,418,11,23,-23,704;14844340,828,418,11,22,-22,704;14844341,843,418,11,23,-23,704;14844342,858,418,11,23,-23,704;14844343,873,418,11,22,-22,704;14844344,888,418,11,23,-23,704;14844345,903,418,11,23,-23,704;14844346,918,418,12,22,-22,768;14844347,934,418,11,18,-18,704;14844348,949,418,11,20,-20,704;14844349,964,418,7,25,-25,448;14844350,975,418,7,25,-25,448;14844351,986,418,12,23,-23,768;14844544,1002,418,11,13,-7,704;14844545,1017,418,11,13,-7,704;14844546,1032,418,11,13,-7,704;14844547,1047,418,11,13,-7,704;14844548,1062,418,11,12,-6,704;14844549,1077,418,11,13,-7,704;14844550,1092,418,11,13,-7,704;14844551,1107,418,11,12,-6,704;14844552,1122,418,11,13,-7,704;14844553,1137,418,11,13,-7,704;14844554,1152,418,12,12,-6,768;14844555,1168,418,11,3,-2,704;14844556,1183,418,11,8,-4,704;14844557,1198,418,7,18,-10,448;14844558,1209,418,7,18,-10,448;14844579,1220,418,15,23,-23,960;14844580,1239,418,16,23,-23,1024;14844582,1259,418,22,23,-23,1408;14844583,1285,418,23,23,-23,1472;14844584,1312,418,29,23,-23,1856;14844585,1345,418,20,23,-23,1280;14844586,1369,418,21,17,-17,1344;14844587,1394,418,16,29,-24,1024;14844588,1414,418,16,23,-23,1024;14844593,1434,418,21,23,-23,1344;14844601,1459,418,15,23,-23,960;14844602,1478,418,16,23,-23,1024;14844604,1498,418,18,17,-17,1152;14844605,1520,418,19,23,-23,1216;14845061,1543,418,21,23,-23,1344;14845075,1568,418,14,24,-24,896;14845078,1586,418,28,23,-23,1792;14845090,1618,418,18,23,-23,1152;14845094,1640,418,19,23,-23,1216;14845102,1663,418,20,17,-17,1280;14845339,1687,418,21,23,-23,1344;14845340,1712,418,24,23,-23,1536;14845341,1740,418,24,23,-23,1536;14845342,1768,418,22,23,-23,1408;14846082,1794,418,16,24,-24,1024;14846086,1814,418,20,23,-23,1280;14846095,1838,418,20,26,-23,1280;14846097,1862,418,17,27,-23,1024;14846098,1883,418,16,13,-13,1024;14846106,1903,418,17,23,-23,1088;14846110,1924,418,28,17,-17,1792;14846123,1956,418,11,31,-24,512;14846344,1971,418,16,17,-17,1024;14846368,1991,418,15,20,-20,960;14846372,2010,418,14,18,-18,896;14846373,2028,418,15,19,-19,960;14849930,2,470,14,23,-23,896;')
  glyphs(heavy,'32,20,470,7,0,0,448;33,31,470,8,23,-23,512;34,43,470,10,24,-24,640;35,57,470,17,23,-23,1088;36,78,470,16,29,-26,1024;37,98,470,20,23,-23,1280;38,122,470,19,23,-23,1216;39,145,470,5,24,-24,320;40,154,470,10,32,-25,640;41,168,470,10,32,-25,640;42,182,470,15,23,-23,960;43,201,470,15,19,-19,960;44,220,470,8,10,-4,512;45,232,470,12,12,-12,768;46,248,470,9,5,-5,576;47,261,470,12,25,-23,704;48,277,470,16,23,-23,1024;49,297,470,16,23,-23,1024;50,317,470,16,23,-23,1024;51,337,470,16,23,-23,1024;52,357,470,16,23,-23,1024;53,377,470,16,23,-23,1024;54,397,470,16,23,-23,1024;55,417,470,16,23,-23,1024;56,437,470,16,23,-23,1024;57,457,470,16,23,-23,1024;58,477,470,9,18,-18,576;59,490,470,8,24,-18,512;60,502,470,14,17,-17,896;61,520,470,16,16,-16,1024;62,540,470,15,17,-17,960;63,559,470,14,23,-23,896;64,577,470,25,29,-22,1600;65,606,470,19,23,-23,1216;66,629,470,18,23,-23,1152;67,651,470,18,23,-23,1152;68,673,470,18,23,-23,1152;69,695,470,16,23,-23,1024;70,715,470,15,23,-23,960;71,734,470,19,23,-23,1216;72,757,470,20,23,-23,1280;73,781,470,9,23,-23,576;74,794,470,16,23,-23,1024;75,814,470,18,23,-23,1152;76,836,470,15,23,-23,960;77,855,470,24,23,-23,1536;78,883,470,20,23,-23,1280;79,907,470,19,23,-23,1216;80,930,470,18,23,-23,1152;81,952,470,19,27,-23,1216;82,975,470,18,23,-23,1152;83,997,470,17,23,-23,1088;84,1018,470,17,23,-23,1088;85,1039,470,18,23,-23,1152;86,1061,470,19,23,-23,1152;87,1084,470,24,23,-23,1536;88,1112,470,18,23,-23,1152;89,1134,470,18,23,-23,1088;90,1156,470,17,23,-23,1088;91,1177,470,8,31,-26,512;92,1189,470,13,25,-23,768;93,1206,470,8,31,-26,512;94,1218,470,13,23,-23,832;95,1235,470,13,4,0,832;96,1252,470,11,24,-24,704;97,1267,470,15,17,-17,960;98,1286,470,16,24,-24,1024;99,1306,470,15,17,-17,960;100,1325,470,16,24,-24,1024;101,1345,470,15,17,-17,960;102,1364,470,11,24,-24,640;103,1379,470,16,24,-17,1024;104,1399,470,16,24,-24,1024;105,1419,470,8,24,-24,512;106,1431,470,9,31,-24,512;107,1444,470,16,24,-24,960;108,1464,470,8,24,-24,512;109,1476,470,24,17,-17,1536;110,1504,470,16,17,-17,1024;111,1524,470,16,17,-17,1024;112,1544,470,16,24,-17,1024;113,1564,470,16,24,-17,1024;114,1584,470,11,17,-17,704;115,1599,470,15,17,-17,960;116,1618,470,10,21,-21,640;117,1632,470,16,17,-17,1024;118,1652,470,14,17,-17,896;119,1670,470,20,17,-17,1280;120,1694,470,15,17,-17,896;121,1713,470,14,24,-17,896;122,1731,470,14,17,-17,896;123,1749,470,10,31,-25,640;124,1763,470,8,27,-23,512;125,1775,470,10,31,-25,640;126,1789,470,18,13,-13,1152;49824,1811,470,7,0,0,448;49825,1822,470,9,23,-17,576;49826,1835,470,16,24,-20,1024;49827,1855,470,17,23,-23,1088;49828,1876,470,22,21,-20,1408;49829,1902,470,15,23,-23,960;49830,1921,470,8,27,-23,512;49831,1933,470,18,30,-23,1152;49832,1955,470,15,23,-23,960;49833,1974,470,25,23,-23,1600;49834,2003,470,13,23,-23,832;49835,2020,470,14,14,-14,896;49836,2,522,16,13,-13,1024;49837,22,522,12,12,-12,768;49838,38,522,25,23,-23,1600;49839,67,522,15,23,-23,960;49840,86,522,12,23,-23,768;49841,102,522,15,20,-20,960;49842,121,522,11,23,-23,704;49843,136,522,11,23,-23,704;49844,151,522,11,24,-24,704;49845,166,522,18,24,-17,1152;49846,188,522,14,23,-23,896;49847,206,522,9,13,-13,576;49848,219,522,8,7,0,512;49849,231,522,11,23,-23,704;49850,246,522,13,23,-23,832;49851,263,522,14,14,-14,896;49852,281,522,20,23,-23,1280;49853,305,522,21,23,-23,1344;49854,330,522,23,23,-23,1472;49855,357,522,14,23,-17,896;50048,375,522,19,30,-30,1216;50049,398,522,19,30,-30,1216;50050,421,522,19,30,-30,1216;50051,444,522,19,29,-29,1216;50052,467,522,19,29,-29,1216;50053,490,522,19,30,-30,1216;50054,513,522,26,23,-23,1664;50055,543,522,18,30,-23,1152;50056,565,522,16,30,-30,1024;50057,585,522,16,30,-30,1024;50058,605,522,16,30,-30,1024;50059,625,522,16,29,-29,1024;50060,645,522,11,30,-30,576;50061,660,522,11,30,-30,576;50062,675,522,12,30,-30,576;50063,691,522,13,29,-29,576;50064,708,522,19,23,-23,1216;50065,731,522,20,29,-29,1280;50066,755,522,19,30,-30,1216;50067,778,522,19,30,-30,1216;50068,801,522,19,30,-30,1216;50069,824,522,19,29,-29,1216;50070,847,522,19,29,-29,1216;50071,870,522,15,18,-18,960;50072,889,522,19,26,-24,1216;50073,912,522,18,30,-30,1152;50074,934,522,18,30,-30,1152;50075,956,522,18,30,-30,1152;50076,978,522,18,29,-29,1152;50077,1000,522,18,30,-30,1088;50078,1022,522,17,23,-23,1088;50079,1043,522,18,24,-24,1152;50080,1065,522,15,25,-25,960;50081,1084,522,15,25,-25,960;50082,1103,522,15,25,-25,960;50083,1122,522,15,24,-24,960;50084,1141,522,15,24,-24,960;50085,1160,522,15,25,-25,960;50086,1179,522,23,18,-18,1472;50087,1206,522,15,24,-17,960;50088,1225,522,15,25,-25,960;50089,1244,522,15,25,-25,960;50090,1263,522,15,25,-25,960;50091,1282,522,15,24,-24,960;50092,1301,522,10,25,-25,512;50093,1315,522,10,25,-25,512;50094,1329,522,12,25,-25,512;50095,1345,522,13,24,-24,512;50096,1362,522,16,25,-25,1024;50097,1382,522,16,24,-24,1024;50098,1402,522,16,25,-25,1024;50099,1422,522,16,25,-25,1024;50100,1442,522,16,25,-25,1024;50101,1462,522,16,24,-24,1024;50102,1482,522,16,24,-24,1024;50103,1502,522,16,20,-20,1024;50104,1522,522,16,21,-19,1024;50105,1542,522,16,25,-25,1024;50106,1562,522,16,25,-25,1024;50107,1582,522,16,25,-25,1024;50108,1602,522,16,24,-24,1024;50109,1622,522,14,32,-25,896;50110,1640,522,16,31,-24,1024;50111,1660,522,14,31,-24,896;50304,1678,522,19,29,-29,1216;50305,1701,522,15,23,-23,960;50306,1720,522,19,30,-30,1216;50307,1743,522,15,24,-24,960;50308,1762,522,19,30,-23,1216;50309,1785,522,15,24,-17,960;50310,1804,522,18,30,-30,1152;50311,1826,522,15,25,-25,960;50312,1845,522,18,30,-30,1152;50313,1867,522,15,25,-25,960;50314,1886,522,18,30,-30,1152;50315,1908,522,15,24,-24,960;50316,1927,522,18,30,-30,1152;50317,1949,522,15,25,-25,960;50318,1968,522,18,30,-30,1152;50319,1990,522,19,24,-24,1152;50320,2013,522,19,23,-23,1216;50321,2,574,18,24,-24,1152;50322,24,574,16,29,-29,1024;50323,44,574,15,23,-23,960;50324,63,574,16,30,-30,1024;50325,83,574,15,24,-24,960;50326,102,574,16,30,-30,1024;50327,122,574,15,24,-24,960;50328,141,574,16,30,-23,1024;50329,161,574,15,24,-17,960;50330,180,574,16,30,-30,1024;50331,200,574,15,25,-25,960;50332,219,574,19,30,-30,1216;50333,242,574,16,32,-25,1024;50334,262,574,19,30,-30,1216;50335,285,574,16,31,-24,1024;50336,305,574,19,30,-30,1216;50337,328,574,16,31,-24,1024;50338,348,574,19,32,-23,1216;50339,371,574,16,34,-27,1024;50340,391,574,20,30,-30,1280;50341,415,574,16,30,-30,1024;50342,435,574,20,23,-23,1280;50343,459,574,17,24,-24,1024;50344,480,574,12,29,-29,576;50345,496,574,12,24,-24,512;50346,512,574,10,29,-29,576;50347,526,574,10,24,-24,512;50348,540,574,12,30,-30,576;50349,556,574,12,25,-25,512;50350,572,574,9,31,-23,576;50351,585,574,8,32,-24,512;50352,597,574,9,30,-30,576;50353,610,574,8,17,-17,512;50354,622,574,24,23,-23,1536;50355,650,574,16,31,-24,1024;50356,670,574,17,30,-30,1024;50357,691,574,12,31,-24,576;50358,707,574,18,31,-23,1152;50359,729,574,16,32,-24,960;50360,749,574,17,17,-17,1088;50361,770,574,15,30,-30,960;50362,789,574,10,31,-31,512;50363,803,574,15,32,-23,960;50364,822,574,8,33,-24,512;50365,834,574,15,23,-23,960;50366,853,574,11,24,-24,640;50367,868,574,15,23,-23,960;50560,887,574,12,24,-24,768;50561,903,574,16,23,-23,1024;50562,923,574,9,24,-24,576;50563,936,574,20,30,-30,1280;50564,960,574,16,25,-25,1024;50565,980,574,20,32,-23,1280;50566,1004,574,16,26,-17,1024;50567,1024,574,20,30,-30,1280;50568,1048,574,16,25,-25,1024;50569,1068,574,18,25,-25,1024;50570,1090,574,20,30,-23,1280;50571,1114,574,16,24,-17,1024;50572,1134,574,19,28,-28,1216;50573,1157,574,16,23,-23,1024;50574,1177,574,19,29,-29,1216;50575,1200,574,16,24,-24,1024;50576,1220,574,19,29,-29,1216;50577,1243,574,16,24,-24,1024;50578,1263,574,27,23,-23,1728;50579,1294,574,25,18,-18,1600;50580,1323,574,18,30,-30,1152;50581,1345,574,12,25,-25,704;50582,1361,574,18,32,-23,1152;50583,1383,574,11,26,-17,704;50584,1398,574,18,30,-30,1152;50585,1420,574,12,25,-25,704;50586,1436,574,17,30,-30,1088;50587,1457,574,15,25,-25,960;50588,1476,574,17,30,-30,1088;50589,1497,574,15,25,-25,960;50590,1516,574,17,30,-23,1088;50591,1537,574,15,24,-17,960;50592,1556,574,17,30,-30,1088;50593,1577,574,15,25,-25,960;50594,1596,574,17,30,-23,1088;50595,1617,574,10,28,-21,640;50596,1631,574,17,30,-30,1088;50597,1652,574,12,27,-27,640;50598,1668,574,17,23,-23,1088;50599,1689,574,11,21,-21,640;50600,1704,574,18,29,-29,1152;50601,1726,574,16,24,-24,1024;50602,1746,574,18,29,-29,1152;50603,1768,574,16,24,-24,1024;50604,1788,574,18,30,-30,1152;50605,1810,574,16,25,-25,1024;50606,1830,574,18,30,-30,1152;50607,1852,574,16,25,-25,1024;50608,1872,574,18,30,-30,1152;50609,1894,574,16,25,-25,1024;50610,1914,574,18,29,-23,1152;50611,1936,574,16,24,-17,1024;50612,1956,574,24,30,-30,1536;50613,1984,574,20,25,-25,1280;50614,2008,574,18,30,-30,1088;50615,2030,574,14,32,-25,896;50616,2,626,18,29,-29,1088;50617,24,626,17,30,-30,1088;50618,45,626,14,25,-25,896;50619,63,626,17,30,-30,1088;50620,84,626,14,25,-25,896;50621,102,626,17,30,-30,1088;50622,123,626,14,25,-25,896;50623,141,626,10,24,-24,512;50831,155,626,19,23,-23,1216;50834,178,626,12,31,-24,704;50848,194,626,20,24,-24,1216;50849,218,626,17,18,-18,1024;50863,239,626,22,24,-24,1280;50864,265,626,19,19,-19,1088;51120,288,626,12,31,-24,576;51130,304,626,19,32,-32,1216;51131,327,626,15,27,-27,960;51132,346,626,26,30,-30,1664;51133,376,626,23,25,-25,1472;51134,403,626,19,33,-31,1216;51135,426,626,16,27,-25,1024;51352,446,626,17,32,-23,1088;51353,467,626,15,26,-17,960;51354,486,626,17,32,-23,1088;51355,507,626,10,30,-21,640;51383,521,626,10,24,-17,576;51609,535,626,15,18,-17,960;51900,554,626,7,24,-24,448;52102,565,626,14,24,-24,896;52103,583,626,14,24,-24,896;52105,601,626,15,23,-23,960;52120,620,626,14,24,-24,896;52121,638,626,8,24,-24,512;52122,650,626,11,24,-24,704;52123,665,626,9,8,-1,576;52124,678,626,14,24,-24,896;52125,696,626,13,24,-24,768;52147,713,626,9,6,0,576;52868,726,626,11,25,-25,704;52869,741,626,16,27,-27,1024;52870,761,626,19,25,-25,1216;52871,784,626,9,13,-13,576;52872,797,626,21,25,-25,1088;52873,822,626,25,25,-25,1344;52874,851,626,14,26,-26,640;52876,869,626,22,25,-25,1280;52878,895,626,24,25,-25,1216;52879,923,626,21,25,-25,1216;52880,948,626,13,28,-28,640;52881,965,626,19,23,-23,1216;52882,988,626,18,23,-23,1152;52883,1010,626,16,23,-23,1024;52884,1030,626,21,23,-23,1344;52885,1055,626,16,23,-23,1024;52886,1075,626,17,23,-23,1088;52887,1096,626,20,23,-23,1280;52888,1120,626,19,23,-23,1216;52889,1143,626,9,23,-23,576;52890,1156,626,18,23,-23,1152;52891,1178,626,18,23,-23,1152;52892,1200,626,24,23,-23,1536;52893,1228,626,20,23,-23,1280;52894,1252,626,16,23,-23,1024;52895,1272,626,19,23,-23,1216;52896,1295,626,20,23,-23,1280;52897,1319,626,18,23,-23,1152;52899,1341,626,16,23,-23,1024;52900,1361,626,17,23,-23,1088;52901,1382,626,18,23,-23,1088;52902,1404,626,22,23,-23,1408;52903,1430,626,18,23,-23,1152;52904,1452,626,20,23,-23,1280;52905,1476,626,19,23,-23,1216;52906,1499,626,13,29,-29,576;52907,1516,626,18,29,-29,1088;52908,1538,626,16,26,-25,1024;52909,1558,626,16,25,-25,1024;52910,1578,626,16,32,-25,1024;52911,1598,626,10,25,-25,640;52912,1612,626,15,28,-28,960;52913,1631,626,16,18,-17,1024;52914,1651,626,17,29,-23,1088;52915,1672,626,15,24,-17,960;52916,1691,626,16,24,-24,1024;52917,1711,626,16,17,-17,1024;52918,1731,626,14,29,-23,896;52919,1749,626,16,24,-17,1024;52920,1769,626,17,23,-23,1088;52921,1790,626,10,17,-17,640;52922,1804,626,17,17,-17,1088;52923,1825,626,16,24,-24,960;52924,1845,626,18,24,-17,1152;52925,1867,626,14,17,-17,896;52926,1885,626,15,29,-23,960;52927,1904,626,16,17,-17,1024;53120,1924,626,18,17,-17,1152;53121,1946,626,16,24,-17,1024;53122,1966,626,14,23,-17,896;53123,1984,626,16,17,-17,1024;53124,2004,626,15,17,-17,960;53125,2023,626,15,17,-17,960;53126,2,678,21,24,-17,1344;53127,27,678,15,25,-17,960;53128,46,678,21,24,-17,1344;53129,71,678,23,17,-17,1472;53130,98,678,13,24,-24,640;53131,115,678,15,24,-24,960;53132,134,678,16,25,-25,1024;53133,154,678,15,25,-25,960;53134,173,678,23,25,-25,1472;53137,200,678,17,23,-23,1088;53138,221,678,17,23,-23,1088;53142,242,678,23,17,-17,1472;53376,269,678,16,30,-30,1024;53377,289,678,16,29,-29,1024;53378,309,678,21,23,-23,1344;53379,334,678,16,30,-30,1024;53380,354,678,18,23,-23,1152;53381,376,678,17,23,-23,1088;53382,397,678,9,23,-23,576;53383,410,678,13,29,-29,576;53384,427,678,16,23,-23,1024;53385,447,678,29,23,-23,1856;53386,480,678,29,23,-23,1856;53387,513,678,21,23,-23,1344;53388,538,678,18,30,-30,1152;53389,560,678,19,30,-30,1216;53390,583,678,18,30,-30,1152;53391,605,678,19,29,-23,1216;53392,628,678,19,23,-23,1216;53393,651,678,17,23,-23,1088;53394,672,678,18,23,-23,1152;53395,694,678,16,23,-23,1024;53396,714,678,21,29,-23,1344;53397,739,678,16,23,-23,1024;53398,759,678,28,23,-23,1792;53399,791,678,17,23,-23,1088;53400,812,678,19,23,-23,1216;53401,835,678,19,30,-30,1216;53402,858,678,19,23,-23,1152;53403,881,678,20,23,-23,1280;53404,905,678,24,23,-23,1536;53405,933,678,20,23,-23,1280;53406,957,678,19,23,-23,1216;53407,980,678,20,23,-23,1280;53408,1004,678,18,23,-23,1152;53409,1026,678,18,23,-23,1152;53410,1048,678,17,23,-23,1088;53411,1069,678,18,23,-23,1152;53412,1091,678,23,24,-23,1472;53413,1118,678,18,23,-23,1152;53414,1140,678,21,28,-23,1344;53415,1165,678,20,23,-23,1280;53416,1189,678,27,23,-23,1728;53417,1220,678,29,28,-23,1856;53418,1253,678,21,23,-23,1344;53419,1278,678,24,23,-23,1536;53420,1306,678,18,23,-23,1152;53421,1328,678,18,23,-23,1152;53422,1350,678,26,23,-23,1664;53423,1380,678,18,23,-23,1088;53424,1402,678,15,17,-17,960;53425,1421,678,16,24,-24,1024;53426,1441,678,16,17,-17,1024;53427,1461,678,12,17,-17,768;53428,1477,678,18,22,-17,1152;53429,1499,678,15,17,-17,960;53430,1518,678,24,17,-17,1536;53431,1546,678,14,17,-17,896;53432,1564,678,16,17,-17,1024;53433,1584,678,16,24,-24,1024;53434,1604,678,16,17,-17,1024;53435,1624,678,16,17,-17,1024;53436,1644,678,21,17,-17,1344;53437,1669,678,16,17,-17,1024;53438,1689,678,16,17,-17,1024;53439,1709,678,16,17,-17,1024;53632,1729,678,16,24,-17,1024;53633,1749,678,15,17,-17,960;53634,1768,678,15,17,-17,960;53635,1787,678,14,24,-17,896;53636,1805,678,20,31,-24,1280;53637,1829,678,15,17,-17,896;53638,1848,678,17,22,-17,1088;53639,1869,678,16,18,-18,1024;53640,1889,678,23,17,-17,1472;53641,1916,678,25,22,-17,1600;53642,1945,678,18,17,-17,1152;53643,1967,678,23,17,-17,1472;53644,1994,678,16,17,-17,1024;53645,2014,678,15,17,-17,960;53646,2,730,22,17,-17,1408;53647,28,730,16,17,-17,1024;53648,48,730,15,25,-25,960;53649,67,730,15,24,-24,960;53650,86,730,17,31,-24,1024;53651,107,730,12,25,-25,768;53652,123,730,15,17,-17,960;53653,142,730,15,17,-17,960;53654,161,730,8,24,-24,512;53655,173,730,13,24,-24,512;53656,190,730,9,31,-24,512;53657,203,730,24,17,-17,1536;53658,231,730,24,17,-17,1536;53659,259,730,17,24,-24,1024;53660,280,730,16,25,-25,1024;53661,300,730,16,25,-25,1024;53662,320,730,14,32,-25,896;53663,338,730,16,23,-17,1024;53664,358,730,26,23,-23,1664;53665,388,730,22,17,-17,1408;53666,414,730,19,23,-23,1152;53667,437,730,17,24,-24,1024;53668,458,730,25,23,-23,1600;53669,487,730,21,17,-17,1344;53670,512,730,19,23,-23,1216;53671,535,730,16,17,-17,1024;53672,555,730,26,23,-23,1664;53673,585,730,22,17,-17,1408;53674,611,730,25,23,-23,1600;53675,640,730,21,17,-17,1344;53676,665,730,33,23,-23,2112;53677,702,730,28,17,-17,1792;53678,734,730,14,38,-31,896;53679,752,730,14,32,-25,896;53680,770,730,20,23,-23,1280;53681,794,730,21,24,-17,1344;53682,819,730,19,23,-23,1216;53683,842,730,16,17,-17,1024;53684,862,730,18,23,-23,1152;53685,884,730,15,17,-17,960;53686,903,730,18,28,-28,1152;53687,925,730,16,23,-23,960;53688,945,730,34,30,-23,2176;53689,983,730,30,24,-17,1920;53690,1017,730,19,27,-25,1216;53691,1040,730,16,21,-19,1024;53692,1060,730,26,30,-30,1664;53693,1090,730,22,24,-24,1408;53694,1116,730,26,30,-30,1664;53695,1146,730,22,24,-24,1408;53888,1172,730,17,28,-23,1088;53889,1193,730,15,22,-17,960;53890,1212,730,18,21,-21,1152;53891,1234,730,12,25,-25,0;53892,1250,730,12,24,-24,0;53893,1266,730,8,26,-26,0;53894,1278,730,8,26,-26,0;53896,1290,730,32,28,-23,0;53897,1326,730,30,31,-24,0;53898,1360,730,22,38,-30,1408;53899,1386,730,19,32,-24,1216;53900,1409,730,19,23,-23,1152;53901,1432,730,17,26,-26,1024;53902,1453,730,18,23,-23,1152;53903,1475,730,16,24,-17,1024;53904,1495,730,16,29,-29,1024;53905,1515,730,13,22,-22,832;53906,1532,730,17,23,-23,1024;53907,1553,730,13,17,-17,768;53908,1570,730,18,28,-23,1152;53909,1592,730,15,21,-17,960;53910,1611,730,30,30,-23,1920;53911,1645,730,26,24,-17,1664;53912,1675,730,17,31,-23,1088;53913,1696,730,14,25,-17,896;53914,1714,730,21,29,-23,1344;53915,1739,730,19,24,-17,1216;53916,1762,730,19,23,-23,1216;53917,1785,730,18,17,-17,1088;53918,1807,730,20,23,-23,1152;53919,1831,730,17,24,-24,1024;53920,1852,730,24,23,-23,1472;53921,1880,730,21,17,-17,1280;53922,1905,730,22,30,-23,1408;53923,1931,730,19,24,-17,1216;53924,1954,730,27,23,-23,1728;53925,1985,730,19,17,-17,1216;53926,2008,730,29,28,-23,1856;53927,2,782,24,21,-17,1536;53928,30,782,23,23,-23,1472;53929,57,782,18,17,-17,1152;53930,79,782,18,31,-23,1152;53931,101,782,15,25,-17,960;53932,120,782,17,30,-23,1088;53933,141,782,15,24,-17,960;53934,160,782,18,23,-23,1088;53935,182,782,15,24,-17,960;53936,201,782,18,23,-23,1088;53937,223,782,15,24,-17,960;53938,242,782,19,30,-23,1216;53939,265,782,16,24,-17,1024;53940,285,782,25,28,-23,1600;53941,314,782,19,22,-17,1216;53942,337,782,22,30,-23,1408;53943,363,782,18,25,-18,1152;53944,385,782,19,23,-23,1216;53945,408,782,16,18,-18,1024;53946,428,782,20,23,-23,1280;53947,452,782,16,24,-24,1024;53948,472,782,22,24,-24,1344;53949,498,782,18,17,-17,1088;53950,520,782,22,32,-24,1344;53951,546,782,18,25,-17,1088;54144,568,782,9,23,-23,576;54145,581,782,28,30,-30,1792;54146,613,782,24,24,-24,1536;54147,641,782,18,28,-23,1152;54148,663,782,16,22,-17,1024;54149,683,782,22,31,-23,1408;54150,709,782,19,25,-17,1216;54151,732,782,20,30,-23,1280;54152,756,782,16,24,-17,1024;54153,776,782,22,31,-23,1408;54154,802,782,19,25,-17,1216;54155,825,782,20,30,-23,1280;54156,849,782,16,25,-18,1024;54157,869,782,27,31,-23,1728;54158,900,782,24,25,-17,1536;54159,928,782,9,23,-23,576;54160,941,782,19,30,-30,1216;54161,964,782,15,24,-24,960;54162,983,782,19,29,-29,1216;54163,1006,782,15,24,-24,960;54164,1025,782,26,23,-23,1664;54165,1055,782,23,18,-18,1472;54166,1082,782,16,30,-30,1024;54167,1102,782,15,24,-24,960;54168,1121,782,19,24,-23,1216;54169,1144,782,15,18,-17,960;54170,1163,782,19,29,-28,1216;54171,1186,782,15,25,-24,960;54172,1205,782,28,29,-29,1792;54173,1237,782,24,24,-24,1536;54174,1265,782,17,29,-29,1088;54175,1286,782,14,24,-24,896;54176,1304,782,16,23,-23,1024;54177,1324,782,16,23,-17,1024;54178,1344,782,19,29,-29,1216;54179,1367,782,16,23,-23,1024;54180,1387,782,19,29,-29,1216;54181,1410,782,16,24,-24,1024;54182,1430,782,19,29,-29,1216;54183,1453,782,16,24,-24,1024;54184,1473,782,19,23,-23,1216;54185,1496,782,16,17,-17,1024;54186,1516,782,19,29,-29,1216;54187,1539,782,16,24,-24,1024;54188,1559,782,18,29,-29,1152;54189,1581,782,15,24,-24,960;54190,1600,782,18,29,-29,1152;54191,1622,782,14,31,-24,896;54192,1640,782,18,29,-29,1152;54193,1662,782,14,31,-24,896;54194,1680,782,18,30,-30,1152;54195,1702,782,15,32,-25,896;54196,1721,782,20,29,-29,1280;54197,1745,782,16,24,-24,1024;54198,1765,782,16,30,-23,1024;54199,1785,782,12,24,-17,768;54200,1801,782,24,29,-29,1536;54201,1829,782,23,24,-24,1472;54202,1856,782,17,30,-23,1088;54203,1877,782,13,24,-17,832;54204,1894,782,20,30,-23,1280;54205,1918,782,17,24,-17,1088;54206,1939,782,18,23,-23,1152;54207,1961,782,15,17,-17,896;54400,1980,782,18,23,-23,1152;54401,2002,782,16,24,-24,1024;54402,2,834,26,23,-23,1664;54403,32,834,24,25,-24,1536;54404,60,834,22,24,-23,1408;54405,86,834,18,18,-17,1152;54406,108,834,17,29,-23,1088;54407,129,834,16,23,-17,1024;54408,149,834,27,23,-23,1728;54409,180,834,24,17,-17,1536;54410,208,834,28,24,-23,1792;54411,240,834,23,18,-17,1472;54412,267,834,18,23,-23,1152;54413,289,834,15,17,-17,960;54414,308,834,20,24,-23,1280;54415,332,834,18,18,-17,1152;54416,354,834,18,23,-23,1152;54417,376,834,16,17,-17,1024;54418,396,834,23,30,-23,1472;54419,423,834,20,24,-17,1280;14792832,447,834,19,30,-23,1216;14792833,470,834,15,23,-17,960;14792894,489,834,24,30,-30,1536;14792895,517,834,24,25,-25,1536;14793344,545,834,24,30,-30,1536;14793345,573,834,20,25,-25,1280;14793346,597,834,24,30,-30,1536;14793347,625,834,20,25,-25,1280;14793348,649,834,24,29,-29,1536;14793349,677,834,20,24,-24,1280;14793376,701,834,19,30,-23,1216;14793377,724,834,15,24,-17,960;14793378,743,834,19,31,-31,1216;14793379,766,834,15,26,-26,960;14793380,785,834,19,31,-31,1216;14793381,808,834,17,26,-26,960;14793382,829,834,19,31,-31,1216;14793383,852,834,18,25,-25,960;14793384,874,834,19,32,-32,1216;14793385,897,834,15,27,-27,960;14793386,916,834,19,33,-33,1216;14793387,939,834,15,27,-27,960;14793388,958,834,19,37,-30,1216;14793389,981,834,15,32,-25,960;14793390,1000,834,19,32,-32,1216;14793391,1023,834,15,26,-26,960;14793392,1042,834,19,33,-33,1216;14793393,1065,834,15,27,-27,960;14793394,1084,834,19,34,-34,1216;14793395,1107,834,15,29,-29,960;14793396,1126,834,19,35,-35,1216;14793397,1149,834,15,29,-29,960;14793398,1168,834,19,37,-30,1216;14793399,1191,834,15,31,-24,960;14793400,1210,834,16,30,-23,1024;14793401,1230,834,15,24,-17,960;14793402,1249,834,16,31,-31,1024;14793403,1269,834,15,26,-26,960;14793404,1288,834,16,29,-29,1024;14793405,1308,834,15,24,-24,960;14793406,1327,834,18,31,-31,1024;14793407,1349,834,17,26,-26,960;14793600,1370,834,17,31,-31,1024;14793601,1391,834,18,25,-25,960;14793602,1413,834,17,32,-32,1024;14793603,1434,834,15,27,-27,960;14793604,1453,834,16,33,-33,1024;14793605,1473,834,15,27,-27,960;14793606,1492,834,16,37,-30,1024;14793607,1512,834,15,32,-25,960;14793608,1531,834,9,31,-31,576;14793609,1544,834,8,26,-26,512;14793610,1556,834,9,30,-23,576;14793611,1569,834,8,31,-24,512;14793612,1581,834,19,30,-23,1216;14793613,1604,834,16,24,-17,1024;14793614,1624,834,19,31,-31,1216;14793615,1647,834,16,26,-26,1024;14793616,1667,834,19,31,-31,1216;14793617,1690,834,18,26,-26,1024;14793618,1712,834,19,31,-31,1216;14793619,1735,834,18,25,-25,1024;14793620,1757,834,19,32,-32,1216;14793621,1780,834,16,27,-27,1024;14793622,1800,834,19,33,-33,1216;14793623,1823,834,16,27,-27,1024;14793624,1843,834,19,37,-30,1216;14793625,1866,834,16,32,-25,1024;14793626,1886,834,20,29,-29,1216;14793627,1910,834,17,25,-25,1024;14793628,1931,834,20,29,-29,1216;14793629,1955,834,17,25,-25,1024;14793630,1976,834,20,31,-31,1216;14793631,2000,834,17,26,-26,1024;14793632,2021,834,20,29,-29,1216;14793633,2,886,17,24,-24,1024;14793634,23,886,20,31,-24,1216;14793635,47,886,17,25,-18,1024;14793636,68,886,18,30,-23,1152;14793637,90,886,16,24,-17,1024;14793638,110,886,18,31,-31,1152;14793639,132,886,16,26,-26,1024;14793640,152,886,22,30,-30,1280;14793641,178,886,19,25,-25,1088;14793642,201,886,22,30,-30,1280;14793643,227,886,19,25,-25,1088;14793644,250,886,22,31,-31,1280;14793645,276,886,19,26,-26,1088;14793646,299,886,22,29,-29,1280;14793647,325,886,19,24,-24,1088;14793648,348,886,22,31,-24,1280;14793649,374,886,19,26,-19,1088;14793650,397,886,18,30,-30,1088;14793651,419,886,14,32,-25,896;14793652,437,886,18,30,-23,1088;14793653,459,886,14,25,-17,896;14793654,477,886,18,31,-31,1088;14793655,499,886,14,33,-26,896;14793656,517,886,18,29,-29,1088;14793657,539,886,14,31,-24,896;14794125,557,886,26,24,-24,1280;14844032,587,886,14,0,0,896;14844033,605,886,28,0,0,1792;14844034,637,886,14,0,0,896;14844035,655,886,28,0,0,1792;14844036,687,886,10,0,0,640;14844037,701,886,7,0,0,448;14844038,712,886,5,0,0,320;14844039,721,886,16,0,0,1024;14844040,741,886,8,0,0,512;14844041,753,886,6,0,0,384;14844042,763,886,3,0,0,192;14844043,770,886,0,0,0,0;14844048,774,886,12,12,-12,768;14844049,790,886,12,12,-12,768;14844051,806,886,18,13,-13,1152;14844052,828,886,21,13,-13,1344;14844053,853,886,21,13,-13,1344;14844055,878,886,13,7,0,832;14844056,895,886,7,24,-24,448;14844057,906,886,7,24,-24,448;14844058,917,886,8,8,-4,512;14844059,929,886,7,24,-24,448;14844060,940,886,12,24,-24,768;14844061,956,886,12,24,-24,768;14844062,972,886,12,9,-4,768;14844064,988,886,15,23,-23,960;14844065,1007,886,16,30,-23,1024;14844066,1027,886,12,16,-16,768;14844069,1043,886,15,5,-5,960;14844070,1062,886,21,5,-5,1344;14844071,1087,886,8,12,-12,512;14844080,1099,886,26,23,-23,1664;14844082,1129,886,5,24,-24,320;14844083,1138,886,10,24,-24,640;14844089,1152,886,9,14,-14,576;14844090,1165,886,9,14,-14,576;14844092,1178,886,17,23,-23,1088;14844292,1199,886,13,21,-21,832;14844336,1216,886,11,23,-23,704;14844340,1231,886,11,22,-22,704;14844341,1246,886,11,23,-23,704;14844342,1261,886,11,23,-23,704;14844343,1276,886,11,22,-22,704;14844344,1291,886,11,23,-23,704;14844345,1306,886,11,23,-23,704;14844346,1321,886,12,21,-21,768;14844347,1337,886,11,17,-17,704;14844348,1352,886,11,20,-20,704;14844349,1367,886,8,24,-24,512;14844350,1379,886,8,24,-24,512;14844351,1391,886,12,23,-23,768;14844544,1407,886,11,13,-7,704;14844545,1422,886,11,13,-7,704;14844546,1437,886,11,13,-7,704;14844547,1452,886,11,13,-7,704;14844548,1467,886,11,12,-6,704;14844549,1482,886,11,13,-7,704;14844550,1497,886,11,13,-7,704;14844551,1512,886,11,12,-6,704;14844552,1527,886,11,13,-7,704;14844553,1542,886,11,13,-7,704;14844554,1557,886,12,11,-5,768;14844555,1573,886,11,3,-1,704;14844556,1588,886,11,8,-4,704;14844557,1603,886,8,17,-9,512;14844558,1615,886,8,17,-9,512;14844579,1627,886,15,23,-23,960;14844580,1646,886,17,23,-23,1088;14844582,1667,886,23,23,-23,1472;14844583,1694,886,24,23,-23,1536;14844584,1722,886,30,23,-23,1920;14844585,1756,886,22,23,-23,1408;14844586,1782,886,25,17,-17,1600;14844587,1811,886,17,30,-24,1024;14844588,1832,886,16,23,-23,1024;14844593,1852,886,21,23,-23,1344;14844601,1877,886,15,23,-23,960;14844602,1896,886,17,23,-23,1088;14844604,1917,886,19,17,-17,1216;14844605,1940,886,20,23,-23,1280;14845061,1964,886,20,23,-23,1280;14845075,1988,886,14,23,-23,896;14845078,2006,886,28,23,-23,1792;14845090,2,938,18,23,-23,1152;14845094,24,938,19,23,-23,1216;14845102,47,938,20,17,-17,1280;14845339,71,938,22,23,-23,1408;14845340,97,938,24,23,-23,1536;14845341,125,938,24,23,-23,1536;14845342,153,938,24,23,-23,1536;14846082,181,938,16,24,-24,1024;14846086,201,938,21,23,-23,1344;14846095,226,938,20,27,-23,1280;14846097,250,938,18,27,-23,1152;14846098,272,938,15,13,-13,960;14846106,291,938,16,23,-23,1024;14846110,311,938,29,17,-17,1856;14846123,344,938,11,31,-24,576;14846344,359,938,16,18,-18,1024;14846368,379,938,16,19,-19,1024;14846372,399,938,14,19,-19,896;14846373,417,938,15,19,-19,960;14849930,436,938,14,23,-23,896;')
  local function layout(t)
    local i,n,width=1,0,0
    while i<=#t do
      local k=t:byte(i)
      i=i+1
      if k>=128 then
        local len=k<224 and 1 or k<240 and 2 or 3
        if i+len-1>#t then return nil end
        for j=1,len do k=k*256+t:byte(i) i=i+1 end
      end
      local g=active[k]
      if not g then return nil end
      n=n+1
      points[n]=g
      width=width+g.advance
    end
    return width,n
  end
  function G.fontRegular() active=regular end
  function G.fontBold() active=heavy end
  function G.fontStart()
    active=heavy
    G.fontReady=ui.isImageReady(atlas)
    if G.fontReady and not G.atlasReported then
      G.atlasReported=true
      if ac.log then ac.log('[MyHud] hud-type.png ready') end
    end
  end
  function G.width(t,size)
    local w=layout(t)
    return w and w*size/32 or #t*size*.4
  end
  function G.fit(t,size,w)
    local width=G.width(t,size)
    if w>0 and width>w then return size*w/width end
    return size
  end
  local p,q=vec2(0,0),vec2(0,0)
  -- Pick a raster size using the actual on-screen height, including widget zoom.
  local digitAtlas='hud-digits.png'
  local variants={[regular]={},[heavy]={}}
  local function digits(face,size,metrics)
    local glyphSet={}
    glyphs(glyphSet,metrics)
    variants[face][size]=glyphSet
  end
  digits(heavy,320,'48,4,4,162,236,-232,10350;49,174,4,162,228,-228,10350;50,344,4,162,232,-232,10350;51,514,4,162,236,-232,10350;52,684,4,162,228,-228,10350;53,854,4,162,232,-228,10350;54,1024,4,162,232,-228,10350;55,1194,4,162,228,-228,10350;56,1364,4,162,236,-232,10350;57,1534,4,162,232,-232,10350;78,1704,4,196,228,-228,12540;82,4,248,177,228,-228,11330;')
  digits(heavy,192,'48,189,248,97,141,-139,6210;49,294,248,97,137,-137,6210;50,399,248,97,139,-139,6210;51,504,248,97,141,-139,6210;52,609,248,97,137,-137,6210;53,714,248,97,139,-137,6210;54,819,248,97,139,-137,6210;55,924,248,97,137,-137,6210;56,1029,248,97,141,-139,6210;57,1134,248,97,139,-139,6210;78,1239,248,118,137,-137,7524;82,1365,248,106,137,-137,6798;')
  digits(heavy,120,'48,1479,248,61,89,-87,3881;49,1548,248,61,85,-85,3881;50,1617,248,61,87,-87,3881;51,1686,248,61,89,-87,3881;52,1755,248,61,85,-85,3881;53,1824,248,61,87,-85,3881;54,1893,248,61,87,-85,3881;55,1962,248,61,85,-85,3881;56,4,484,61,89,-87,3881;57,73,484,61,87,-87,3881;78,142,484,73,85,-85,4703;82,223,484,66,85,-85,4249;')
  digits(regular,120,'48,297,484,59,89,-87,3791;49,364,484,59,85,-85,3791;50,431,484,59,87,-87,3791;51,498,484,59,89,-87,3791;52,565,484,59,85,-85,3791;53,632,484,59,87,-85,3791;54,699,484,59,87,-85,3791;55,766,484,59,85,-85,3791;56,833,484,59,89,-87,3791;57,900,484,59,87,-87,3791;')
  digits(heavy,80,'48,967,484,40,59,-58,2588;49,1015,484,40,57,-57,2588;50,1063,484,40,58,-58,2588;51,1111,484,40,59,-58,2588;52,1159,484,40,57,-57,2588;53,1207,484,40,58,-57,2588;54,1255,484,40,58,-57,2588;55,1303,484,40,57,-57,2588;56,1351,484,40,59,-58,2588;57,1399,484,40,58,-58,2588;78,1447,484,49,57,-57,3135;82,1504,484,44,57,-57,2833;')
  digits(regular,80,'48,1556,484,40,59,-58,2528;49,1604,484,40,57,-57,2528;50,1652,484,40,58,-58,2528;51,1700,484,40,59,-58,2528;52,1748,484,40,57,-57,2528;53,1796,484,40,58,-57,2528;54,1844,484,40,58,-57,2528;55,1892,484,40,57,-57,2528;56,1940,484,40,59,-58,2528;57,1988,484,40,58,-58,2528;')
  digits(heavy,48,'48,4,581,24,34,-34,1553;49,36,581,24,34,-34,1553;50,68,581,24,34,-34,1553;51,100,581,24,34,-34,1553;52,132,581,24,34,-34,1553;53,164,581,24,34,-34,1553;54,196,581,24,34,-34,1553;55,228,581,24,34,-34,1553;56,260,581,24,34,-34,1553;57,292,581,24,34,-34,1553;78,324,581,29,34,-34,1881;82,361,581,27,34,-34,1700;')
  digits(regular,48,'48,396,581,24,34,-34,1517;49,428,581,24,34,-34,1517;50,460,581,24,34,-34,1517;51,492,581,24,34,-34,1517;52,524,581,24,34,-34,1517;53,556,581,24,34,-34,1517;54,588,581,24,34,-34,1517;55,620,581,24,34,-34,1517;56,652,581,24,34,-34,1517;57,684,581,24,34,-34,1517;')
  function G.dialNumber(x,y,w,h,t,size,col,align)
    t=tostring(t)
    local px=size*s
    local level=px<=56 and 48 or px<=92 and 80 or px<=138 and 120 or px<=220 and 192 or 320
    local face=variants[active]
    if not face[level] then level=120 end
    local set=face[level]
    if px<=34 or not G.fontReady or not ui.isImageReady(digitAtlas) then
      return G.printHUD(x,y,w,h,t,size,col,align)
    end
    local width=0
    for i=1,#t do
      local g=set[t:byte(i)]
      if not g then return G.printHUD(x,y,w,h,t,size,col,align) end
      width=width+g.advance
    end
    local scale=min(px/level,w*s/max(width,.01))
    local pen=ox+x*s+(w*s-width*scale)*(align==center and .5 or 1)
    local baseline=oy+(y+h*.5)*s+11.5*scale*level/32
    for i=1,#t do
      local g=set[t:byte(i)]
      p.x,p.y=floor(pen+.5),floor(baseline+g.top*scale+.5)
      q.x,q.y=p.x+floor(g.w*scale+.5),p.y+floor(g.h*scale+.5)
      ui.drawImage(digitAtlas,p,q,col,g.a,g.b)
      pen=pen+g.advance*scale
    end
  end
  function G.printHUD(x,y,w,h,t,size,col,align)
    if t=='' or w<=0 or h<=0 or size<=0 then return end
    local width,n
    if G.fontReady then width,n=layout(t) end
    if not width then
      -- Native ImGui fallback for scripts outside the font and pending texture IO.
      ui.drawTextClipped(t,v(x,y),v(x+w,y+h),col,vec2(align==center and .5 or align==finish and 1 or 0,.5),true)
      return
    end
    local scale=min(size/32,w/max(width,.01))*s
    local pen=ox+x*s
    local pad=w*s-width*scale
    if align==center then pen=pen+pad*.5 elseif align==finish then pen=pen+pad end
    local baseline=oy+(y+h*.5)*s+11.5*scale
    if scale<=.8 then baseline=floor(baseline+.5) end
    for i=1,n do
      local g=points[i]
      if g.h>0 then
        p.x,p.y=pen,baseline+g.top*scale
        q.x,q.y=pen+g.w*scale,p.y+g.h*scale
        -- CSP expects the tint before both UVs. The UV-only overload defaults to white.
        ui.drawImage(atlas,p,q,col,g.a,g.b)
      end
      pen=pen+g.advance*scale
    end
  end
end
local function label(x,y,w,h,text,size,c,a)
  G.printHUD(x,y,w,h,tostring(text),size,c or white,a or start)
end
function D.label(x,y,w,h,t,size,c,a)
  t=tostring(t)
  label(x,y,w,h,t,G.fit(t,size,w-2),c,a)
end
-- Single sharp-edged fill per widget, without filtering or sampling the scene.
-- Rounded opposing corners on the diagonal timing and standings tabs.
function G.blade(x,y,w,h,c)
  local k=min(h*.34,w*.17)
  ui.pathLineTo(v(x,y+h))
  ui.pathLineTo(v(x+k*.68,y+k))
  ui.pathBezierCurveTo(v(x+k*.92,y+k*.32),v(x+k*1.35,y),v(x+k*2,y),5)
  ui.pathLineTo(v(x+w,y))
  ui.pathLineTo(v(x+w-k*.68,y+h-k))
  ui.pathBezierCurveTo(v(x+w-k*.92,y+h-k*.32),v(x+w-k*1.35,y+h),v(x+w-k*2,y+h),5)
  ui.pathFillConvex(c)
end
function G.card(x,y,w,h,r)
  local id=G.panelID
  if id=='session' or id=='replaySessionLayout' then
    ui.pathLineTo(v(0,0))
    ui.pathLineTo(v(w,0))
    ui.pathLineTo(v(w-18,30))
    ui.pathBezierCurveTo(v(w-23,39),v(w-31,41),v(w-44,41),6)
    ui.pathLineTo(v(44,41))
    ui.pathBezierCurveTo(v(31,41),v(23,39),v(18,30),6)
    ui.pathFillConvex(base)
    return
  end
  if cfg.accStyle and G.panelID~='turn' and G.panelID~='replayInfoLayout' and G.panelID~='leds' then
    if id=='timing' then box(x,y,w,h,base,r) return end
    if id=='dash' or id=='replayDashLayout' or id=='tyres' or id=='replayTyresLayout' or id=='map' or id=='replayMapLayout' then
      box(x,y,w,h,base,x==0 and 14 or 0)
    else box(x,y,w,h,base) end
    return
  end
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
local function setEditing(on, replayProfile)
  G.editReplay=on and replayProfile==true or false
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
    if G.editReplay then setEditing(false)
    elseif m.x<bx+222*u then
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
        local group=G.editReplay and 'repShift' or 'hudShift'
        if (G.editReplay and G.replaySelected==0) or (not G.editReplay and selected==0) then
          drag.group,drag.mx,drag.my=group,m.x,m.y
          drag.x,drag.y=cfg[group..'X'],cfg[group..'Y']
        elseif G.editReplay then
          for j,p in ipairs(replayPanels) do if p[1]==r.id then G.replaySelected=j break end end
        else
          for j,p in ipairs(panels) do if p[1]==r.id then selected=j break end end
        end
      end
      break
    end
  end
  for _,r in ipairs(rects) do
    local active=drag and r.id==drag.id
    if active and held then
      ui.captureMouse(true)
      if drag.group then
        cfg[drag.group..'X']=limit(drag.x+100*(m.x-drag.mx)/W,-50,50)
        cfg[drag.group..'Y']=limit(drag.y+100*(m.y-drag.my)/H,-50,50)
      else
        local group=G.editReplay and 'repShift' or 'hudShift'
        if r.id=='radar' then group='radarShift' end
        if r.id=='tyres' then cfg.tyreFree=true end
        if W-r.w>1 then cfg[r.id..'X']=limit((100*(m.x-drag.dx)-W*cfg[group..'X'])/(W-r.w),0,100) end
        if H-r.h>1 then cfg[r.id..'Y']=limit((100*(m.y-drag.dy)-H*cfg[group..'Y'])/(H-r.h),0,100) end
      end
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
  D.label(0,0,221,42,G.editReplay and (T.replay..' / '..T.layout) or (editTable and T.widgets or T.board),17,white,center)
  box(223,0,187,42,G.rank,4)
  D.label(223,0,187,42,T.done,17,white,center)
end

local logos={}
local function logo(id)
  local model=ac.getCarID(id)
  if not model or model=='' then return nil end
  if not logos[model] then logos[model]=ac.getFolder(ac.FolderID.ContentCars)..'/'..model..'/ui/badge.png' end
  return logos[model]
end
function G.timingStyle()
  if cfg.accStyle then return cfg.accTimingStyle end
  return cfg.classicAccClock and 3 or cfg.sprintTiming and 2 or 1
end
function G.classChip(x,y,w,h,code,tint,textDy,brandLogo)
  if G.panelID=='timing' and G.clockACC and code~='—' then
    local dark=tint and .213*tint.r^2.2+.715*tint.g^2.2+.072*tint.b^2.2<.19
    box(x,y,w,h,tint or G.skin.pale)
    D.label(x+1,y,w-2,h,code,min(15,h-2),dark and white or G.skin.black,center)
    return
  end
  if code=='—' then
    box(x,y,w,h,G.chip,4)
    if brandLogo and ui.isImageReady(brandLogo) then
      local sz=min(w-4,h-2)
      ui.drawImage(brandLogo,v(x+(w-sz)/2,y+(h-sz)/2),v(x+(w+sz)/2,y+(h+sz)/2))
    else
      D.label(x,y+(textDy or 0),w,h,'NC',min(16,h-1),ink,center)
    end
    return
  end
  local dark=tint and .213*tint.r^2.2+.715*tint.g^2.2+.072*tint.b^2.2<.19
  box(x,y,w,h,tint or G.chip,4)
  D.label(x,y+(textDy or 0),w,h,code,min(16,h-1,w/2),dark and white or ink,center)
end
-- Green is exclusive to the session clock.
G.sessionGreen={42,175,100}
G.flagBlack,G.flagWhite=color(0,0,0),color(255,255,255)
function G.checkered(x,y,w,h,cols,rows)
  box(x,y,w,h,G.flagBlack)
  local dx,dy=w/cols,h/rows
  for j=0,rows-1 do
    for i=j%2,cols-1,2 do
      box(x+i*dx,y+j*dy,dx,dy,G.flagWhite)
    end
  end
end
G.timingFlagColors={}
for name,tint in pairs({Caution={225,181,38},FasterCar={48,119,220},SessionSuspended={205,52,58},Stop={25,25,25},ReturnToPits={220,125,40},OneLapLeft={220,220,220},Finished={checkered=true},MechanicalFailure={220,125,40},Unsportsmanlike={150,150,150},Slippery={225,181,38},Code60={145,80,190}}) do
  local flag=ac.FlagType[name]
  if flag~=nil then G.timingFlagColors[flag]=tint end
end
G.sprintStrip=color(100,100,102,.91)
G.sprintHeader=color(0,0,0,.78)
G.sprintKey=color(0,0,0,.92)
G.sprintBlue=color(0,74,230)
G.accOutline=color(0,0,0,.78)
G.sprintShadow=color(0,0,0,.61)
-- Use whole physical pixels so DWrite cannot round a stroke into its glyph.
function G.sprintText(x,y,w,h,t,size,col,align)
  t=tostring(t)
  size=G.fit(t,size,w-2)
  local acc=G.panelID=='timing' and G.clockACC or G.panelID~='timing' and cfg.accStyle
  local stroke=acc and G.accOutline or G.sprintShadow
  local width=acc and (size>=30 and 1.2 or .95) or .85
  local d=max(1,floor(width*s+.5))/s
  for dy=-1,1 do
    for dx=-1,1 do
      if dx~=0 or dy~=0 then
        label(x+dx*d,y+dy*d,w,h,t,size,stroke,align)
      end
    end
  end
  label(x,y,w,h,t,size,col,align)
end
local function timing(car,pos,count,sim)
  local tint=G.timingFlagColors[sim.raceFlagType]
  local strip=cfg.timer and cfg.sectorStrip and G.splitState
  local extraY=strip and 20 or 0
  panel('timing',(tint and 142 or 128)+extraY)
  local style=G.timingStyle()
  G.clockACC=style==3
  local sprint=style~=1
  local lapHeight=cfg.pcClock and 128 or 104
  local positionHeight=(cfg.times or sprint and G.classPos) and 128 or lapHeight
  local res=results[focusID]
  local best=res and res.best or car.bestLapTimeMs
  local last=res and res.last or car.previousLapTimeMs
  local laps=res and res.laps or car.lapCount
  if sprint then
    local left=cfg.position and 0 or (cfg.timer or cfg.times) and 82 or 288
    local right=(cfg.position or cfg.delta) and 382 or cfg.timer and 292 or 272
    local top=(cfg.position or cfg.timer or cfg.delta) and 0 or 50
    local bottom=cfg.times and 128 or cfg.position and positionHeight or 51
    G.card(left,top,right-left,bottom-top,7)
    if strip then G.sectorStrip(strip,left,right,bottom+2) end
  elseif cfg.timer or cfg.times then
    local x=cfg.position and 0 or cfg.timer and 80 or 82
    local right=(cfg.position or cfg.delta) and 382 or cfg.timer and 292 or 270
    local bottom=cfg.times and 128 or cfg.position and lapHeight or 50
    local top=(cfg.timer or cfg.position or cfg.delta) and 0 or 48
    G.card(x,top,right-x,bottom-top,7)
    if strip then G.sectorStrip(strip,x,right,bottom+2) end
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
    local rawName=ac.getDriverName(focusID) or ''
    local name,num=D.entry(rawName)
    if not G.clockACC then name=rawName end
    local carNumber=num or ac.getDriverNumber(focusID) or '-'
    if G.clockACC then
      box(6,5,72,36,white)
      D.label(6,5,72,36,carNumber,26,G.skin.black,center)
      box(6,41,72,21,G.sprintHeader)
    elseif sprint then
      box(6,5,72,36,G.sprintBlue,2)
      D.label(6,5,72,36,carNumber,26,white,center)
    else
      G.position(10,top,55,height,false)
      D.label(10,top,55,height,carNumber,(multi and 21 or 25)+extra/12,white,center)
    end
    local clean=name:gsub('[^a-zA-Z0-9]',''):upper()
    local tag=(clean:sub(1,1)..clean:sub(2):gsub('[AEIOU]',''))
    tag=(#tag>=3 and tag or clean):sub(1,3)
    local rule=multi and 49+extra/3 or 63+extra*.625
    if sprint then
      G.sprintText(0,41,84,21,tag~='' and tag or 'P1',18,white,center)
    else
      local tagY=top+height+1
      D.label(0,tagY,74,rule-tagY,tag~='' and tag or 'P1',(multi and 16 or 18)+extra/12,white,center)
      line(10,rule,65,rule,G.divider)
    end
    if sprint and multi then
      local code,tint=G.mapStyle.badge(focusID)
      G.classChip(4,70,30,21,code,tint,nil,logo(focusID))
      G.sprintText(35,61,49,38,G.classPos..'/'..G.classSize,30,white,center)
      G.sprintText(4,98,30,26,D.hudWord('posShort'),13,ice,center)
      G.sprintText(35,98,49,26,pos..'/'..count,21,white,center)
    elseif multi then
      local code,tint=G.mapStyle.badge(focusID)
      local h=30+extra/3
      local chipH=18+extra/6
      G.classChip(4,rule+(h-chipH)/2,28,chipH,code,tint,nil,logo(focusID))
      D.label(33,rule,40,h,G.classPos..'/'..G.classSize,21+extra/6,white,center)
      local y=rule+h
      line(10,y,65,y,G.divider)
      D.label(4,y,28,positionHeight-y-2,D.hudWord('posShort'),13,dim,center)
      D.label(33,y,40,positionHeight-y-2,pos..'/'..count,17+extra/12,dim,center)
    elseif sprint then
      local split=pos>=10 and 46 or 39
      G.sprintText(1,60,split,43,pos,38,white,finish)
      G.sprintText(split+2,74,82-split,28,'/'..count,21,white)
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
      line(304,101,372,101,sprint and G.silver or G.divider)
      if sprint then G.sprintText(300,101,74,24,G.pcTime,18,white,center)
      else label(301,102,74,24,G.pcTime,18,white,center) end
    end
    local shown=laps==0 and valid(best) and '1+' or laps
    if sprint then
      G.sprintText(291,51,43,48,shown,46,white,finish)
      G.sprintText(337,76,41,20,M.lapShort,14,ice)
    else
      D.label(298,54,43,44,shown,laps>99 and 24 or 36,white,center)
      D.label(341,70,37,22,M.lapShort,11,dim)
    end
  end
  if cfg.timer then
    local current=lapTime(car.lapTimeMs)
    if #current==8 and valid(car.lapTimeMs) then current='0'..current end
    local shade=car.physicsAvailable and not car.isLapValid and hotRed or white
    if sprint then
      -- The right edge follows the delta tab. Keep the timer legible on its own.
      ui.pathLineTo(v(83,49))
      ui.pathLineTo(v(98,16))
      ui.pathBezierCurveTo(v(101,9.4),v(106,5),v(116,5),10)
      if cfg.delta then
        ui.pathLineTo(v(310,5))
        ui.pathLineTo(v(290,49))
      else
        ui.pathLineTo(v(292,5))
        ui.pathLineTo(v(277,38))
        ui.pathBezierCurveTo(v(274,44.6),v(269,49),v(259,49),10)
      end
      -- The stopwatch keeps its own contrast when panel dimming is zero.
      ui.pathFillConvex(G.sprintHeader)
      if G.clockACC then
        G.fontRegular()
        G.sprintText(102,3,186,47,current,39,shade,center)
        G.fontBold()
      else D.label(102,3,186,47,current,39,shade,center) end
    else label(84,-1,205,51,current,36,shade,center) end
  end
  local diff=car.performanceMeter
  local liveRace=res and res.race
  local hasRef=valid(best) and valid(car.bestLapTimeMs) and abs(car.bestLapTimeMs-best)<=(liveRace and 0 or 10)
    and type(diff)=='number' and diff==diff and abs(diff)<3600
  if not hasRef then diff=0 end
  local sampled=not replay and focusID==0 and profileDelta(res,car) or nil
  if sampled then diff,hasRef=sampled,true end
  local trace=liveRace and liveRace.trace
  if trace and (trace.wait or trace.early) then hasRef=false end
  if cfg.delta then
    local c=not hasRef and G.neutral or diff<-.005 and G.gain or diff>.005 and G.loss or G.neutral
    local delta=hasRef and fmt('%+.2f',diff) or '--.--'
    if sprint then
      ui.pathLineTo(v(310,5))
      ui.pathLineTo(v(375,5))
      ui.pathBezierCurveTo(v(377,5),v(378,6),v(377,8),4)
      ui.pathLineTo(v(365,35))
      ui.pathBezierCurveTo(v(361,43),v(355,49),v(344,49),8)
      ui.pathLineTo(v(290,49))
      local neutral=G.clockACC and c==G.neutral
      ui.pathFillConvex(neutral and G.skin.neutral or c)
      D.label(305,4,59,43,delta,22,neutral and G.skin.black or white,center)
    else
      box(301,7,74,36,c,5)
      label(302,6,72,38,delta,abs(diff)>99 and 16 or 21,white,center)
    end
  end
  if cfg.times then
    local pred=car.estimatedLapTimeMs
    if liveRace and hasRef then pred=floor(best+diff*1000+.5)
    elseif sampled or not valid(pred) and hasRef then pred=best+diff*1000 end
    local record=valid(best) and best==bestInSession
    local function row(y,name,t,col)
      if G.clockACC then
        G.blade(87,y,173,23,G.skin.strip)
        G.blade(87,y,52,23,G.skin.black)
        G.fontRegular()
        D.label(92,y,41,23,name,13,white,center)
        G.sprintText(136,y,110,23,lapTime(t),19,col,center)
        G.fontBold()
        return
      elseif sprint then
        -- Separate black key and neutral grey time, with a shared slanted seam.
        ui.pathLineTo(v(86,y))
        ui.pathLineTo(v(140,y))
        ui.pathLineTo(v(128,y+23))
        ui.pathLineTo(v(86,y+23))
        ui.pathFillConvex(G.sprintKey)
        ui.pathLineTo(v(139,y))
        ui.pathLineTo(v(259,y))
        ui.pathLineTo(v(247,y+23))
        ui.pathLineTo(v(127,y+23))
        ui.pathFillConvex(G.sprintStrip)
        D.label(87,y,41,23,name,14,white,center)
        D.label(141,y,110,23,lapTime(t),20,col,center)
        return
      end
      line(89,y-1,264,y-1,G.divider)
      D.label(89,y,78,23,name,14,dim)
      D.label(168,y,96,23,lapTime(t),19,col,finish)
    end
    row(52,M.best,best,record and G.violet or valid(best) and green or white)
    row(77,M.last,last,res and res.lastBad and hotRed or white)
    row(102,M.pred,hasRef and pred or 0,white)
  end
  if tint and tint.checkered then
    G.checkered(0,132+extraY,382,10,76,2)
  elseif tint then
    box(0,132+extraY,382,10,color(tint[1],tint[2],tint[3],1),3)
  end
end

local sessions={'practice','qual','race','hotlap','attack','drift','drag'}
function D.hudWord(key)
  if M==L.en then return M[key]:upper() end
  return M[key]
end
local function sessionClock(sim,car,rep)
  local showClock=rep and cfg.replayClock or not rep and cfg.clock
  panel(rep and 'replaySessionLayout' or 'session',42,showClock and 372 or 271)
  local sess=sim.currentSessionIndex>=0 and ac.getSession(sim.currentSessionIndex) or nil
  local time=sim.sessionTimeLeft
  local left='--:--'
  if sess and sess.laps>0 and not sess.isTimedRace and sim.raceSessionType==ac.SessionType.Race then
    local r=not rep and results[focusID]
    left=fmt('%d / %d',min((r and r.laps or car.lapCount)+1,sess.laps),sess.laps)
  elseif time and time>=0 and time<86400000 then
    local t=math.ceil(time/1000)
    left=fmt('%02d:%02d',floor(t/60),t%60)
  end
  local right=showClock and 372 or 271
  local flag=sim.raceFlagType
  local tint=G.timingFlagColors[flag]
  if flag==ac.FlagType.Start or (sim.raceSessionType==ac.SessionType.Qualify
      and (flag==ac.FlagType.None or flag==nil)) then
    tint=G.sessionGreen
  end
  G.card(0,0,right,42,6)
  if tint and tint.checkered then
    G.checkered(116,9,8,24,2,6)
    G.checkered(233,9,8,24,2,6)
  elseif tint then
    local c=color(tint[1],tint[2],tint[3],1)
    if cfg.accStyle then box(116,5,8,31,c) box(233,5,8,31,c)
    else box(117,9,6,24,c,1) box(234,9,6,24,c,1) end
  end
  label(18,1,98,40,left,#left>6 and 21 or 27,white,center)
  if showClock then
    if M==L.en then
      label(249,1,68,40,fmt('%d:%02d',(sim.timeHours+11)%12+1,sim.timeMinutes),25,white,center)
    else
      label(244,1,122,40,fmt('%02d:%02d',sim.timeHours,sim.timeMinutes),25,white,center)
    end
  end
  G.fontRegular()
  D.label(126,1,106,40,D.hudWord(sessions[sim.raceSessionType] or 'sessionLabel'),18,white,center)
  if showClock and M==L.en then label(315,1,38,40,sim.timeHours>=12 and 'PM' or 'AM',19,dim) end
  G.fontBold()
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
  if not (car.physicsAvailable and compound and compound>=0) then return end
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
local function tyres(car,auto)
  local pressure,temps,delta=cfg.pressure,cfg.temps,cfg.psiDelta
  if auto then pressure,temps,delta=cfg.replayPressure,cfg.replayTemps,cfg.replayPsiDelta end
  local saved
  if replay then
    saved=P.replayTyres(focusID)
    if saved then car=saved
    elseif auto and not editing then return end
  end
  local available=not replay and car.physicsAvailable or saved~=nil
  local target=available and pressure and delta and targets(car)
  local extraH=target and 16 or 0
  local height=198+2*extraH
  panel(auto and 'replayTyresLayout' or 'tyres',height)
  G.card(3,0,142,height,6)
  line(74,7,74,83+extraH,G.divider)
  line(74,113+extraH,74,height-7,G.divider)
  D.label(8,87+extraH,132,22,D.compound(ac.getTyresName(focusID,car.compoundIndex)) or '-',15,white,center)
  for i=0,3 do
    local w=car.wheels[i]
    local left,front=i%2==0,i<2
    local x,y=left and 14 or 88,(front and 30 or 112)+extraH
    local ok=available and w.tyrePressure>0
    local opt=w.tyreOptimumTemperature>0 and w.tyreOptimumTemperature or 85
    local function tread(dx,t)
      box(x+dx,y,14,54,ok and tyreColor(t>0 and t or w.tyreCoreTemperature,opt) or rail,dx==15 and 0 or cfg.accStyle and 6 or 4)
    end
    tread(0,left and w.tyreOutsideTemperature or w.tyreInsideTemperature)
    tread(15,w.tyreMiddleTemperature)
    tread(30,left and w.tyreInsideTemperature or w.tyreOutsideTemperature)
    if not cfg.accStyle and ok and s>=.75 then
      for j=0,3 do
        local ty=y+4+j*12
        line(x+5,ty,x+12,ty+6,G.groove,1.4)
        line(x+39,ty,x+32,ty+6,G.groove,1.4)
      end
    end
    local b=w.brakeTemperature
    box(left and 61 or 76,y+10,11,34,(not ok or b<=0) and rail or b<250 and (cfg.accStyle and G.skin.cold or blue) or b<700 and green or b<850 and yellow or hotRed,1)
    if pressure then
      label(x-13,front and 2 or 169+extraH,70,23,ok and fmt('%.1f psi',w.tyrePressure) or '--',16,white,center)
      local ideal=target and target[front and 'front' or 'rear']
      if ok and ideal then correction(x,front and 24 or height-21,ideal,w.tyrePressure) end
    end
    if temps and ok and (not saved or w.hasCore) then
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
local function dashboard(car,rev,minimal,driver,me)
  local rec=results[focusID]
  local saved=rec and rec.recorded and rec or nil
  local broadcast=minimal
  local stripY=broadcast and not cfg.replayDashPedals and 177 or 234
  panel(minimal and 'replayDashLayout' or 'dash',broadcast and stripY+51 or nil)
  if broadcast then
    -- Share the order, number and branding already resolved for Overall.
    if driver and driver.id==focusID then
      local a=G.skin
      -- One continuous diagonal at each join, with a pixel of bleed.
      G.blade(98,stripY,270,51,base)
      ui.pathLineTo(v(3,stripY+51))
      ui.pathLineTo(v(16,stripY+17))
      ui.pathBezierCurveTo(v(20,stripY+6),v(30,stripY),v(44,stripY),8)
      ui.pathLineTo(v(82+1/s,stripY))
      ui.pathLineTo(v(62+1/s,stripY+51))
      ui.pathFillConvex(cfg.accStyle and a.red or G.accent)
      D.label(12,stripY,56,51,me,28,white,center)
      ui.pathLineTo(v(62,stripY+51))
      ui.pathLineTo(v(82,stripY))
      ui.pathLineTo(v(144,stripY))
      ui.pathLineTo(v(124,stripY+51))
      ui.pathFillConvex(a.grey)
      if driver.logo and ui.isImageReady(driver.logo) then
        ui.drawImage(driver.logo,v(84,stripY+7),v(122,stripY+45))
      else
        local code=G.mapStyle.badge(focusID)
        D.label(76,stripY,54,51,code and code~='—' and code or '—',15,ink,center)
      end
      D.label(140,stripY,148,51,driver.displayName or driver.name or '-',18,white)
      G.blade(290,stripY,78,51,white)
      D.label(300,stripY,58,51,driver.number,23,ink,center)
    end
  end
  local gear=car.gear<0 and 'R' or car.gear==0 and 'N' or car.gear
  local physics=car.physicsAvailable
  local change=rev>=shiftPoint
  G.card(107,1,261,broadcast and stripY-10 or 224,7)
  for i=0,154 do
    local d=ticks[i]
    local c=i>129 and mutedRed or cfg.accStyle and G.skin.dial or rail
    if i/154<=rev and rev>0 then c=i>129 and hotRed or i>94 and G.light or white end
    local inner=cfg.accStyle and 101 or i%10==0 and 97 or 100
    line(225+d[1]*inner,112+d[2]*inner,225+d[1]*107,112+d[2]*107,c,cfg.accStyle and 1 or 1.67)
  end
  label(273,12,71,24,floor(car.rpm+.5),19,change and hotRed or white,finish)
  label(292,33,52,15,'RPM',11,dim,finish)
  G.dialNumber(142,38,99,130,gear,119,change and hotRed or white,center)
  if cfg.accStyle then G.fontRegular() end
  D.label(242,69,66,30,car.isInPitlane and M.pitLane or 'km/h',20,car.isInPitlane and yellow or dim)
  G.dialNumber(232,90,88,60,floor(abs(car.speedKmh)+.5),46,white,finish)
  if cfg.accStyle then G.fontBold() end
  line(171,163,364,163,rail,2)
  for i=0,4 do line(217+30*i,159,217+30*i,167,rail,2) end
  ui.drawCircleFilled(v(277+limit((saved and saved.steer or car.steer)/450,-1,1)*60,163),3*s,white,10)
  if cfg.fuel and not minimal then
    local fpl=car.fuelPerLap
    local known=physics and fpl>.001
    local low=known and car.fuel<2*fpl
    if base~=G.shades[0] then box(0,108,104,117,base,6) end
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
  if (minimal and cfg.replayDashPedals) or (not minimal and cfg.pedals) then
    -- Share the on-track language with the MFD. Only expand the label
    -- column to the left, keeping all input ranges and aid readouts fixed.

    if G.pedalLanguage~=M then
      local longest=82
      do
        longest=max(G.width(M.throttle,12),G.width(M.brake,12),
          G.width(M.clutch,12))
      end
      G.pedalWidth=limit(math.ceil(longest)+8,52,90)
      G.pedalSize=longest>82 and 12*82/longest or 12
      G.pedalLanguage=M
    end
    local left=200-G.pedalWidth
    local function pedal(y,name,value,col,span)
      span=span or 163
      local ok=value and value==value and value>=0 and value<=1.001
      -- The label remains still. The input fills the entire field behind TC or ABS/BB.
      box(left,y,201+span-left,16,G.pedalBase,2)
      box(left,y,G.pedalWidth,16,G.pedalKey,2)
      if ok then box(201,y,span*limit(value,0,1),16,col,1) end
      label(left+1,y,G.pedalWidth-6,16,name,G.pedalSize,white,finish)
      if not ok then label(183+span,y,14,16,'—',12,dim,center) end
    end
    local clutch=car.clutch
    if saved then clutch=saved.clutch end
    if clutch and clutch>=0 and clutch<=1 and not cfg.flipClutch then clutch=1-clutch end
    local gas,brake=car.gas,car.brake
    if saved then gas,brake=saved.gas,saved.brake end
    pedal(171,M.throttle,gas,G.gas)
    pedal(189,M.brake,brake,red)
    -- Only split the clutch row when the focused car has a real FFB sample.
    local force
    if cfg.dashFFB and focusID==0 then
      if replay then force=rec and rec.ffbFinal
      elseif physics then force=car.ffbFinal end
    end
    if type(force)=='number' and force==force and abs(force)<math.huge then
      local amount=min(1,abs(force))
      local clipped=amount>=1
      pedal(207,M.clutch,clutch,G.clutch,76)
      box(279,207,85,16,G.pedalBase,2)
      box(279,207,24,16,clipped and red or G.pedalKey,2)
      label(279,207,24,16,'FF',12,white,center)
      if amount>0 then box(304,207,60*amount,16,clipped and hotRed or G.silver,1) end
    else
      pedal(207,M.clutch,clutch,G.clutch)
    end
  end
  if cfg.aids and not minimal then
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

-- Independent replay-only pedal telemetry, using the original dashboard palette.
-- Five seconds at 60 Hz, with no sample allocations after warm-up.
do
  local capacity=301
  -- Apply a centred filter only to historical pedal points. Never attenuate
  -- sharp edges, local extrema, missing samples or the live endpoint.
  local function soften(h,i)
    local c,d=(i-3)%capacity+1,(i-2)%capacity+1
    for channel=1,3 do
      local data=h[channel]
      local x,y,z,u,w=data.older,data.prior,data[c],data[d],data[i]
      data.older,data.prior=y,z
      if x and y and z and u and w and z>0 and z<1
          and abs(x-y)<.20 and abs(y-z)<.20 and abs(z-u)<.20 and abs(u-w)<.20
          and (z-y)*(u-z)>=0 and (z-x)*(w-z)>=0 then
        data[c]=limit((x+4*y+6*z+4*u+w)/16,min(y,u),max(y,u))
      end
    end
  end
  local function between(a,b,k)
    if not b then return false end
    if not a then return k>=.99999 and b or false end
    return a+(b-a)*k
  end
  local colors={color(59,235,121),color(255,66,59),color(204,214,228),color(58,205,255),color(255,176,42)}
  local gridLine=color(235,245,255,.13)
  local trackFill=color(128,146,164,.22)
  local wheelEdge=color(5,9,15,.98)
  local dial={}
  for i=0,35 do
    local angle=(.75+i*1.5/35)*math.pi
    local dx,dy=math.cos(angle),math.sin(angle)
    dial[i]={dx*28,dy*28,dx*32,dy*32}
  end
  local function value(x)
    if type(x)=='number' and x>=0 and x<=1.001 then return min(x,1) end
    return false
  end
  function G.sampleTraces(sim,car,rep)
    local time=rep and sim.replayFrameMs>0 and sim.replayCurrentFrame*sim.replayFrameMs or sim.time
    local h=G.traceHistory
    if not h or h.id~=focusID or h.sid~=car.sessionID or h.session~=sim.currentSessionIndex
        or h.rep~=rep or time<h.last or time-h.last>250 or h.flip~=cfg.flipClutch then
      h={id=focusID,sid=car.sessionID,session=sim.currentSessionIndex,rep=rep,flip=cfg.flipClutch,
        head=0,count=0,last=time,origin=time,tick=-1,live={},phase=0,{},{},{},{},{},
        paths={{breaks={}},{breaks={}},{breaks={}},{breaks={}},{breaks={}}}}
      G.traceHistory=h
    elseif sim.isPaused and not rep then return end
    local sample=(time-h.origin)*.06
    local tick=floor(sample+1e-7)
    h.phase=max(0,sample-tick)
    local src=rep and results[focusID]
    if not src or not src.recorded then src=car end
    local force
    if focusID==0 and (cfg.telFFB or cfg.telFFBBar) then
      if rep then force=results[0] and results[0].ffbFinal
      elseif car.physicsAvailable then force=car.ffbFinal end
    end
    local ffb=type(force)=='number' and force==force and .5+.5*limit(force,-1,1) or false
    local hand=false
    if cfg.telHandbrake then
      if rep and focusID==0 and results[0] and results[0].handbrake~=nil then
        hand=value(results[0].handbrake)
      elseif not rep or car.physicsAvailable and focusID~=0 then
        hand=value(car.handbrake)
      end
    end
    local clutch=value(src.clutch)
    if clutch and not h.flip then clutch=1-clutch end
    local gas,brake=value(src.gas),value(src.brake)
    local live=h.live
    local previous=(h.last-h.origin)*.06
    for j=h.tick+1,tick do
      local k=sample>previous and limit((j-previous)/(sample-previous),0,1) or 1
      local idx=h.head%capacity+1
      h.head=idx
      h[1][idx]=between(live[1],gas,k)
      h[2][idx]=between(live[2],brake,k)
      h[3][idx]=between(live[3],clutch,k)
      h[4][idx]=between(live[4],ffb,k)
      h[5][idx]=between(live[5],hand,k)
      if j>=2 then soften(h,idx) end
    end
    live[1],live[2],live[3],live[4],live[5]=gas,brake,clutch,ffb,hand
    h.count=min(capacity,h.count+tick-h.tick)
    h.tick,h.last=tick,time
  end
  -- Cache screen points until a sample or layout changes. Bound the vertical
  -- error to half a pixel, preserving short peaks and gaps in replay data.
  -- Preserve the signed buffer when changing the display mode.
  local function plotted(channel,x)
    if channel==4 and cfg.telFFBBottom and x then return abs(2*x-1) end
    return x
  end
  local function rebuild(h,channel)
    local data=h[channel]
    local path=h.paths[channel]
    path.x=path.x or {}
    local count,baseX,baseY,lo,hi,prev=0
    local function add(x,y)
      count=count+1
      local p=path[count]
      if not p then p=vec2(0,0) path[count]=p end
      p.x,p.y=ox+x*s,oy+y*s
      path.x[count]=p.x
      path.breaks[count]=not baseX
      baseX,baseY,lo,hi=x,y,-math.huge,math.huge
    end
    local i=(h.head-h.count)%capacity+1
    local tol=.35/s
    for j=capacity-h.count,capacity-1 do
      local value=plotted(channel,data[i])
      i=i%capacity+1
      if value then
        local x,y=13+j,97-value*84
        if not baseX then add(x,y)
        else
          local slope=(y-baseY)/(x-baseX)
          if slope<lo or slope>hi then add(x-1,prev) end
          lo=max(lo,(y-baseY-tol)/(x-baseX))
          hi=min(hi,(y-baseY+tol)/(x-baseX))
          if j==capacity-1 or not data[i] then add(x,y) end
        end
        prev=y
      else baseX=nil end
    end
    path.count=count
  end
  local function curve(h,channel)
    local path,col=h.paths[channel],colors[channel]
    -- Translate cached points by the fractional tick each rendered frame.
    local shift=h.phase*s
    local previous,started=nil,false
    local live=plotted(channel,h.live[channel])
    local tail=live and h.phase>1e-5
    local tip
    if live then
      path.tip=path.tip or vec2(0,0)
      tip=path.tip
      tip.x,tip.y=ox+313*s,oy+(97-live*84)*s
    end
    for i=1,path.count+(tail and 1 or 0) do
      local p
      if i<=path.count then
        p=path[i]
        p.x=max(ox+13*s,path.x[i]-shift)
        if path.breaks[i] then
          if started then ui.pathStroke(col,false,2.4*s) started=false end
          previous=nil
        end
      elseif h[channel][h.head] then p=tip end
      if previous and p then
        if ui.pathStroke then
          if not started then ui.pathLineTo(previous) started=true end
          ui.pathLineTo(p)
        else ui.drawLine(previous,p,col,2.4*s) end
      end
      previous=p
    end
    if started then ui.pathStroke(col,false,2.4*s) end
    if tip then ui.drawCircleFilled(tip,3*s,col,12) end
  end
  -- Keep the recorded channels stable. Only change their display order.
  local defaultOrder='12354'
  local order,seen,previous={},{},nil
  local function displayOrder()
    local key=cfg.telOrder
    if key~=previous then
      previous=key
      for i=1,5 do seen[i]=false end
      if type(key)~='string' or #key~=5 then key=defaultOrder end
      for i=1,5 do
        local n=key:byte(i)-48
        if n<1 or n>5 or seen[n] then key=defaultOrder break end
        seen[n]=true
      end
      for i=1,5 do order[i]=key:byte(i)-48 end
    end
    return order
  end
  function D.telemetryOrder()
    local k=D.menuScale
    if D.btn('orderPanel',(D.orderOpen and '−  ' or '+  ')..T.telOrder,D.width,28,D.orderOpen) then
      D.orderOpen=not D.orderOpen
    end
    if not D.orderOpen then return end
    local items=displayOrder()
    local names={T.throttle,T.brake,T.clutch,'FFB',T.handbrake}
    local function move(i,j)
      items[i],items[j]=items[j],items[i]
      cfg.telOrder=table.concat(items)
      previous=nil
    end
    for i=1,5 do
      local id=items[i]
      D.text(i..'   '..names[id],D.width-84*k,colors[id])
      ui.sameLine()
      if i==1 then ui.dummy(vec2(32*k,26*k))
      elseif D.btn('orderUp'..i,'↑',32*k,26) then move(i,i-1) end
      ui.sameLine()
      if i==5 then ui.dummy(vec2(32*k,26*k))
      elseif D.btn('orderDown'..i,'↓',32*k,26) then move(i,i+1) end
    end
    if D.btn('orderReset',T.reset,D.width,26) then cfg.telOrder=defaultOrder end
  end
  function G.drawTraces(car,rep)
    local h=G.traceHistory
    if not h then return end
    local gas,brake,clutch,ffb=cfg.telGas,cfg.telBrake,cfg.telClutch,cfg.telFFB
    local wheel,gear,speed=cfg.telWheel,cfg.telGear,cfg.telSpeed
    local hand=cfg.telHandbrake
    local n=(gas and 1 or 0)+(brake and 1 or 0)+(clutch and 1 or 0)+(hand and 1 or 0)
    local channels=n+(ffb and 1 or 0)
    local order=displayOrder()
    local pedals,forceBar=cfg.telPedals,cfg.telFFBBar
    local barCount=(pedals and n or 0)+(forceBar and 1 or 0)
    local dialOn=wheel or gear or speed
    local graph=channels>0
    local barX=graph and 326 or 6
    local right=barX+(barCount>0 and (barCount*22+7) or 0)
    local width=right+(dialOn and 101 or 6)
    if not graph and not dialOn and barCount==0 then return end
    panel(rep and 'replayTracesLayout' or 'traces',124,width)
    G.card(0,0,width,124,9)
    h.show=h.show or {}
    h.show[1],h.show[2],h.show[3],h.show[4],h.show[5]=gas,brake,clutch,ffb,hand
    if graph then
      local mask=(gas and 1 or 0)+(brake and 2 or 0)+(clutch and 4 or 0)+(ffb and 8 or 0)+(hand and 16 or 0)+(cfg.telFFBBottom and 32 or 0)
      if h.rendered~=h.tick or h.x~=ox or h.y~=oy or h.scale~=s or h.mask~=mask then
        for i=1,5 do if h.show[i] then rebuild(h,i) end end
        h.rendered,h.x,h.y,h.scale,h.mask=h.tick,ox,oy,s,mask
      end
      for i=0,5 do line(13+i*60,13,13+i*60,97,gridLine,1) end
      for i=0,4 do line(13,13+i*21,313,13+i*21,i==2 and ffb and not cfg.telFFBBottom and trackFill or gridLine,1) end
      for k=5,1,-1 do local i=order[k] if h.show[i] then curve(h,i) end end
      local j=0
      for k=1,5 do
        local i=order[k]
        if h.show[i] then
          local col=colors[i]
          local val=h.live[i]
          local w=302/channels
          local lx=13+j*w
          box(lx,108,10,3,col,1)
          local name=i==1 and M.throttle or i==2 and M.brake or i==3 and M.clutch or i==5 and (channels>=4 and 'HB' or M.handbrake) or 'FFB'
          if i==4 then name=val and (cfg.telFFBBottom and fmt('FFB %.0f%%',abs(val-.5)*200) or fmt('FFB %+.0f%%',(val-.5)*200)) or 'FFB —' end
          D.label(lx+14,100,w-17,19,name,13,white)
          j=j+1
        end
      end
    end
    if barCount>0 then
      local x=barX+5
      for k=1,5 do
        local i=order[k]
        if (i==4 and forceBar) or (i~=4 and pedals and h.show[i]) then
          local val=h.live[i]
          local col=colors[i]
          if i==4 and val then
            val=abs(2*val-1)
            if val>=1 then col=hotRed end
          end
          box(x,13,14,84,trackFill,3)
          if val and val>0 then box(x,97-84*val,14,84*val,col,2) end
          local text=val and floor(val*100+.5) or '—'
          D.label(x-4,100,22,19,text,13,col,center)
          x=x+22
        end
      end
    end
    if not dialOn then return end
    if graph then line(right,13,right,111,gridLine,1) end
    local x,y=right+50,speed and 74 or 62
    if speed then
      local solo=not gear and not wheel
      label(x-49,solo and 44 or 3,98,solo and 36 or 26,floor(abs(car.speedKmh)+.5)..' km/h',solo and 21 or 19,white,center)
    end
    if gear then
      local rev=rpmRatio(car)
      local tint=rev>.94 and red or cfg.accStyle and G.skin.red or G.accent
      for i=0,35 do
        local m=dial[i]
        line(x+m[1],y+m[2],x+m[3],y+m[4],i<rev*36 and tint or trackFill,3)
      end
      G.dialNumber(x-30,y-25,60,48,car.gear<0 and 'R' or car.gear==0 and 'N' or car.gear,40,white,center)
    end
    if wheel then
      local rec=rep and results[focusID]
      local angle=rec and rec.recorded and rec.steer or car.steer
      if type(angle)=='number' and angle==angle then
        local a=math.rad(angle)
        if ui.drawCircle then ui.drawCircle(v(x,y),39*s,trackFill,48,7*s)
        else
          ui.drawCircleFilled(v(x,y),42*s,gridLine,48)
        end
        -- White wheel index with a dark rim, separate from the RPM lights.
        for pass=1,2 do
          local arc=pass==1 and .23 or .19
          local inner,outer=pass==1 and 33.5 or 35,pass==1 and 44 or 42.5
          local tint=pass==1 and wheelEdge or white
          local cs,sn=math.cos(a),math.sin(a)
          local w,h=math.sin(arc),math.cos(arc)
          local lx,ly=sn*h-cs*w,-cs*h-sn*w
          local rx,ry=sn*h+cs*w,-cs*h+sn*w
          ui.pathLineTo(v(x+lx*inner,y+ly*inner))
          ui.pathLineTo(v(x+lx*outer,y+ly*outer))
          ui.pathLineTo(v(x+rx*outer,y+ry*outer))
          ui.pathLineTo(v(x+rx*inner,y+ry*inner))
          ui.pathFillConvex(tint)
        end
        if not gear then label(x-34,y-16,68,32,fmt('%+.0f°',angle),21,white,center) end
      end
    end
  end
end

function G.drawReplayPedals(car)
  panel('replayPedalsLayout')
  G.card(0,0,126,180,7)
  if cfg.accStyle then box(0,0,126,24,G.skin.select) end
  label(4,3,118,20,M.pedals or 'PEDALS',14,white,center)
  local clutch=car.clutch
  local gas,brake=car.gas,car.brake
  local rec=results[focusID]
  if rec and rec.recorded then gas,brake,clutch=rec.gas,rec.brake,rec.clutch end
  if clutch and clutch>=0 and clutch<=1 and not cfg.flipClutch then clutch=1-clutch end
  local function bar(x,name,value,col)
    local ok=type(value)=='number' and value==value and value>=0 and value<=1.001
    box(x,29,30,112,G.pedalBase,3)
    if ok then
      local h=112*limit(value,0,1)
      box(x,141-h,30,h,col,2)
    end
    label(x-3,143,36,17,ok and fmt('%d%%',floor(limit(value,0,1)*100+.5)) or '--',12,white,center)
    label(x-3,160,36,17,name,12,dim,center)
  end
  bar(9,'GAS',gas,G.gas)
  bar(48,'BRK',brake,red)
  bar(87,'CLT',clutch,G.clutch)
end

-- Local proximity radar. Car poses come from the current frame, including on replay seeks.
local radar={}
do
  local range=12
  -- Only the drawing uses these scales. The proximity test still works in metres.
  local markerW,markerL=.95*4.05*1.15,2.3*4.05*1.30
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
    if cfg.accStyle then
      for sign=-1,1,2 do
        line(cx+sign*24,cy-38,cx+sign*24,cy+38,a.inner,1)
        line(cx-24,cy+sign*38,cx+24,cy+sign*38,a.frame,1)
      end
    else outline(.48,a.inner,1) end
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
    -- Apply scale only to the silhouettes, after all distance calculations.
    local carScale=limit(cfg.radarCarSize,50,150)*.01
    local critical=floor(limit(cfg.radarRed,.3,2)*10+.5)/10
    local fade=editing and 1 or limit((range-nearby[n].gap)/2,0,1)
    local a=steps[floor(64*fade+.5)]
    guides(fade,n>0)
    if n>0 then
      -- Side alerts are always active. End sectors are independent.
      if cfg.radarFront then warning(2,closest[2],critical) end
      if cfg.radarRear then warning(4,closest[4],critical) end
      warning(1,closest[1],critical)
      warning(3,closest[3],critical)
      for j=1,n do
        local r=nearby[j]
        local alpha=limit((range-r.gap)/(range-critical),0,1)
        local tintStep=steps[floor(64*alpha+.5)]
        local hw,hl=markerW,markerL
        -- Preserve near-car separation. Compress only the outer part of the range
        -- so that distant cars approach the rim without clipping or stopping there.
        local d=math.sqrt(r.x*r.x+r.z*r.z)
        local k=4.05*1.30
        if d*k>35 then
          local room=max(1,min(19,31-math.sqrt(hw*hw+hl*hl)))
          k=(35+room*(1-math.exp((35-d*k)/room)))/d
        end
        marker(cx+r.x*k,cy-r.z*k,hw*carScale,hl*carScale,r.sn,r.cs,tintStep,false,r.gap<=critical)
      end
    end
    marker(cx,cy,markerW*carScale,markerL*carScale,0,1,a,true,false)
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
G.mapStyle=(function()
-- MyHud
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

end)()(cfg)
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
G.mapDigitSegments={[0]='1111110','0110000','1101101','1111001','0110011','1011011','1011111','1110000','1111111','1111011'}
G.mapDigitLines={{0,0,1,0},{1,0,1,.5},{1,.5,1,1},{0,1,1,1},{0,.5,0,1},{0,0,0,.5},{0,.5,1,.5}}
local function drawMap(sim,car,minimal)
  local tr=initTrack(sim)
  if not tr then return end
  panel(minimal and 'replayMapLayout' or 'map')
  G.card(0,0,278,246,7)
  local road=cfg.accStyle and white or ice
  local zoom=not (minimal and cfg.replayMapFixed or (not minimal and cfg.fixedMap))
  local headingUp=(minimal and cfg.replayMapHeading) or (not minimal and cfg.headingUp)
  local fx,fz=G.mapHeading(tr,car)
  local co,si,angle
  if headingUp then
    -- Rotate the road and every car together. The forward vector becomes
    -- (0,-1) without an angle discontinuity when crossing north.
    co,si=-fz,-fx
  else
    angle=math.rad(minimal and cfg.replayMapRotation or cfg.rotation)
    co,si=math.cos(angle),math.sin(angle)
  end
  if not zoom and not headingUp and tr.angle~=angle then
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
  local radius=limit(minimal and cfg.replayMapRadius or cfg.radius,80,400)
  if zoom then
    cx,cz,k=car.position.x,car.position.z,113/radius
  elseif headingUp then
    cx,cz,k=tr.midX,tr.midZ,tr.turnScale
  end
  local function project(q)
    local x,z=(q.x-cx)*k,(q.z-cz)*k
    return x*co-z*si,x*si+z*co
  end
  -- Join neighbouring samples before stroking. Separate line caps let the
  -- outline show through on bends, especially while the map rotates.
  local function stroke(col,thickness)
    local count,drawn=0,false
    local px,pz,firstX,firstZ
    local function flush(closed)
      if count>1 then
        if ui.pathStroke then ui.pathStroke(col,closed,thickness*s)
        elseif closed then line(px,pz,firstX,firstZ,col,thickness) end
      end
      count=0
    end
    local function point(i)
      local x,z=project(tr.p[i])
      x,z=x+139,z+123
      if count==0 then firstX,firstZ=x,z
      else
        if (x-px)^2+(z-pz)^2<.01 then return end
        -- A chunk may overlap the viewport even when every segment misses it.
        if not drawn and (not zoom or min(px,x)<283 and max(px,x)>-5
            and min(pz,z)<251 and max(pz,z)>-5) then drawn=true end
        if ui.pathStroke then
          if count==1 then ui.pathLineTo(v(px,pz)) end
          ui.pathLineTo(v(x,z))
        else
          line(px,pz,x,z,col,thickness)
          ui.drawCircleFilled(v(px,pz),thickness*s*.5,col,10)
        end
      end
      px,pz,count=x,z,count+1
    end
    if not zoom then
      local step=max(1,floor(tr.n/640))
      for i=0,tr.n-1,step do point(i) end
      if not tr.loop then point(tr.n) end
      flush(tr.loop)
    else
      local dx=(150*abs(co)+134*abs(si))/k
      local dz=(150*abs(si)+134*abs(co))/k
      local function visible(chunk)
        return cx+dx>=chunk.l and cx-dx<=chunk.r and cz+dz>=chunk.t and cz-dz<=chunk.b
      end
      -- Start outside the viewport so a visible finish line is a normal join.
      local offset=0
      if tr.loop then
        for j,chunk in ipairs(tr.chunks) do
          if not visible(chunk) then offset=j break end
        end
      end
      local closed=tr.loop and offset==0
      for j=0,#tr.chunks-1 do
        local chunk=tr.chunks[(j+offset)%#tr.chunks+1]
        if visible(chunk) then
          if count==0 then point(chunk.first) end
          for i=chunk.first+1,chunk.last do
            if not closed or i<tr.n then point(i) end
          end
        else flush(false) end
      end
      flush(closed)
    end
    return drawn
  end
  if zoom then
    ui.pushClipRect(v(0,0),v(278,246),true)
    if not stroke(G.under,10.5) then
      local closest=math.huge
      for j=0,tr.n-1 do
        local p=tr.p[j]
        closest=min(closest,(p.x-cx)^2+(p.z-cz)^2)
      end
      k=min(k,86/max(1,math.sqrt(closest)))
      stroke(G.under,10.5)
    end
    stroke(road,cfg.accStyle and 6 or 8)
  else
    stroke(G.under,6)
    stroke(road,3.2)
  end
  local cause=sim.raceFlagType==ac.FlagType.Caution and sim.raceFlagCause or -1
  local function marker(i)
    local c=ac.getCar(i)
    if not present(c,i) or (i~=focusID and (not c.isActive or c.isHidingLabels)) then return end
    local x,z=project(c.position)
    if zoom and (abs(x)>146 or abs(z)>130) or not zoom and (abs(x)>=130 or abs(z)>=114) then return end
    local p=v(139+x,123+z)
    local pos=(G.mapPositions and G.mapPositions[i]) or c.racePosition or 0
    local numbered=pos>0 and pos<1000
    if not numbered then pos=0 end
    local r=7+(i==cause and 1 or 0)
    if i==focusID then
      G.mapArrow(139+x,123+z,fx*co-fz*si,fx*si+fz*co,zoom,i==cause)
      return
    end
    local tint=G.mapStyle.dot(sim,i,focusID)
    ui.drawCircleFilled(p,(r+1.35)*s,shadow,22)
    ui.drawCircleFilled(p,(r+.85)*s,outline,22)
    ui.drawCircleFilled(p,r*s,tint,22)
    label(139+x-r,123+z-r,2*r,2*r,numbered and tostring(math.floor(pos)) or '?',pos>=100 and 8 or 10,ink,center)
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
G.penalties=race.rp
function G.penaltyChip(r,x,y,h)
  if replay then return end
  local k=G.penalties.get(r.id,ac.getDriverName(r.id))
  if not k then return end
  local ch=min(24,h-3)
  box(x,y+(h-ch)/2,42,ch,color(210,29,48),4)
  label(x,y,42,h,k,min(16,h-4),white,center)
end
local function number(r,x,y,h,compact,selectedBoardRow,classFirst,dy,textDy)
  dy,textDy=dy or 0,textDy or 0
  local code,tint=G.mapStyle.badge(r.id)
  if cfg.accStyle then
    local a=G.skin
    local mine=r.id==focusID
    local left=x
    if not classFirst then left=x-5 end
    local top=y+dy
    local sz=min(31,h-2)
    box(left,top,36,h,code and code~='—' and tint or a.pale)
    if code and code~='—' then
      local dark=tint and .213*tint.r^2.2+.715*tint.g^2.2+.072*tint.b^2.2<.19
      D.label(left+2,top,32,h,code,min(15,h-3),dark and white or a.black,center)
    elseif r.logo and ui.isImageReady(r.logo) then
      ui.drawImage(r.logo,v(left+18-sz/2,top+(h-sz)/2),v(left+18+sz/2,top+(h+sz)/2))
    elseif code then
      D.label(left,top,36,h,'NC',14,ink,center)
    end
    box(left+36,top,46,h,mine and white or a.black)
    D.label(left+36,top,46,h,r.number,min(19,h-3),mine and a.black or white,center)
    if r.pit then
      box(left+83,top,12,h,white)
      label(left+83,top,12,h,'P',12,a.black,center)
    end
    return
  end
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
    G.classChip(badge,top,32,ch,code,tint,textDy,r.logo)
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
  G.splitState=nil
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
-- Session records are independent of the three (or more) splits from one PB lap.
do
  local record,personal,ordinary,empty=color(197,26,232),color(0,177,70),color(241,164,50),color(18,21,28,.91)
  local function offer(t,j,x)
    if valid(x) and (not t[j] or x<t[j]) then t[j]=x end
  end
  local function classify(x,session,pb,legal)
    if not valid(x) then return nil end
    if legal then
      if not session or x<session then return record end
      if pb and x<pb then return personal end
    end
    return ordinary
  end
  function G.updateSectors(sim)
    local car=ac.getCar(focusID)
    if not car then return end
    local n=sim.lapSplits and #sim.lapSplits or 0
    if n==0 and car.currentSplits then n=#car.currentSplits end
    if n<2 or n>32 then G.splitState=nil return end
    local done=limit(car.currentSector or 0,0,n-1)
    local h=G.splitState
    if not h or h.session~=sim.currentSessionIndex or h.kind~=sim.raceSessionType or h.n~=n or clockNow<h.at then
      h={session=sim.currentSessionIndex,kind=sim.raceSessionType,n=n,at=-1e9,records={}}
      G.splitState=h
    end
    local changed=h.id~=focusID or h.sid~=car.sessionID
    local reset=not changed and (done<h.done or car.lapTimeMs+500<h.timer)
    local nextLap=not changed and (car.lapCount~=h.lap or reset)
    if not changed and not nextLap and done==h.done and clockNow-h.at<200 then return end
    h.at=clockNow
    -- Include opponents' individual sector records, even on slower laps.
    -- Keep observed records after a driver leaves the server.
    for i=0,sim.carsCount-1 do
      if i~=focusID then
        local c=ac.getCar(i)
        if present(c,i) then
          local best,last,live=c.bestSplits,c.lastSplits,c.currentSplits
          local a=histories[i]
          local pb=a and a.best.values
          for j=1,n do
            if best then offer(h.records,j,best[j-1]) end
            if pb then offer(h.records,j,pb[j]) end
            if last and c.isLastLapValid~=false then offer(h.records,j,last[j-1]) end
            if live and j<=(c.currentSector or 0) and c.isLapValid~=false then offer(h.records,j,live[j-1]) end
          end
          if c.currentSector and c.currentSector>0 and c.isLapValid~=false then
            offer(h.records,c.currentSector,c.previousSectorTime)
          end
        end
      end
    end
    if changed or nextLap then
      h.id,h.sid,h.lap=focusID,car.sessionID,car.lapCount
      h.cells,h.pb,h.refTime,h.completed={},{},nil,{}
    end
    h.done,h.timer=done,car.lapTimeMs
    local res=results[focusID]
    local best=res and res.best or car.bestLapTimeMs
    local pb=getSplits(car,best,focusID)
    if not pb and car.bestLapSplits and valid(car.bestLapTimeMs)
        and (not valid(best) or best==car.bestLapTimeMs) and not (res and res.lastBad and car.previousLapTimeMs==car.bestLapTimeMs) then
      pb=validated(readTimes(car.bestLapSplits),car.bestLapTimeMs,n)
      best=car.bestLapTimeMs
    end
    if pb and (not h.refTime or best<h.refTime) then
      h.pb,h.refTime={},best
    end
    local live,all,last=car.currentSplits,car.bestSplits,car.lastSplits
    for j=1,n do
      -- Freeze each reference before a new best lap replaces it at the line.
      if not h.pb[j] and pb then h.pb[j]=pb[j] end
      local x=live and live[j-1]
      if j==done and valid(car.previousSectorTime) then x=car.previousSectorTime end
      local personalTime=h.pb[j]
      offer(h.records,j,personalTime)
      if last and car.isLastLapValid~=false then offer(h.records,j,last[j-1]) end
      -- CSP can already include the just-finished sector in bestSplits.
      local own=all and all[j-1]
      if j>done or own~=x then offer(h.records,j,own) end
      if j<=done and valid(x) and not h.cells[j] then
        h.completed[j]=x
        h.cells[j]=classify(x,h.records[j],personalTime,car.isLapValid~=false)
        if car.isLapValid~=false then offer(h.records,j,x) end
      elseif h.cells[j]==record and h.records[j]<h.completed[j] then
        -- A faster split can arrive while we are still on this lap.
        -- Keep the original time even if CSP has rolled its live data forward.
        h.cells[j]=classify(h.completed[j],h.records[j],personalTime,true)
      end
    end
  end
  -- Fixed S1…S32 glyphs from RCBold, packed 4x8. No runtime DWrite
  -- layout for sector labels, including the first frame after joining.
  local sectorUV={}
  for i=0,31 do
    local x,y=(i%4)/4,floor(i/4)/8
    sectorUV[i+1]={vec2(x,y),vec2(x+.25,y+.125)}
  end
  function G.sectorStrip(h,left,right,y)
    local ready=ui.isImageReady('sector-labels.png')
    local pitch=(right-left+1)/h.n
    for j=1,h.n do
      local x=left+(j-1)*pitch
      local fill=h.cells[j] or empty
      box(x,y,pitch-1,18,fill,2)
      if ready and pitch>=16 then
        local uv=sectorUV[j]
        local cx=x+(pitch-1)*.5
        local half=min(18,(pitch-1)*(j<10 and 1.15 or .75))
        ui.drawImage('sector-labels.png',v(cx-half,y+9-half*.5),v(cx+half,y+9+half*.5),
          fill==ordinary and ink or white,uv[1],uv[2])
      end
    end
  end
end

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
  G.mapPositions=G.mapPositions or {}
  for id in pairs(G.mapPositions) do G.mapPositions[id]=nil end
  for i=1,n do
    G.mapPositions[grid[i].id]=i
    grid[i].rank=i
    if cl and G.mapStyle.byCar[grid[i].id]==cl then
      G.classSize=G.classSize+1
      if grid[i].id==focusID then G.classPos=G.classSize end
    end
    if grid[i].id==focusID then me=i end
  end
  if details and n>0 and mode==1 and not (replay and cfg.replayAutoV14) then
    local tr=initTrack(sim)
    local pace=valid(grid[me].best) and grid[me].best or fastest or max(1,sim.trackLengthM)*25
    local ahead,behind={},{}
    local loop=not tr or tr.loop
    for i=1,n do
      local r=grid[i]
      if i~=me and r.active and r.p>=0 and r.p<=1 then
        local d=r.p-grid[me].p
        if loop then d=(d+.5)%1-.5 end
        r.distance=d
        local side=d>=0 and ahead or behind
        side[#side+1]=r
      end
    end
    local function byDistance(a,b)
      if abs(a.distance)==abs(b.distance) then return a.id<b.id end
      return abs(a.distance)<abs(b.distance)
    end
    table.sort(ahead,byDistance) table.sort(behind,byDistance)
    local full=replay and cfg.replayAutoV14
    local frontCount,backCount=full and n or 4,full and n or 3
    -- On circuits the farthest unused cars behind are the next cars
    -- reached going forward. Keep the closest neighbours on each side.
    if loop and not full then
      while #ahead<frontCount and #behind>backCount do
        local r=table.remove(behind)
        r.distance=r.distance+1
        ahead[#ahead+1]=r
      end
      while #behind<backCount and #ahead>frontCount do
        local r=table.remove(ahead)
        r.distance=r.distance-1
        behind[#behind+1]=r
      end
    end
    near={}
    local function include(r)
      r.gap,r.estimated=relativeGap(r.id,r.distance,sim,pace)
      near[#near+1]=r
    end
    for i=min(frontCount,#ahead),1,-1 do include(ahead[i]) end
    near[#near+1]=grid[me]
    for i=1,min(backCount,#behind) do include(behind[i]) end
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
-- Only decorative elements follow the theme. Flags, temperatures, class
-- colours, gaps, shift lights and telemetry retain their original meaning.
do
  local original={}
  for _,key in ipairs({'rank','active','light','focusLine','pack','watched','sprintBlue','selfAccent','selfName','selfFill'}) do
    original[key]=G[key]
  end
  local choices={'2F92FF','00C3E5','00C19C','4CCA58','DFB432','FF8228','FF404A','F449A5','AE70FF','767AFF','DDE5ED'}
  local swatches={}
  local function decode(hex)
    return color(tonumber(hex:sub(1,2),16),tonumber(hex:sub(3,4),16),tonumber(hex:sub(5,6),16))
  end
  for i,key in ipairs(choices) do swatches[i]=decode(key) end
  function G.applyAccent()
    local key=cfg.accStyle and choices[1] or cfg.hudAccent
    if G.themeKey==key then return end
    if not key:match('^%x%x%x%x%x%x$') then key=choices[1] end
    G.themeKey=key
    D.lastContrast=nil
    if key==choices[1] then
      for k,c in pairs(original) do G[k]=c end
      G.accent=blue
      return
    end
    local c=decode(key)
    local function mix(k,w,a)
      return rgbm(c.r*k+w,c.g*k+w,c.b*k+w,a or 1)
    end
    local luma=.213*c.r+.715*c.g+.072*c.b
    local k=min(1,.43/max(luma,.01))
    G.accent=c
    G.rank,G.sprintBlue=mix(k,0),mix(k*.9,0)
    G.active,G.light,G.focusLine=c,mix(.32,.68),mix(.64,.36,.92)
    G.pack,G.watched=mix(k*.76,0),mix(k,0)
    G.selfAccent,G.selfName=mix(.8,.2),mix(.32,.68)
    G.selfFill={}
    for i=1,22 do G.selfFill[i]=mix(k*.46,0,.84*i/22) end
  end
  -- Keep hue and saturation when passing through white or black.
  local hue,sat,value,lastHex=0,0,1,nil
  local spectrum={color(255,0,0),color(255,255,0),color(0,255,0),color(0,255,255),
    color(0,0,255),color(255,0,255),color(255,0,0)}
  local clearWhite,pureWhite,black=rgbm(1,1,1,0),rgbm(1,1,1,1),rgbm(0,0,0,1)
  local function syncPicker()
    if lastHex==cfg.hudAccent then return end
    lastHex=cfg.hudAccent
    local c=decode(lastHex)
    local r,g,b=c.r,c.g,c.b
    value=max(r,g,b)
    local span=value-min(r,g,b)
    if value>0 then sat=span/value end
    if span>0 then
      if value==r then hue=((g-b)/span%6)/6
      elseif value==g then hue=((b-r)/span+2)/6
      else hue=((r-g)/span+4)/6 end
    end
  end
  local function pickerColor(brightness)
    local function channel(shift)
      local t=(6*hue+shift)%6
      return brightness*(1-sat*limit(min(t,4-t),0,1))
    end
    return rgbm(channel(5),channel(3),channel(1),1)
  end
  local function field(id,w,h)
    local clicked=ui.invisibleButton(id,vec2(w,h))
    local a=ui.itemRectMin()
    if clicked or ui.itemActive() then return a,ui.mouseLocalPos() end
    return a
  end
  function D.spectrum()
    syncPicker()
    local k=D.menuScale
    local side=floor(min(320*k,(D.width-16*k)*.735))
    local pad=(D.width-side*1.3)*.5
    ui.dummy(vec2(1,4*k))
    ui.offsetCursorX(pad)
    local a,p=field('##hueSat',side,side)
    ui.sameLine()
    ui.dummy(vec2(.20*side-8*k,side))
    ui.sameLine()
    local b,q=field('##brightness',.10*side-8*k,side)
    local inset=9*k
    if p then
      hue=limit((p.x-a.x)/side,0,1)
      sat=limit(1-(p.y-a.y)/side,0,1)
    elseif q then
      value=limit(1-(q.y-b.y-inset)/(side-2*inset),0,1)
    end
    local selected=pickerColor(value)
    if p or q then
      local function byte(x) return floor(255*x+.5) end
      lastHex=fmt('%02X%02X%02X',byte(selected.r),byte(selected.g),byte(selected.b))
      if cfg.hudAccent~=lastHex then cfg.hudAccent=lastHex end
    end
    -- Six hue intervals, then a white alpha ramp for saturation.
    local gradient=ui.drawRectFilledMultiColor
    for i=1,6 do
      local l,r=spectrum[i],spectrum[i+1]
      gradient(vec2(a.x+(i-1)*side/6,a.y),vec2(a.x+i*side/6,a.y+side),l,r,r,l)
    end
    gradient(a,vec2(a.x+side,a.y+side),clearWhite,clearWhite,pureWhite,pureWhite)
    local marker=vec2(a.x+hue*side,a.y+(1-sat)*side)
    ui.drawCircle(marker,8*k,ink,28,4*k)
    ui.drawCircle(marker,8*k,pureWhite,28,2*k)
    local x=a.x+side+13*k
    ui.drawRectFilled(vec2(x,a.y),vec2(b.x-9*k,a.y+side),D.edge,5*k)
    ui.drawRectFilled(vec2(x+2*k,a.y+2*k),vec2(b.x-11*k,a.y+side-2*k),selected,4*k)
    local cx=b.x+(.10*side-8*k)*.5
    local top,bottom=b.y+inset,b.y+side-inset
    local bright=pickerColor(1)
    local r=7*k
    ui.drawCircleFilled(vec2(cx,top),r,bright,20)
    ui.drawCircleFilled(vec2(cx,bottom),r,black,20)
    gradient(vec2(cx-r,top),vec2(cx+r,bottom),bright,bright,black,black)
    local thumb=vec2(cx,bottom-(bottom-top)*value)
    ui.drawCircleFilled(thumb,9*k,D.tile,24)
    ui.drawCircleFilled(thumb,5.5*k,pureWhite,24)
    ui.dummy(vec2(1,4*k))
  end
  function D.hudPalette()
    if cfg.accStyle then return end
    local k=D.menuScale
    D.section('HUD  /  '..T.colors)
    local w=(D.width-8*k*(#choices-1))/#choices
    for i,hex in ipairs(choices) do
      if i>1 then ui.sameLine() end
      if ui.invisibleButton('##accent'..i,vec2(w,27*k)) then cfg.hudAccent=hex end
      local a,b=ui.itemRectMin(),ui.itemRectMax()
      local selected=cfg.hudAccent==hex
      if selected or ui.itemHovered() then ui.drawRectFilled(a,b,selected and white or dim,4*k) end
      ui.drawRectFilled(vec2(a.x+2*k,a.y+2*k),vec2(b.x-2*k,b.y-2*k),ink,3*k)
      ui.drawRectFilled(vec2(a.x+3*k,a.y+3*k),vec2(b.x-3*k,b.y-3*k),swatches[i],2*k)
    end
    local half=floor((D.width-8*k)/2)
    if D.btn('hudSpectrum','  # '..cfg.hudAccent,half,28,D.fullSpectrum) then
      D.fullSpectrum=not D.fullSpectrum
    end
    local p=ui.itemRectMin()
    ui.drawRectFilled(vec2(p.x+5*k,p.y+5*k),vec2(p.x+23*k,p.y+23*k),decode(cfg.hudAccent),3*k)
    ui.sameLine()
    if D.btn('accentReset',T.reset..'  ·  #2F92FF',half,28) then cfg.hudAccent=choices[1] end
    if D.fullSpectrum then D.spectrum() end
    G.applyAccent()
  end
end

function G.focusBoardRow(y,rh,cw)
  -- Leave a gap between the position and the highlighted driver name.
  cw=cw or 1700
  local left,right=67,cw-6
  local fill=G.selfFill[limit(floor(G.darkness('board')+.5),0,22)]
  if fill then box(left-2,y+1,right-left+4,rh-2,fill,3) end
  for x=left,right,right-left do
    box(x-3,y+1,6,rh-2,G.rim,2)
    box(x-2,y+2,4,rh-4,G.selfAccent,2)
  end
  G.row(0,y,cw,rh,true,left)
end
G.lightBand=color(190,210,235,.135)
function G.rowBand(id)
  if base==G.shades[0] then return nil end
  -- Keep the contrast on both transparent and opaque backgrounds.
  return G.darkness(id)>=55 and G.lightBand or G.shades[22]
end
-- Per-driver sector snapshots, shared by the main board and MFD Overall.
G.intervalCache={}
function G.updateIntervals(sim)
  if replay or sim.raceSessionType~=ac.SessionType.Race then
    G.intervalCache={}
    return
  end
  local ordered={}
  for i=0,sim.carsCount-1 do
    local c=ac.getCar(i)
    if present(c,i) and c.racePosition>0 then
      ordered[#ordered+1]={id=i,car=c,pos=c.racePosition}
    end
  end
  table.sort(ordered,function(a,b) return a.pos==b.pos and a.id<b.id or a.pos<b.pos end)
  local previous,classes,seen=nil,{},{}
  for _,r in ipairs(ordered) do
    local c,id=r.car,r.id
    local cl=G.mapStyle.classKey(id)
    local classPrev=classes[cl]
    local key=tostring(c.lapCount)..':'..tostring(c.currentSector)
    local entry=G.intervalCache[id] or {}
    G.intervalCache[id]=entry
    seen[id]=true
    local function snapshot(slot,other)
      local old=entry[slot]
      if not other then entry[slot]=nil return end
      if not old or old.key~=key or old.ahead~=other.id then
        local gap=ac.getGapBetweenCars(id,other.id)
        entry[slot]={key=key,ahead=other.id,gap=type(gap)=='number' and gap>=0 and gap<9999 and gap or nil,
          laps=max(0,(other.car.lapCount or 0)-(c.lapCount or 0))}
      end
    end
    snapshot('overall',previous)
    snapshot('class',classPrev)
    previous=r
    classes[cl]=r
  end
  for id in pairs(G.intervalCache) do if not seen[id] then G.intervalCache[id]=nil end end
end
function G.interval(id,other,byClass)
  local e=G.intervalCache[id]
  local v=e and e[byClass and 'class' or 'overall']
  if v and v.ahead==other then return v.gap,v.laps end
end
G.boardHeader=color(177,185,196,.97)
function G.gapCell(x,y,h,value,fs)
  if cfg.accStyle then
    G.blade(x+5,y+1,150,h,G.skin.red)
    D.label(x+17,y,126,h,value,fs,white,center)
  else label(x,y,160,h,value,fs,G.ahead,center) end
end
local function standings()
  local total=#grid
  if total<1 then return end
  local sim=ac.getSim()
  local raceGap=not replay and sim.raceSessionType==ac.SessionType.Race
  local size=32
  local pages=math.ceil(total/size)
  if follow then page=math.ceil(me/size) follow=false end
  if page>pages then page=1 end
  local first=(page-1)*size+1
  local rows=min(size,total-first+1)
  local rh=min(34,floor(816/min(size,total)))
  local height=rows*rh+29+(pages>1 and 33 or 0)
  -- Race: BEST LAP, TOTAL TIME, LAPS and INTERVAL.
  local cw=raceGap and 1500 or 1700
  panel('board',height,raceGap and cw or nil)
  if not cfg.accStyle then G.card(0,0,cw,height,7)
  elseif pages>1 then box(0,height-33,cw,33,base) end
  box(0,0,cw,26,cfg.accStyle and white or G.boardHeader,cfg.accStyle and 0 or 6)
  line(2,26,cw-2,26,G.under,1)
  D.label(0,0,66,26,D.hudWord('posShort'),15,ink,center)
  D.label(75,0,285,26,D.hudWord('driver'),15,ink)
  D.label(368,0,300,26,D.hudWord('car'),15,ink)
  D.label(cfg.accStyle and 808 or 776,0,44,26,D.hudWord('number'),15,ink,center)
  local sw=396/max(1,sectors)
  if raceGap then
    D.label(1028,0,200,26,M.totalTime,15,ink,center)
    D.label(1236,0,86,26,D.hudWord('laps'),15,ink,center)
    D.label(1330,0,160,26,M.interval,15,ink,center)
    D.label(868,0,150,26,(M.best..' / '..M.lap),15,ink,center)
  else
    for j=1,sectors do label(898+(j-1)*sw,0,sw,26,'S'..j,15,ink,center) end
    D.label(1295,0,144,26,(M.best..' / '..M.lap),15,ink,center)
    D.label(1440,0,86,26,D.hudWord('laps'),15,ink,center)
    D.label(1529,0,160,26,D.hudWord('delta'),15,ink,center)
  end
  local fs=min(20,rh-6)
  local band=G.rowBand('board')
  for n=1,rows do
    local i=first+n-1
    local r=grid[i]
    local y,h=27+(n-1)*rh,rh-2
    local mine=r.id==focusID
    if cfg.accStyle then
      -- Use the same pixel edges for the number and the driver strip.
      -- Start the strip inside the opaque tab to avoid a seam at any scale.
      local top=(floor(oy+(y+1)*s+.5)-oy)/s
      local bottom=(floor(oy+(y+1+rh)*s+.5)-oy-max(1,floor(2*s+.5)))/s
      local height=bottom-top
      local k=height/32
      box(34,top,cw-34,height,base)
      if band and i%2==0 then box(34,top,cw-34,height,band) end
      if mine then box(34,top,cw-34,height,G.skin.highlight) end
      ui.pathLineTo(v(2,bottom))
      ui.pathLineTo(v(2+8*k,top+11*k))
      ui.pathBezierCurveTo(v(2+11*k,top+3*k),v(2+16*k,top),v(2+25*k,top),8)
      ui.pathLineTo(v(66,top))
      ui.pathLineTo(v(66-8*k,bottom-11*k))
      ui.pathBezierCurveTo(v(66-11*k,bottom-3*k),v(66-16*k,bottom),v(66-25*k,bottom),8)
      ui.pathFillConvex(mine and white or G.skin.red)
      D.label(10,top,48,height,i,fs,mine and ink or white,center)
    else
      if band and i%2==0 then box(2,y+1,cw-4,rh-1,band) end
      if mine then G.focusBoardRow(y,rh,cw)
      else G.row(0,y,cw,rh,false) end
      if i==1 then
        G.leaderBadge(13,y+3,41,h-4)
        label(1,y+2,65,h,i,min(21,h-2),ink,center)
      else
        G.position(13,y+3,41,h-4,mine)
        label(1,y+2,65,h,i,fs,mine and ink or white,center)
      end
    end
    number(r,776,y,h,false,mine,nil,1,1)
    -- Keep both RP and the yellow pit marker clear of the timing columns.
    local penaltyX=cfg.accStyle and 725 or 729
    G.penaltyChip(r,penaltyX,y+1,h)
    local name=shortName(r)
    if mine then label(76,y+1,278,h,name,fs,ink) end
    label(75,y,278,h,name,fs,mine and not cfg.accStyle and G.selfName or white)
    G.fontRegular()
    label(368,y,(not replay and sim.isOnlineRace and penaltyX or cfg.accStyle and 771 or 776)-376,h,r.car,fs,mine and white or dim)
    if raceGap then
      if cfg.accStyle and valid(r.best) then
        G.blade(874,y+1,143,h,r.best==fastest and G.skin.fast or white)
        D.label(886,y,119,h,(r.approx and '~' or '')..lapTime(r.best),fs,r.best==fastest and white or ink,center)
      else
      label(868,y,150,h,valid(r.best) and ((r.approx and "~" or "")..lapTime(r.best)) or "—",fs,valid(r.best) and (r.best==fastest and G.violet or white) or dim,center)
      end
      -- Total race time: updates when the car crosses the line (leaderboard value).
      local info=lb[r.id]
      local total=info and info.total
      label(1028,y,200,h,valid(total) and lapTime(total) or '—',fs,valid(total) and white or dim,center)
      label(1236,y,86,h,r.laps==0 and '0' or tostring(r.laps)..(M==L.en and 'L' or ''),fs,white,center)
      if i>1 then
        local gap,behind=G.interval(r.id,grid[i-1].id,false)
        behind=behind or 0
        if behind>=1 and (not gap or gap*1000>=(fastest or 90000)*.9) then
          G.gapCell(1330,y,h,fmt(behind==1 and '+%d lap' or '+%d laps',behind),fs)
        elseif gap then
          G.gapCell(1330,y,h,fmt('+%.3f',gap),fs)
        end
      end
    end
    for j=1,raceGap and 0 or sectors do
      local value=r.splits and r.splits[j]
      local x=898+(j-1)*sw
      local record=value and value==mins[j]
      if cfg.accStyle and value then
        G.blade(x,y+1,sw,h,record and G.skin.purple or j%2==0 and G.skin.grey or G.skin.pale)
        D.label(x+sw*.09,y,sw*.82,h,lapTime(value)..(r.derived==j and '*' or ''),fs-2,record and white or ink,center)
      elseif value then
        if record then box(x+3,y+1,sw-6,h-2,G.sector,4) end
        label(x+3,y,sw-6,h,lapTime(value)..(r.derived==j and '*' or ''),min(fs-1,(sw-12)/4.3),record and white or dim,center)
      else label(x,y,sw,h,'—',16,dim,center) end
    end
    G.fontBold()
    if not raceGap then
      if valid(r.best) then
        local best=r.best==fastest
        if cfg.accStyle then
          G.blade(1295,y+1,144,h,best and G.skin.fast or white)
          D.label(1307,y,120,h,(r.approx and '~' or '')..lapTime(r.best),fs,best and white or ink,center)
        else label(1295,y,144,h,(r.approx and "~" or "")..lapTime(r.best),fs,best and G.violet or white,center) end
        if not best then
          G.gapCell(1529,y,h,fmt('+%.3f',(r.best-fastest)/1000),fs)
        end
      else label(1295,y,144,h,'—',fs,dim,center) end
      label(1440,y,86,h,r.laps==0 and valid(r.best) and '1+' or tostring(r.laps)..(M==L.en and 'L' or ''),fs,white,center)
    end
  end
  if pages>1 then
    local y=height-33
    line(6,y,cw-6,y,G.divider,1)
    label(32,y,cw-55,33,fmt('%s %d / %d     >     %s',D.hudWord('page'),page,pages,keys.page:boundTo() or '—'),16,dim,finish)
  end
end

-- Page icons mirror only the pages configured for this session.
-- Only capture actual clicks over a control. HUD coordinates include the
-- panel's scale, per-car position and the shared layout offset.
G.mouseTint=color(235,245,255,.19)
function G.mfdPointer(width,height)
  G.mx,G.my=nil,nil
  if editing or open then return end
  local gui,sim=ac.getUI(),ac.getSim()
  if not gui.mousePos or gui.wantCaptureMouse or sim.isWindowForeground==false or
    (not replay and (gui.wantCaptureKeyboard or sim.isPaused or sim.isInMainMenu)) then return end
  local x,y=(gui.mousePos.x-ox)/s,(gui.mousePos.y-oy)/s
  if x>=0 and x<width and y>=0 and y<height then
    G.mx,G.my=x,y
    G.leftClick,G.rightClick=gui.isMouseLeftKeyClicked,gui.isMouseRightKeyClicked
  end
end
function G.hit(x,y,w,h)
  return G.mx and G.mx>=x and G.mx<x+w and G.my>=y and G.my<y+h
end
function G.point()
  if ui.setMouseCursor and ui.MouseCursor then ui.setMouseCursor(ui.MouseCursor.Hand) end
end
function G.queueMFD(target,id,dir,index)
  if G.mfdClick then return end
  ui.captureMouse(true)
  G.mfdClick={source=mode,target=target,id=id,dir=dir,index=index,rep=replay}
end
function G.mfdLauncher()
  panel('mfd')
  G.mfdPointer(410,282)
  if not G.mx then return end
  local hot=G.hit(161,0,88,30)
  box(161,0,88,30,G.sprintHeader,4)
  box(161,28,88,2,cfg.accStyle and G.skin.red or G.accent)
  label(161,0,88,28,'MFD  +',16,hot and white or dim,center)
  if hot then
    G.point()
    if G.leftClick then G.queueMFD(-1) end
  end
end
function G.mfdRow(row,j,y,accent)
  local left=cfg.accStyle and 213 or 208
  local hover=not row.locked and G.hit(6,y,398,28)
  local button=hover and G.mx>=left and G.mx<left+70
  local value=hover and G.mx>=left+70
  local minus=button and not row.forward and G.mx<left+35
  if hover then
    G.point()
    box(6,y+1,398,26,G.mouseTint,2)
    if G.leftClick or G.rightClick then
      local dir=0
      if button then dir=minus and -1 or 1
      elseif value or row.toggle or G.rightClick then dir=G.rightClick and not row.forward and -1 or 1 end
      G.queueMFD(nil,row.id,dir,j)
    end
  end
  if row.locked then return end
  if G.mx then
    local function key(x,w,sign,hot)
      box(x,y+3,w,22,hot and white or G.shades[42],3)
      label(x,y+2,w,23,sign,18,hot and ink or accent,center)
    end
    if row.forward then key(left+2,66,'+',button)
    else
      key(left+2,31,'−',minus)
      key(left+37,31,'+',button and not minus)
    end
  else label(left,y,70,27,row.forward and '+  >' or '<  – / +  >',14,accent,center) end
end

function G.heading(y,h,title,width,static)
  width=width or 410
  local interactive=not static and G.mx
  if cfg.accStyle and not interactive then
    if mode>2 and not replay then
      G.fontRegular()
      G.sprintText(8,y,width-16,h,title,16,white,center)
      G.fontBold()
    else
      local tw=G.width(title,14) or 95
      local w=limit(tw+38,98,width-12)
      ui.pathLineTo(v(0,y+h))
      ui.pathLineTo(v(0,y+3))
      ui.pathLineTo(v(w-20,y+3))
      ui.pathLineTo(v(w,y+h))
      ui.pathFillConvex(G.sprintHeader)
      D.label(6,y+3,w-25,h-3,title,14,white,center)
    end
    return
  end
  if cfg.accStyle then box(0,y,width,h,G.sprintHeader) end
  D.label(13,y,width-220,h,title,18,white)
  local x,cy=width-49,y+h/2
  if interactive then
    local close=G.hit(width-30,y,30,h)
    if close then
      box(width-30,y+1,28,h-2,G.skin.select,2)
      G.point()
      if G.leftClick then G.queueMFD(0) end
    end
    line(width-21,cy-5,width-11,cy+5,white,1.8)
    line(width-21,cy+5,width-11,cy-5,white,1.8)
  elseif static then x=width-23 end
  for i=5,1,-1 do
    if (i==1 and cfg.rel) or (i==2 and cfg.overall) or
        (not replay and (i==3 and cfg.electronics or i==4 and cfg.pit or i==5 and cfg.cockpit)) then
      local chosen=mode
      local hot=interactive and G.hit(x-17,y,34,h)
      if hot then
        G.point()
        box(x-16,y+1,32,h-2,G.mouseTint,3)
        if G.leftClick then G.queueMFD(i) end
      end
      local c=(hot or chosen==i) and white or G.silver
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
      elseif i==5 then
        box(x-8,cy-5,16,11,c,2)
        box(x-4,cy-7,8,3,c,1)
        ui.drawCircleFilled(v(x,cy),4*s,ink,14)
        ui.drawCircleFilled(v(x,cy),2*s,c,12)
      else
        box(x-7,cy-7,10,13,c,1.3)
        box(x-5.5,cy-5.5,7,5,ink,.5)
        box(x-8,cy+5,12,2,c,.6)
        line(x+4,cy-6,x+7,cy-3,c,1.4)
        line(x+7,cy-3,x+7,cy+4,c,1.4)
        line(x+7,cy+4,x+2,cy+4,c,1.4)
      end
      if chosen==i then box(x-10,y+h-2,20,2,cfg.accStyle and G.skin.red or G.active,1) end
      x=x-(static and 41 or 36)
    end
  end
end

-- A car leading the session may appear anywhere in Relative, or be off the panel.
function G.driverRank(y,rank,mine,whiteSelf)
  local first=rank==1
  local x,w,h=first and 5 or 7,first and 32 or 28,first and 26 or 22
  local top=y+17.5-h/2
  if mine and whiteSelf then
    G.position(x,top,w,h,true)
  elseif first then
    G.leaderBadge(x,top,w,h)
  else
    box(x-1,top-1,w+2,h+2,G.rim,5)
    box(x,top,w,h,mine and G.watched or G.pack,4)
    box(x+3,top+1,w-6,1,G.frost,1)
  end
  label(x,y,w,35,rank,first and 21 or rank>99 and 15 or 18,(first or mine and whiteSelf) and ink or white,center)
end

-- Pit and electronics logic uses the original AC names, even after a language change.
D.rowKeys={['Turbo Boost']='turboBoost',['FFB Gain']='ffbGain',['Brake Bias']='bias',['Engine Map']='engineMap',['Engine Brake']='engineBrake',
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
local function miniGrid(sim,minimal)
  -- The broadcast list uses the whole ordered grid, not the live class slice.
  local relative=not minimal and mode==1
  local raceOverall=not relative and not replay and sim.raceSessionType==ac.SessionType.Race
  local list=relative and near or grid
  local blueID=relative and sim.raceFlagType==ac.FlagType.FasterCar and sim.raceFlagCause or -1
  local mePos=me
  local fast=fastest
  local classFiltered=false
  if not relative and not minimal then
    -- Always restrict Overall to the player's class, even before class discovery.
    local playerID=replay and focusID or 0
    local cl=G.mapStyle.classKey(playerID)
    classFiltered=true
    list,fast,mePos={},nil,1
    for _,r in ipairs(grid) do
      if r.id==playerID or G.mapStyle.classKey(r.id)==cl then
        list[#list+1]=r
        if r.id==playerID then mePos=#list end
        if valid(r.best) and (not fast or r.best<fast) then fast=r.best end
      end
    end
  end
  local first=relative and 1 or limit(mePos-3,1,max(1,#list-6))
  local count=min(minimal and 20 or (relative and 8 or 7),#list)
  local visibleRanks
  if not relative and not minimal then
    visibleRanks={}
    local start=max(1,mePos-4)
    if start>1 then visibleRanks[#visibleRanks+1]=1 end
    for i=start,min(#list,mePos+3) do visibleRanks[#visibleRanks+1]=i end
    count=#visibleRanks
  end
  if minimal then
    local maxFirst=max(1,#list-count+1)
    if G.replayStyle~=cfg.accStyle or G.replayScrollFocus~=focusID or G.replayScrollSession~=sim.currentSessionIndex then
      G.replayStyle=cfg.accStyle
      G.replayScrollFocus,G.replayScrollSession=focusID,sim.currentSessionIndex
      G.replayFirst=nil
    end
    if not G.replayFirst then
      for i,r in ipairs(list) do if r.id==focusID then G.replayFirst=i-floor(count/2) break end end
    end
    first=limit(G.replayFirst or 1,1,maxFirst)
    G.replayFirst=first
  end
  -- Class codes use the badge slot even if no image has been loaded.
  local compact=not cfg.accStyle and not G.mapStyle.multi
  if compact then
    for n=1,count do
      local r=list[visibleRanks and visibleRanks[n] or first+n-1]
      if r.logo and ui.isImageReady(r.logo) then compact=false break end
    end
  end
  -- Column order: position, name, class, number (total width unchanged).
  local nameX=44
  local nameWidth=127
  local nameEnd=nameX+nameWidth
  local classX=nameEnd+6
  local width=42+(compact and 73 or 107)+nameWidth+116
  if minimal then width=42+107+nameWidth+116; compact=false end
  local header=raceOverall and 46 or 26
  if raceOverall then width=width+232 end
  if not replay and sim.isOnlineRace then
    width=width+46
    if cfg.accStyle then classX=classX+46 end
  end
  panel(minimal and 'replayRelativeLayout' or 'mfd',header+count*36,width)
  if minimal and #list>count and not editing then
    local gui=ac.getUI()
    local mx,my=(gui.mousePos.x-ox)/s,(gui.mousePos.y-oy)/s
    if not gui.wantCaptureMouse and mx>=0 and mx<width and my>=0 and my<26+count*36 then
      local ok,wheel=pcall(function() return ui.mouseWheel() end)
      if not ok or type(wheel)~='number' then
        ok,wheel=pcall(function() return gui.mouseWheel end)
      end
      if ok and type(wheel)=='number' and wheel~=0 then
        first=limit(first-(wheel>0 and 1 or -1)*max(1,floor(abs(wheel))),1,#list-count+1)
        ui.captureMouse(true)
      end
      if mx>=width-9 and my>=26 and gui.isMouseLeftKeyDown then
        first=limit(1+floor((my-26)/(count*36)*(#list-count)+.5),1,#list-count+1)
        ui.captureMouse(true)
      end
    end
    G.replayFirst=first
  end
  if cfg.accStyle then
    if raceOverall then box(0,26,width,header-26,base) end
  else G.card(0,0,width,header+count*36,7) end
  if not minimal then G.mfdPointer(width,header+count*36) end
  G.heading(0,26,D.heading(relative and 'relative' or 'overall'),width,minimal)
  if raceOverall then
    label(width-343,26,112,20,(M.best..' / '..M.lap),13,dim,finish)
    label(width-227,26,112,20,M.totalTime,13,dim,finish)
    label(width-111,26,101,20,M.interval,13,dim,finish)
  end
  local band=G.rowBand('mfd')
  for n=1,count do
    local r=list[visibleRanks and visibleRanks[n] or first+n-1]
    local y=header+(n-1)*36
    local mine=r.id==focusID
    local shownRank=relative and r.rank or minimal and first+n-1 or visibleRanks[n]
    if cfg.accStyle then
      box(36,y,width-36,34,base)
      if mine then box(36,y,width-36,34,G.skin.highlight) end
      box(0,y,36,34,mine and white or G.skin.red)
      D.label(0,y,36,34,shownRank,20,mine and ink or white,center)
    else
      if band and n%2==0 then box(2,y+1,width-4,35,band,2) end
      G.row(0,y,width,36,mine)
      G.driverRank(y,shownRank,mine,not minimal and not replay and r.id==0)
    end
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
      if mine and not cfg.accStyle then box(nameX-5,y+7,2,21,yellow,1) end
    end
    local name=shortName(r)
    if not r.textWidth then
      r.textWidth=G.width(name,19) or 0
    end
    local fs=r.textWidth>nameWidth and max(14,19*nameWidth/r.textWidth) or 19
    local nameColor=(hovered or replay and mine and not cfg.accStyle) and yellow or white
    if relative and not mine then
      local orange=cfg.accStyle and G.skin.orange or G.ahead
      local cyan=cfg.accStyle and G.skin.cyan or G.behind
      local raceSession=sim.raceSessionType==ac.SessionType.Race
      local state=raceSession and not replay and G.relativeLaps and G.relativeLaps[r.id]
      if state and state.turns and state.turns>0 then
        nameColor=state.direction==1 and orange or cyan
      elseif state and state.recovered then
        nameColor=white
      elseif r.id==blueID then
        nameColor=raceSession and orange or cyan
      elseif raceSession and r.distance then
        -- Signed race progress avoids a false lap change across the finish line.
        local ref=grid[me]
        local lead=0
        if ref.raceLap and r.raceLap and ref.raceLap>=0 and r.raceLap>=0 and ref.p>=0 and ref.p<=1 then
          lead=(ref.raceLap-r.raceLap)+(ref.p-r.p)
        end
        if r.rank>me and (r.distance>=0 or lead>=1) then
          nameColor=cyan
        elseif r.rank<me and (r.distance<0 or lead<=-1) then
          nameColor=orange
        end
      end
    end
    label(nameX,y,nameWidth,34,name,fs,nameColor)
    number(r,classX,y,34,compact,nil,true)
    if not replay and sim.isOnlineRace then G.penaltyChip(r,cfg.accStyle and classX-46 or width-(raceOverall and 343 or 111)-46,y,34) end
    local value,col='—',white
    local res=results[r.id]
    local flash=G.relativeLaps and G.relativeLaps[r.id]
    if raceOverall then
      label(width-343,y,112,34,valid(r.best) and ((r.approx and '~' or '')..lapTime(r.best)) or '—',17,valid(r.best) and (r.best==fast and G.violet or white) or dim,finish)
      local info=lb[r.id]
      local total=info and info.total
      label(width-227,y,112,34,valid(total) and lapTime(total) or '—',17,valid(total) and white or dim,finish)
      if shownRank>1 then
        local gap,behind=G.interval(r.id,list[shownRank-1].id,classFiltered)
        behind=behind or 0
        if behind>=1 and (not gap or gap*1000>=(fastest or 90000)*.9) then
          value=fmt(behind==1 and '+%d lap' or '+%d laps',behind) col=G.ahead
        elseif gap then value=fmt('+%.3f',gap) col=G.ahead end
      end
    elseif relative and not minimal and not replay and flash and flash.left>0 and valid(flash.ms) then
      value=lapTime(flash.ms)
      col=flash.unknown and white or flash.bad and hotRed or green
    elseif relative and not mine then
      value=fmt(minimal and '%+.3f' or '%+.1f',r.gap)
      col=r.distance>=0 and G.ahead or G.behind
    elseif not relative then
      if replay and valid(r.best) then
        value=(r.approx and '~' or '')..lapTime(r.best)
        col=r.best==fast and green or white
      elseif not replay and sim.raceSessionType==ac.SessionType.Race and shownRank>1 then
        local gap,behind=G.interval(r.id,list[shownRank-1].id,classFiltered)
        if behind and behind>=1 and (not gap or gap*1000>=(fast or 90000)*.9) then
          value=fmt(behind==1 and '+%d lap' or '+%d laps',behind) col=G.ahead
        elseif gap then value=fmt('+%.3f',gap) col=G.ahead end
      elseif valid(r.best) then
        if r.best==fast then value=lapTime(r.best)
        else value=fmt('+%.3f',(r.best-fast)/1000) col=G.ahead end
      end
    end
    if not raceOverall and not relative and not replay and not sim.isOnlineRace and valid(r.best) then
      -- Keep the gap as a second line when the offline standings have a PB.
      local gap=value:sub(1,1)=='+'
      label(width-111,y,101,gap and 19 or 34,lapTime(r.best),gap and 17 or 19,
        r.best==fast and green or white,finish)
      if gap then label(width-111,y+19,101,15,value,14,col,finish) end
    else
      if cfg.accStyle then
        if col==G.ahead then col=G.skin.orange
        elseif col==G.behind or value=='—' then col=G.skin.cyan end
      end
      D.label(width-111,y,101,34,value,19,col,finish)
    end
  end
  if minimal and #list>count then
    local trackH=count*36-4
    local thumbH=max(12,trackH*count/#list)
    box(width-5,28,3,trackH,G.divider,1)
    box(width-5,28+(trackH-thumbH)*(first-1)/(#list-count),3,thumbH,cfg.accStyle and white or G.accent,1)
  end
end

-- Bindings only edit an explicitly selected row. Opening a page never writes a setting.
local entries,ttl,warning={},0,0
local function add(title,value,change,id,repeatable)
  entries[#entries+1]={title=title,value=value,change=change,id=id or title,repeatable=repeatable}
end
function G.cycleValue(value,lo,hi,d,step)
  step=step or 1
  local n=value+d*step
  if n>hi+1e-7 then return lo end
  if n<lo-1e-7 then return hi end
  return limit(n,lo,hi)
end
local function switch(title,active,fn)
  add(title,active and 'ON' or 'OFF',function() return fn(not active) end)
  entries[#entries].toggle=true
end
function G.pitLimiter(sim,c)
  if sim.isPitsSpeedLimiterForced then
    add('Pit Limiter',M.auto,function() return false end)
    entries[#entries].locked=true
  elseif ac.simulateCustomHotkeyPress and type(c.manualPitsSpeedLimiterEnabled)=='boolean' then
    switch('Pit Limiter',c.manualPitsSpeedLimiterEnabled,function(on)
      if G.limiterPending~=nil then return false end
      if ac.simulateCustomHotkeyPress('__EXT_PIT_LIMITER',3)==false then return false end
      G.limiterPending,G.limiterWait=on,.6
      return true
    end)
  end
end
function G.cockpit(sim)
  local f=P.fov(sim)
  if f then
    add('FOV',fmt('%.1f°',f),function(d)
      return P.adjust('userFov',P.setFov,limit(f+.5*d,10,120))
    end,nil,true)
  end
  if not ac.getOnboardCameraParams or not ac.setOnboardCameraParams then return end
  local ok,seat=pcall(ac.getOnboardCameraParams,0)
  if not ok or not seat or not seat.position then return end
  local function axis(key,name)
    local val=seat.position[key]
    add(name,fmt('%+.1f cm',val*100),function(d)
      local live=ac.getOnboardCameraParams(0)
      local pos=live.position
      pos[key]=pos[key]+d*.005
      live.position=pos
      return ac.setOnboardCameraParams(0,live,true)
    end,'seat/'..key,true)
  end
  axis('x',M.seatSide)
  axis('y',M.seatHeight)
  axis('z',M.seatDepth)
  add(M.seatPitch,fmt('%+.1f°',seat.pitch),function(d)
    local live=ac.getOnboardCameraParams(0)
    live.pitch=limit(live.pitch+.1*d,-45,45)
    return ac.setOnboardCameraParams(0,live,true)
  end,'seat/pitch',true)
end
local function electronics(c)
  if c.brakesCockpitBias and c.brakesBiasLimitUp>c.brakesBiasLimitDown then
    add('Brake Bias',fmt('%.1f%%',100*c.brakeBias),function(d)
      local inc=c.brakesBiasStep
      if inc>.05 then inc=inc/100 end
      ac.setBrakeBias(G.cycleValue(c.brakeBias,c.brakesBiasLimitDown,c.brakesBiasLimitUp,d,inc>0 and inc or .005))
    end)
  end
  if c.absModes>0 then add('ABS',c.absMode,function(d) ac.setABS(G.cycleValue(c.absMode,0,c.absModes,d)) end) end
  if c.tractionControlModes>0 then add('TC',c.tractionControlMode,function(d) ac.setTC(G.cycleValue(c.tractionControlMode,0,c.tractionControlModes,d)) end) end
  if c.tractionControl2Modes>1 then
    add('TC 2',c.tractionControl2,function(d)
      ac.simulateCustomHotkeyPress(d>0 and '__EXT_TC2_UP' or '__EXT_TC2_DOWN',1)
    end)
  end
  if c.fuelMaps and c.fuelMaps>0 then
    add('Engine Map',c.fuelMap,function(d)
      ac.simulateCustomHotkeyPress('__EXT_ENGINEMAP_UP',1)
    end)
    entries[#entries].forward=true
  end
  if c.hasEngineBrakeSettings and c.engineBrakeSettingsCount>1 then
    add('Engine Brake',c.currentEngineBrakeSetting+1,function(d)
      ac.setEngineBrakeSetting(G.cycleValue(c.currentEngineBrakeSetting,0,c.engineBrakeSettingsCount-1,d))
    end)
  end
  if c.adjustableTurbo and ac.setTurboWastegate and c.turboWastegates then
    local idx=0
    if ac.isTurboWastegateAdjustable then
      for i=0,min(8,c.turboCount or 1)-1 do
        if ac.isTurboWastegateAdjustable(i) then idx=i break end
      end
    end
    local percent=floor(c.turboWastegates[idx]*100+.5)
    add('Turbo Boost',percent..'%',function(d)
      return P.adjust('userTurbo',ac.setTurboWastegate,limit(percent+10*d,0,100)/100)
    end,nil,true)
  end
  if ac.setFFBMultiplier and type(c.ffbMultiplier)=='number' then
    local percent=floor(c.ffbMultiplier*100+.5)
    add('FFB Gain',percent..'%',function(d)
      return P.adjust('userFFB',ac.setFFBMultiplier,limit(percent+d,0,200)/100)
    end,nil,true)
  end
  if c.headlightsAreHeadlights then switch('Lights',c.headlightsActive,ac.setHeadlights) end
  if c.wiperModes>1 then
    add('Wipers',c.wiperSelectedMode==0 and 'OFF' or c.wiperSelectedMode,function(d)
      ac.setWiperMode(G.cycleValue(c.wiperSelectedMode,0,c.wiperModes-1,d))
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
    local x=toggle and (p.value==p.max and p.min or p.max) or G.cycleValue(p.value,p.min,p.max,d)
    if x==p.value then return true end
    return ac.setPitstopSpinnerValue(p.name,x,preset)
  end,'pit/'..p.name,t=='fuel' or t=='pressure')
  entries[#entries].kind=t
  entries[#entries].toggle=toggle
end
local function pitstop(sim,c)
  G.pitLimiter(sim,c)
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
  return i==1 and cfg.rel or i==2 and cfg.overall or i==3 and cfg.electronics or i==4 and cfg.pit or i==5 and cfg.cockpit
end
local function rebuild(sim,c)
  entries={}
  ttl=.15
  if not c or not c.physicsAvailable or replaying(sim) then return end
  if mode==3 then electronics(c)
  elseif mode==4 then pitstop(sim,c)
  elseif mode==5 then G.cockpit(sim) end
  cursor=limit(cursor,1,max(1,#entries))
end
local repeatTime,heldID,repeatDir=0,nil,0
-- Both directions share the same ring. Page 0 (hidden) is always available.
local function advance(sim,c,step,last)
  G.scrollFirst=nil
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
end
-- Process HUD input on the next update, just like wheel/key events.
function G.mouseMFD(click,sim,c)
  if not click or click.source~=mode or click.rep~=replay or open or not cfg.enabled or not cfg.mfd then return false end
  local page=click.target
  if page then
    if page==-1 then advance(sim,c,1,replay and 2 or 5) return true end
    if page==0 then replayPage(0) return true end
    if not enabled(page) or replay and page>2 then return false end
    if page~=mode then
      local old,oldCursor=mode,cursor
      mode,cursor,heldID,age,warning=page,1,nil,1,0
      G.scrollFirst=nil
      if mode>2 then
        rebuild(sim,c)
        if #entries==0 then
          mode,cursor=old,oldCursor
          if old>2 then rebuild(sim,c) end
          warning=1.6
        end
      end
    end
    return true
  end
  if mode<3 or replay or sim.isPaused or not c or not c.physicsAvailable then return false end
  heldID=nil
  rebuild(sim,c)
  local row=entries[click.index]
  if not row or row.id~=click.id or row.locked then return true end
  cursor=click.index
  if click.dir~=0 then G.activateMFD(row,click.dir,false) end
  return true
end
function G.activateMFD(live,dir,apply)
  local ok,accepted=pcall(live.change,dir,apply)
  if not ok or accepted==false then warning=1.6 heldID=nil end
  ttl=0
end
local function replayNavigation(click,sim)
  if not cfg.enabled or not cfg.mfd or keys.close:pressed() then replayPage(0) return end
  if G.mouseMFD(click,sim,nil) then return end
  local step=pageStep()
  if step then
    advance(nil,nil,step,2)
    replayPage(mode)
  end
end
function G.resumePage(sim,c)
  if G.pageReady then return end
  local saved=P.lastPage()
  local page=saved and saved.page or 0
  if page>=3 and not c.physicsAvailable then return end
  G.pageReady=true
  if page==0 or not enabled(page) then return end
  mode,cursor,heldID,age,warning=page,1,nil,1,0
  G.scrollFirst=nil
  if page>=3 then
    rebuild(sim,c)
    if #entries==0 then mode=0 return end
    for i,item in ipairs(entries) do
      if item.id==saved.row then cursor=i break end
    end
    G.scrollFirst=saved.first
  end
end
function G.savePage()
  local item=mode>=3 and entries[cursor]
  P.remember(mode,item and item.id or '',item and G.scrollFirst or 1)
end
local function navigate(sim,c,dt,click)
  if G.limiterPending~=nil then
    G.limiterWait=G.limiterWait-dt
    if c.manualPitsSpeedLimiterEnabled==G.limiterPending or sim.isPitsSpeedLimiterForced then
      G.limiterPending=nil
      ttl=0
    elseif G.limiterWait<=0 then
      G.limiterPending=nil
      if mode==4 then warning=1.6 end
    end
  end
  if keys.close:pressed() then mode,heldID=0,nil return end
  if G.mouseMFD(click,sim,c) then return end
  local step=pageStep()
  if step then advance(sim,c,step,5) return end
  if mode<3 then return end
  ttl=ttl-dt
  warning=max(0,warning-dt)
  if ttl<=0 then rebuild(sim,c) end
  if #entries==0 then advance(sim,c,1,5) return end
  if keys.up:pressed() then cursor=(cursor-2)%#entries+1 return end
  if keys.down:pressed() then cursor=cursor%#entries+1 return end
  local item=entries[cursor]
  if item.locked then heldID=nil return end
  local apply=keys.apply:pressed()
  local dir=apply and 1 or keys.more:pressed() and 1 or keys.less:pressed() and -1 or 0
  if dir~=0 then
    heldID,repeatDir,repeatTime=item.id,dir,.44
  elseif item.repeatable and heldID==item.id and ((repeatDir<0 and keys.less:down()) or (repeatDir>0 and keys.more:down())) then
    repeatTime=repeatTime-dt
    if repeatTime<=0 then dir,repeatTime=repeatDir,.095 end
  else heldID=nil end
  if dir==0 or replaying(sim) or sim.isPaused or not c.physicsAvailable then return end
  rebuild(sim,c)
  local live=entries[cursor]
  if not live or live.id~=item.id then heldID=nil return end
  G.activateMFD(live,dir,apply)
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
        state.measured=a.used
      end
      a.used=nil
    end
    a.last,a.n,a.p=f,n,pos
  end
  function planner.update(sim,dt)
    if replay or sim.currentSessionIndex<0 then return end
    local car=ac.getCar(0)
    if not car then return end
    if state.pending or state.index~=sim.currentSessionIndex or state.kind~=sim.raceSessionType then
      start(sim)
    end
    if car.physicsAvailable and not sim.isInMainMenu and state.kind~=R then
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
  function planner.requiredFuel(laps,burn)
    return laps*burn+(cfg.idleFuel and 1 or 0)
  end
  function planner.summary(sim)
    local length,pace,burn=state.length,state.best,state.measured or state.acBurn
    if state.duration~='' then
      local v=num(state.duration)
      if state.fixed then length=v and v==floor(v) and v<=65534 and v or nil
      else length=v and v<=10080 and floor(v*60000+.5) or nil end
    end
    if state.lap~='' then
      local v=parseTime(state.lap); pace=v and floor(v*1000+.5) or nil
    end
    if sim.fuelConsumptionRate==0 then burn=0 end
    if state.burn~='' then burn=num(state.burn) end
    local laps=length
    if not state.fixed then
      laps=length and valid(pace) and pace>=1000 and math.ceil(length/pace) or nil
      local extra=state.override
      if extra==nil then extra=state.extra end
      if laps and extra then laps=laps+1 end
    end
    local total=laps and burn and burn<1000 and math.ceil(planner.requiredFuel(laps,burn)-1e-5) or nil
    return {
      {T.race..' / '..(state.fixed and T.laps or T.timer),length and (state.fixed and tostring(length) or fmt('%g min',length/60000)) or '—'},
      {T.last..' / '..T.burn,burn and fmt('%.2f L/%s',burn,T.lap) or '—'},
      {T.qual..' / '..T.best,valid(pace) and lapTime(pace) or '—'},
      {T.fuel..' / '..T.needed,total and fmt('%d L',total) or '—'}
    }
  end
  function planner.visible(sim)
    return cfg.enabled and cfg.fuelPlan and not replaying(sim) and
      (editing or sim.raceSessionType==Q or sim.raceSessionType==R and sim.isInMainMenu)
  end
  function planner.overlay(sim)
    panel('fuelPlan')
    G.card(0,0,340,152,6)
    if cfg.accStyle then box(0,0,340,29,G.skin.select) else box(0,0,4,152,G.accent,2) end
    D.label(10,0,320,30,T.fuel..' / '..T.calculator,19,white,center)
    for i,r in ipairs(planner.summary(sim)) do
      local y=30+(i-1)*30
      line(9,y,331,y,G.divider,1)
      D.label(10,y,207,30,r[1],15,dim)
      D.label(219,y,111,30,r[2],i==4 and 23 or 17,i==4 and r[2]~='—' and green or white,finish)
    end
  end
  local function calculate(sim,car)
    local fixed=state.fixed
    local burn=state.measured or state.acBurn
    local src=state.measured and 'HUD' or 'AC'
    if sim.fuelConsumptionRate==0 then burn,src=0,T.off end
    local auto=state.length
    D.text(T.fuel..'     /     '..T.race)
    D.text(T.fuelExplain1,nil,dim)
    D.text(T.fuelExplain2,nil,dim)
    D.text(T.fuelExplain3,nil,dim)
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
    if D.toggle('idleFuel','+1 L  ·  '..T.idleFuel,cfg.idleFuel) then cfg.idleFuel=not cfg.idleFuel end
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
    local total=planner.requiredFuel(laps,burn)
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
    D.text(T.reserve..(cfg.idleFuel and '   + 1 L' or '   + 0 L'),nil,dim)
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
  race.retire(i,results[i])
  finishes[i],race.inbox[i]=nil,nil
  G.intervalCache={}
  if G.relativeLaps then G.relativeLaps[i]=nil end
  if i==0 then G.joinFrames=nil personal.reset() end
  results[i],lb[i],histories[i],traces[i],pressures[i]=nil,nil,nil,nil,nil
  age=1
end
if ac.onClientDisconnected then ac.onClientDisconnected(resetDriver) end
if ac.onClientConnected then ac.onClientConnected(resetDriver) end

ac.onSessionStart(function()
  race.inbox={}
  race.rp.newSession()
  G.relativeLaps=nil
  G.limiterPending=nil
  G.mfdClick=nil
  G.pageReady=nil
  G.traceHistory=nil
  G.intervalCache={}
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

-- Track section metadata: never invent official corner numbers.
G.replayTurnCache = {}
function G.replayTurn(car)
  local p=car.splinePosition
  if type(p)~='number' or p<0 then return nil end
  p=p%1
  local id=ac.getTrackFullID and ac.getTrackFullID() or ''
  local mode=cfg.replayTurnSource
  local function safe(f,...) if type(f)=='function' then local ok,v=pcall(f,...); if ok then return v end end end
  local cache=G.replayTurnCache[id]
  if not cache then
    cache={sections={}}; G.replayTurnCache[id]=cache
    local paths={}
    local path=safe(ac.getTrackDataFilename,'sections.ini')
    if type(path)=='string' and path~='' then paths[#paths+1]=path end
    local root=ac.getFolder(ac.FolderID.ContentTracks)..'/'
    local base=safe(ac.getTrackID) or id
    local layoutID=safe(ac.getTrackLayout) or ''
    if layoutID~='' then paths[#paths+1]=root..base..'/'..layoutID..'/data/sections.ini' end
    paths[#paths+1]=root..id..'/data/sections.ini'
    paths[#paths+1]=root..base..'/data/sections.ini'
    for _,file in ipairs(paths) do
      local raw=safe(io.load,file)
      if type(raw)=='string' then
        for block in raw:gmatch('%[SECTION_%d+%]([^%[]*)') do
          local a=tonumber(block:match('IN%s*=%s*([%d%.%-]+)'))
          local b=tonumber(block:match('OUT%s*=%s*([%d%.%-]+)'))
          local name=block:match('TEXT%s*=%s*([^\r\n;]+)')
          if a and b and name and a>=0 and a<=1 and b>=0 and b<=1 then
            cache.sections[#cache.sections+1]={a=a,b=b,text=name:match('^%s*(.-)%s*$')}
          end
        end
        if #cache.sections>0 then break end
      end
    end
    table.sort(cache.sections,function(a,b) return a.a<b.a end)
    for i,v in ipairs(cache.sections) do
      local name=v.text
      local number, suffix=name:match('^[Tt](%d+)%s*[-:]?%s*(.*)$')
      if not number then number,suffix=name:match('^[Tt][Uu][Rr][Nn]%s+(%d+)%s*[-:]?%s*(.*)$') end
      if number then v.text='T'..number..(suffix~='' and ' - '..suffix or '')
      else v.text='T'..i..(name~='' and ' - '..name or '') end
    end
  end
  local function lookup(sections)
    local previous, distance
    for _,v in ipairs(sections) do
      if (v.a<=v.b and p>=v.a and p<v.b) or (v.a>v.b and (p>=v.a or p<v.b)) then return v.text end
      local d=(p-v.a)%1
      if not distance or d<distance then previous,distance=v.text,d end
    end
    return previous
  end
  if mode~='AI' and #cache.sections>0 then return lookup(cache.sections) end
  if mode=='OFFICIAL' then return nil end
  if not cache.ai then
    local sim=ac.getSim()
    if not safe(ac.hasTrackSpline) or sim.trackLengthM<1 then return nil end
    local n=limit(math.ceil(sim.trackLengthM/8),200,3000)
    local pts={}
    for i=0,n do
      local q=safe(ac.trackProgressToWorldCoordinate,i/n)
      if not q or q.x~=q.x or q.z~=q.z then return nil end
      pts[i]={x=q.x,z=q.z}
    end
    local active,first,sign={},nil,nil
    for i=2,n-2 do
      local a,b,c=pts[i-2],pts[i],pts[i+2]
      local ux,uz=b.x-a.x,b.z-a.z
      local vx,vz=c.x-b.x,c.z-b.z
      local angle=math.atan2(ux*vz-uz*vx,ux*vx+uz*vz)
      local dir=abs(angle)>0.09 and (angle>0 and 1 or -1) or 0
      if first and dir~=sign then
        if i-first>=3 then active[#active+1]={a=first/n,b=i/n,text='T~'..(#active+1)} end
        first=nil
      end
      if dir~=0 and not first then first=i; sign=dir end
    end
    if first and n-1-first>=3 then active[#active+1]={a=first/n,b=(n-1)/n,text='T~'..(#active+1)} end
    cache.ai=active
  end
  return lookup(cache.ai)
end

-- Independent per-driver finish-line display for MFD Relative.
-- Count passes in race order, independent of the wrapped Relative display
-- and of when the server updates lapCount at the timing line.
function G.trackLapping(d,player,c,ref)
  local a,b=player.splinePosition,c.splinePosition
  local pa,pb=player.racePosition,c.racePosition
  if not ref or not c.isActive or not player.isActive or pa<=0 or pb<=0 or pa==pb
      or a<0 or a>1 or b<0 or b>1 then
    d.direction,d.turns,d.recovered=nil,nil,nil
    return
  end
  -- Positive direction means the opponent is leading.
  local dir=pb<pa and 1 or -1
  local phase=((b-a)*dir)%1
  local raw=max(0,math.floor(((d.n-ref.n)+(b-a))*dir))
  local da=(a-(d.a or a)+.5)%1-.5
  local db=(b-(d.b or b)+.5)%1-.5
  if d.direction~=dir or d.reference~=ref or da<-.01 or db<-.01 or da>.04 or db>.04 then
    d.turns,d.recovered=raw,nil
  elseif phase-d.phase<-.8 then
    d.turns,d.recovered=d.turns+1,nil
  elseif phase-d.phase>.8 then
    if d.turns>0 then
      d.turns=d.turns-1
      if d.turns==0 then d.recovered=phase end
    end
  elseif d.recovered then
    d.recovered=min(d.recovered,phase)
    if phase>d.recovered+.002 then d.recovered=nil end
  end
  d.direction,d.reference,d.phase,d.a,d.b=dir,ref,phase,a,b
end

function G.updateRelativeLaps(sim, dt, rep)
  if rep then G.relativeLaps=nil; return end
  local kind=sim.raceSessionType
  if not G.relativeLaps or G.relativeSession~=sim.currentSessionIndex or G.relativeKind~=kind then
    G.relativeLaps={}
    G.relativeSession,G.relativeKind=sim.currentSessionIndex,kind
  end
  local elapsed=sim.isPaused and 0 or max(0,dt or 0)
  local player=kind==ac.SessionType.Race and ac.getCar(0)
  for i=0,sim.carsCount-1 do
    local c=ac.getCar(i)
    if present(c,i) then
      local n=completed(c.lapCount)
      local sn=completed(c.sessionLapCount)
      local prev=c.previousLapTimeMs
      local d=G.relativeLaps[i]
      if not d or d.sid~=c.sessionID or n<d.n or sn<d.sn then
        d={sid=c.sessionID,n=n,sn=sn,prev=prev,left=0}
        G.relativeLaps[i]=d
      else
        d.left=max(0,d.left-elapsed)
        local changed=valid(prev) and prev~=d.prev
        if n>d.n or sn>d.sn then
          if not d.recent or d.recent>2 then d.pending=0 end
        end
        if changed and not d.pending and (not d.recent or d.recent>2) then
          d.pending=0
        end
        if d.pending~=nil then
          d.pending=d.pending+elapsed
          if valid(prev) and (changed or n>d.n or sn>d.sn) then
            d.ms,d.bad,d.left=prev,c.isLastLapValid==false,5
            d.pending=nil
            d.recent=0
          end
        elseif changed and d.recent and d.recent<2 then
          d.ms,d.bad=prev,c.isLastLapValid==false
        end
        if d.recent then d.recent=d.recent+elapsed end
        local rr=results[i]
        if sim.isOnlineRace then
          d.unknown=true
          if rr and rr.last==d.ms then d.bad=rr.lastBad; d.unknown=rr.pending end
        elseif i==0 and rr and rr.last==d.ms then
          d.bad=rr.lastBad; d.unknown=rr.pending
        end
        d.n,d.sn,d.prev=n,sn,prev
      end
      if player and i>0 then G.trackLapping(d,player,c,G.relativeLaps[0]) end
    else G.relativeLaps[i]=nil end
  end
end

local replayRenderFrame
D.releaseVersion = '1.3.2'
if ac.log then ac.log('[MyHud] v1.3.2 loaded') end
function D.checkUpdate()
  if D.updateState=='checking' then return end
  D.availableVersion=nil
  D.updateError=nil
  D.updateState='checking'
  if not web or not web.get then D.updateState='error' D.updateError=T.error..' · GitHub API / E01' return end
  local ok,requestError=pcall(web.get,'https://api.github.com/repos/xMyKell/MyHud/releases/latest',
    {['User-Agent']='MyHud', ['Accept']='application/vnd.github+json'},function(err,response)
      D.updateState='error'
      if err then D.updateError=tostring(err) return end
      if not response then D.updateError=T.error..' · GitHub API / E02' return end
      if response.status~=200 then D.updateError='HTTP '..tostring(response.status) return end
      if type(response.body)~='string' then D.updateError=T.error..' · GitHub API / E03' return end
      local tag=response.body:match('"tag_name"%s*:%s*"([^"%s]+)"')
      if not tag then D.updateError=T.error..' · GitHub API / E04' return end
      -- GitHub tags use v1.3.2. Also accept legacy v.1.0.2 and plain versions.
      local version=tag:gsub('^[vV]%.?', '')
      local a,b,c=version:match('^(%d+)%.(%d+)%.(%d+)$')
      if not a then D.updateError=T.error..' · GitHub API / E05 · '..tag return end
      a,b,c=tonumber(a),tonumber(b),tonumber(c)
      local x,y,z=D.releaseVersion:match('^(%d+)%.(%d+)%.(%d+)$')
      x,y,z=tonumber(x),tonumber(y),tonumber(z)
      if a>x or a==x and (b>y or b==y and c>z) then
        D.availableVersion=string.format('%d.%d.%d',a,b,c)
        D.updateState='available'
      else D.updateState='current' end
    end)
  if not ok then D.updateState='error' D.updateError=tostring(requestError) end
end
function script.update(dt)
  P.select()
  local gui,sim=ac.getUI(),ac.getSim()
  local rep=replaying(sim)
  if rep and sim.frame~=nil and replayRenderFrame==sim.frame then return end
  replayRenderFrame=rep and sim.frame or nil
  local frame=rep and sim.replayCurrentFrame or -1
  if rep~=replay and editing then setEditing(false) end
  if rep~=replay or rep and (frame<lastFrame or frame>lastFrame+90) then
    traces,lastSample={},-1e9
    clearResults()
    resetHistory()
    age=1
    if mode>=3 then mode=0 end
    heldID=nil
  end
  if rep~=replay then
    G.replayTabOpen=false
    race.inbox,race.retired={},{}
    G.pageReady,G.mfdClick=nil,nil
    mode,cursor=0,1
  end
  replay,lastFrame=rep,frame
  if not P.restored and not rep and not sim.isInMainMenu and not sim.isPaused then P.restore() end
  G.penalties.poll(sim,gui.dt or dt,rep)
  lapsUpdate(sim,gui.dt or dt)
  G.updateRelativeLaps(sim,gui.dt or dt,rep)
  if track==false then G.retryMap=(G.retryMap or 0)-dt end
  planner.update(sim,gui.dt or dt)
  if rep and cfg.replayAutoV14 or cfg.map or cfg.mfd or cfg.board or cfg.timing and cfg.position then
    G.mapStyle.refresh(sim,gui.dt or dt,false)
  end
  G.updateIntervals(sim)
  local strip=cfg.timing and cfg.timer and cfg.sectorStrip and not (rep and cfg.replayAutoV14)
  if cfg.board or editing or strip then capture(sim) end
  if strip then G.updateSectors(sim) else G.splitState=nil end
  if cfg.enabled and (rep and cfg.replayAutoV14 or cfg.mfd and cfg.rel) then sample(sim) end
  local click=G.mfdClick
  G.mfdClick=nil
  local capturing=input.poll(keys,gui,gui.dt or dt,replay)
  if capturing or (not replay and (gui.wantCaptureKeyboard or sim.isInMainMenu)) or editing then
    sharedLook(false)
    if cfg.hold then
      showBoard(open and keys.board.tabHeld and not capturing and not editing
        and not sim.isInMainMenu and cfg.enabled and cfg.board or false)
    end
    heldID=nil
    return
  end
  if keys.hud:pressed() then cfg.enabled=not cfg.enabled end
  -- Only explicit toggles persist. Temporary hides and hold presses do not.
  if not cfg.enabled or not cfg.board then showBoard(false)
  elseif replay and cfg.replayAutoV14 then
    -- Keep replay-only toggles separate from the saved driving layout.
    local b=keys.board
    if not cfg.tabExclusive or b.key~=9 or b.mod~=0 then
      G.replayTabOpen=false
      showBoard(false)
    elseif cfg.hold then
      G.replayTabOpen=false
      showBoard(b.tabHeld or b.tabPress)
    else
      if b.tabPress then G.replayTabOpen=not G.replayTabOpen end
      showBoard(G.replayTabOpen)
    end
  elseif cfg.hold then showBoard(keys.board:down() or keys.board.tabPress or keys.board.tabHeld)
  else
    if keys.board:pressed() then cfg.boardOpen=not cfg.boardOpen end
    showBoard(cfg.boardOpen)
  end
  if open and keys.page:pressed() then page,follow=page+1,false end
  if replay then
    sharedLook(false)
    if not cfg.replayAutoV14 and not gui.appsHidden and not gui.uiHidden then replayNavigation(click,sim) end
    return
  end
  local before=mode
  if not cfg.mfd or not cfg.enabled then mode,G.pageReady=0,nil end
  local visible=cfg.enabled and cfg.mfd and not gui.appsHidden and not gui.uiHidden
  if visible and not sim.isPaused then
    local c=ac.getCar(0)
    if c then
      G.resumePage(sim,c)
      local previous,oldCursor=mode,cursor
      navigate(sim,c,dt,click)
      if previous~=mode or oldCursor~=cursor then
        G.pageReady=true
        G.savePage()
      end
    end
  else heldID=nil end
  -- OFF, Relative and Overall allow shared camera buttons.
  sharedLook(not sim.isPaused and mode<3 and before<3)
end

local function drawMFD(sim,c)
  if mode<=2 then miniGrid(sim) return end
  if #entries==0 then return end
  local pit=mode==4
  local top=pit and 76 or 30
  local rows=min(#entries,14)
  local height=top+28*rows+27
  panel('mfd',height)
  G.mfdPointer(410,height)
  local first=limit(G.scrollFirst or 1,1,#entries-rows+1)
  first=limit(first,max(1,cursor-rows+1),cursor)
  if rows<#entries and G.hit(0,top,410,rows*28) then
    local wheel=ac.getUI().mouseWheel or 0
    if wheel~=0 then
      first=limit(first+(wheel>0 and -1 or 1),1,#entries-rows+1)
      cursor=limit(cursor,first,first+rows-1)
      ui.captureMouse(true)
    end
  end
  if G.scrollFirst~=first then
    G.scrollFirst=first
    if not editing and not replay and G.pageReady then G.savePage() end
  end
  if pit then
    local function cell(x,w,title,value)
      G.card(x,0,w,42,5)
      if cfg.accStyle then box(x,0,w,17,G.skin.pale) end
      D.label(x,0,w,17,title,13,cfg.accStyle and ink or dim,center)
      label(x,17,w,25,value,16,white,center)
    end
    cell(0,98,D.heading('grip'),fmt('%.0f%%',sim.roadGrip*100))
    cell(102,187,D.heading('air')..'  /  '..D.heading('track'),fmt('%.0f°C     /     %.0f°C',sim.ambientTemperature,sim.roadTemperature))
    cell(293,117,D.heading('wind'),fmt('%.0f km/h',sim.windSpeedKmh))
  end
  G.card(0,top-29,410,height-top+29,7)
  G.heading(top-29,29,D.heading(pit and 'pit' or mode==5 and 'camera' or 'electronics'))
  for n=1,rows do
    local j=first+n-1
    local row=entries[j]
    local y=top+(n-1)*28
    if cfg.accStyle then
      if j==cursor then box(6,y+1,398,26,G.skin.select)
      elseif pit and (row.kind=='compound' or row.kind=='pressure') then box(6,y,398,28,G.lightBand) end
    else G.row(0,y,410,28,j==cursor) end
    if j==cursor and not cfg.accStyle then
      box(1,y+3,4,22,G.active,1)
      box(281,y+3,116,22,G.rank,4)
    end
    local accent=cfg.accStyle and pit and row.kind=='pressure' and j~=cursor and G.skin.pressure or white
    D.label(13,y,193,27,D.rowName(row),16,accent,cfg.accStyle and finish or start)
    G.mfdRow(row,j,y,accent)
    D.label(cfg.accStyle and 291 or 283,y,cfg.accStyle and 105 or 113,27,D.value(row.kind=='compound' and D.compound(row.value) or row.value),17,accent,cfg.accStyle and start or center)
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
    D.label(80,height-26,317,26,info,14,cfg.accStyle and pit and G.skin.pressure or dim,finish)
  end
end

function script.fuelSetup()
  P.select()
  local sim=ac.getSim()
  if not planner.visible(sim) or not sim.isInMainMenu then return end
  ui.pushDWriteFont(D.special(T) and (D.font..';Weight=Bold') or bold)
  local w=ui.availableSpaceX()
  D.text(T.fuel..' / '..T.calculator,w,white)
  for i,r in ipairs(planner.summary(sim)) do
    D.text(r[1]..'   '..r[2],w,i==4 and green or white)
  end
  ui.popDWriteFont()
end

-- Hold only the initial online HUD draws. Updates, controls and sampling
-- continue. Do not rely on a running session clock in the pits.
function G.joinReady(sim,gui,car,rep)
  if rep or not sim.isOnlineRace then return true end
  if not car or sim.carsCount<1 or sim.currentSessionIndex<0
      or not gui.windowSize or not (gui.windowSize.x>10 and gui.windowSize.y>10) then
    G.joinFrames=nil
    return false
  end
  if G.joinFrames==3 then return true end
  if not G.joinFrames then
    ui.isImageReady('sector-labels.png')
    G.fontStart()
  end
  G.joinFrames=(G.joinFrames or 0)+1
  return false
end

function script.drawHUD()
  P.select()
  G.applyAccent()
  local sim,gui=ac.getSim(),ac.getUI()
  local rep=replaying(sim)
  if not rep then G.replayFirst=nil end
  -- Keep bindings responsive even if a paused replay only calls the UI path.
  if not G.tabDrawing and (rep~=replay or rep and (sim.frame==nil or replayRenderFrame~=sim.frame)) then script.update(gui.dt or 0) end
  if not cfg.enabled then G.traceHistory=nil return end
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
  local autoReplay=rep and cfg.replayAutoV14
  if car and not (sim.isInMainMenu and not rep) and ((autoReplay and cfg.replayTraces) or (not autoReplay and cfg.traces)) then
    G.sampleTraces(sim,car,rep)
  else G.traceHistory=nil end
  if not G.joinReady(sim,gui,car,rep) then return end
  if sim.isInMainMenu and not rep then
    -- Some CSP builds also invoke IN_GAME in the pre-race menu.
    if planner.visible(sim) and not gui.uiHidden then
      W,H=gui.windowSize.x,gui.windowSize.y
      if W>10 and H>10 then
        unit=min(W/1920,H/1080)*limit(cfg.zoom,60,160)/100
        G.fontStart()
        planner.overlay(sim)
      end
    end
    return
  end
  if not car or (gui.appsHidden and not G.tabDrawing) or gui.uiHidden then return end
  W,H=gui.windowSize.x,gui.windowSize.y
  if W<10 or H<10 then return end
  local replayLayout=rep and cfg.replayAutoV14
  if editing and G.editReplay~=replayLayout then setEditing(false) end
  unit=min(W/1920,H/1080)*limit(replayLayout and cfg.replayZoom or cfg.zoom,60,160)/100
  if editing then rects={} end
  if rep and cfg.replayAutoV14 then
    refresh(sim,true,not (age>.20 or sessionID~=sim.currentSessionIndex or not haveNames or #grid==0))
    age=age+ui.deltaTime()
    G.compositionPending=cfg.noFrost and ui.forceSimplifiedComposition~=nil
    G.fontStart()
    if cfg.replayDash then dashboard(car,rpmRatio(car),true,grid[me],me) end
    if cfg.replayPedals then G.drawReplayPedals(car) end
    if cfg.replayTyres then tyres(car,true) end
    if cfg.replayTraces then G.drawTraces(car,true) end
    if cfg.replayMap then drawMap(sim,car,true) end
    if cfg.replayRelative and #grid>0 then miniGrid(sim,true) end
    if cfg.replaySession then sessionClock(sim,car,true) end
    -- Replay-only lap counter, centered above the track view.
    local sess=sim.currentSessionIndex>=0 and ac.getSession(sim.currentSessionIndex) or nil
    local lap=max(1,(car.lapCount or 0)+1)
    local total=sess and not sess.isTimedRace and sim.raceSessionType==ac.SessionType.Race and (sess.laps or 0) or 0
    local lapText=total>0 and fmt('LAP %d / %d',min(lap,total),total) or fmt('LAP %d',lap)
    if cfg.replayLaps or cfg.replayTurns then
      panel('replayInfoLayout',cfg.replayLaps and cfg.replayTurns and 88 or 42,240)
    end
    if cfg.replayLaps then
      G.card(0,0,240,42,6)
      box(0,0,5,42,cfg.accStyle and G.skin.red or G.accent,2)
      label(8,0,224,42,lapText,25,white,center)
    end
    if cfg.replayTurns then
      local ok,turn=pcall(G.replayTurn,car)
      local trackID=ac.getTrackFullID and ac.getTrackFullID() or ""
      local key=trackID..":"..tostring(focusID)..":"..tostring(cfg.replayTurnSource)
      if G.replayLastTurnKey~=key then G.replayLastTurnKey=key; G.replayLastTurn=nil end
      if ok and type(turn)=="string" and turn:match("%S") then G.replayLastTurn=turn end
      oy=oy+(cfg.replayLaps and 46*s or 0)
      G.card(0,0,240,42,6)
      box(0,0,5,42,cfg.accStyle and G.skin.red or G.accent,2)
      D.label(8,0,224,42,G.replayLastTurn or "T--",22,white,center)
    end
    local boardVisible=open and cfg.board and cfg.tabExclusive and not editing
    if boardVisible then standings() end
    if editing then overlay(gui) end
    if G.tabDrawing then return not boardVisible or #grid>0 end
    return
  end
  local full=(open and cfg.board) or (editing and editTable)
  local details=full or cfg.mfd and (mode==1 or mode==2)
  age=age+ui.deltaTime()
  if details or cfg.map or cfg.timing and cfg.position then
    if not replay or age>.20 or sessionID~=sim.currentSessionIndex or G.gridClasses~=G.mapStyle.byCar or details and not haveNames then
      refresh(sim,details,false)
    elseif replay then
      refresh(sim,details,true)
    end
  end
  G.compositionPending=cfg.noFrost and ui.forceSimplifiedComposition~=nil
  G.fontStart()
  if planner.visible(sim) then planner.overlay(sim) end
  if cfg.session then sessionClock(sim,car) end
  if cfg.turn then
    local ok,turn=pcall(G.replayTurn,car)
    panel('turn')
    G.card(0,0,240,42,6)
    box(0,0,5,42,cfg.accStyle and G.skin.red or G.accent,2)
    D.label(8,0,224,42,ok and turn or 'T--',22,white,center)
  end
  if not (editing and editTable) then
    if cfg.timing then timing(car,me,#grid,sim) end
    local rev=rpmRatio(car)
    if cfg.dash then dashboard(car,rev) end
    if cfg.leds and (editing or car.rpmLimiter>0) then rpmLights(rev) end
    if cfg.tyres then tyres(car) end
    if cfg.map then drawMap(sim,car) end
    if cfg.radar then radar.draw(sim,car) end
    if cfg.traces then G.drawTraces(car,false) end
    if cfg.mfd and mode~=0 then
      drawMFD(sim,car)
    elseif cfg.mfd and not editing and not full then
      G.mfdLauncher()
    elseif editing and cfg.mfd then
      panel('mfd')
      G.card(0,0,410,282,7)
      label(0,0,410,282,'MFD',28,white,center)
    end
  end
  if full then
    standings()
  end
  if editing then
    overlay(gui)
  end
  if G.tabDrawing then return not full or #grid>0 end
end

-- TAB also draws AC's built-in entry list. Suppress only frames for a
-- physical, unmodified Standings press, never the persisted toggle state.
if ui.onExclusiveHUD then
  local ok,listener=pcall(ui.onExclusiveHUD,function(mode)
    local previous=G.tabActive
    G.tabActive=false
    if not cfg.tabExclusive then return false end
    if (mode~='game' and mode~='replay') or not cfg.enabled or not cfg.board or editing or input.listening() then return false end
    local b=keys and keys.board
    if not b or b.key~=9 or b.mod~=0 or not ac.isKeyDown(9) then return false end
    local gui,sim=ac.getUI(),ac.getSim()
    if gui.ctrlDown or gui.altDown or gui.shiftDown or gui.superDown or gui.wantCaptureKeyboard
      or gui.uiHidden or (gui.appsHidden and not previous) or sim.isWindowForeground==false
      then return false end
    local rep=replaying(sim)
    if not rep and (mode=='replay' or sim.isInMainMenu or sim.isPaused) then return false end
    -- Paused replay can run UI alone. Poll before deciding whether to suppress AC.
    if rep and (not replay or replayRenderFrame~=sim.frame or (sim.frame==nil and not b.tabHeld)) then
      if not pcall(script.update,gui.dt or 0) then return false end
    end
    if not keys.board.tabHeld then return false end
    G.tabDrawing=true
    local success,drawn=pcall(script.drawHUD)
    G.tabDrawing=false
    if not success and not G.tabError then
      G.tabError=true
      ac.log('MyHud TAB drawing failed: '..tostring(drawn))
    end
    G.tabActive=success and drawn==true
    return G.tabActive
  end)
  if ok then G.tabListener=listener end
end

local function check(id,text,w)
  if D.toggle(id,text,cfg[id],w) then cfg[id]=not cfg[id] end
end
local function slider(id,name,lo,hi,pattern,panelID)
  local shade=D.nextShade()
  local k,w=D.menuScale,D.width
  local left=floor(min(w*.35,170*k))
  local right=floor(67*k)
  local h=31*k
  if ui.getCursor then
    local pos=ui.getCursor()
    ui.drawRectFilled(pos,vec2(pos.x+w,pos.y+h),shade)
  end
  ui.dummy(vec2(left,h))
  local a=ui.itemRectMin()
  D.write(name,a.x+10*k,a.y,left-12*k,h,15*k,D.white)
  if ui.itemHovered() then ui.setTooltip(name) end
  ui.sameLine()
  ui.setNextItemWidth(max(12,w-left-right-17*k))
  ui.pushStyleVar(ui.StyleVar.FramePadding,vec2(2*k,7*k))
  -- Keep CSP's keyboard, mouse and direct-entry handling, with a thin custom track.
  local pushed=0
  if ui.StyleColor and ui.pushStyleColor and ui.popStyleColor then
    for _,key in ipairs(D.sliderColors) do
      if ui.StyleColor[key] then ui.pushStyleColor(ui.StyleColor[key],D.clear) pushed=pushed+1 end
    end
  end
  local current=panelID and G.darkness(panelID) or cfg[id]
  if id=='replayOpacity' and current<0 then current=cfg.opacity end
  local value,changed=ui.slider('##slider_'..id,current,lo,hi,'')
  if pushed>0 then ui.popStyleColor(pushed) end
  ui.popStyleVar(1)
  local l,r=ui.itemRectMin(),ui.itemRectMax()
  local y=a.y+h*.5
  local x1,x2=l.x+8*k,r.x-8*k
  local x=x1+(x2-x1)*limit((value-lo)/(hi-lo),0,1)
  local g=(ui.itemHovered() and 6 or 5)*k
  ui.drawRectFilled(vec2(x1,y-1.6*k),vec2(x2,y+1.6*k),D.track)
  ui.drawRectFilled(vec2(x1,y-1.6*k),vec2(x,y+1.6*k),D.accent)
  ui.drawRectFilled(vec2(x-g,y-g),vec2(x+g,y+g),D.white,1)
  ui.sameLine()
  ui.dummy(vec2(right,h))
  local b=ui.itemRectMin()
  ui.drawRectFilled(vec2(b.x,y-12*k),vec2(b.x+right-6*k,y+12*k),D.edge,1)
  ui.drawRectFilled(vec2(b.x+1,y-12*k+1),vec2(b.x+right-6*k-1,y+12*k-1),D.field)
  D.write(fmt(pattern or '%.1f%%',value),b.x,y-h/2,right-6*k,h,14*k,D.white,center)
  if not changed then return end
  if id=='opacity' or id=='replayOpacity' then
    P.dimAll(id=='replayOpacity',limit(floor(value+.5),0,100))
  elseif panelID then
    value=limit(floor(value+.5),0,100)
    if panelID=='radar' then cfg.radarTransparency=100-value
    else cfg[panelID..'Dim']=value end
  else cfg[id]=limit(value,lo,hi) end
end
local function resetPanel(p)
  local k=p[1]
  if k=='tyres' then cfg.tyreFree=false end
  if k~='radar' then cfg[k..'Dim']=-1 else cfg.radarTransparency=layout.radarTransparency end
  cfg[k..'X'],cfg[k..'Y'],cfg[k..'Scale']=p[3],p[4],100
end
D.bindGroup=1
local function profileSelector()
  for i,name in ipairs({T.round,'GT'}) do
    if i==2 then ui.sameLine() end
    if D.btn('profile'..i,(cfg.gt==(i==2) and '•  ' or '')..name,(D.width-12*D.menuScale)/2) then
      endLook()
      cfg.gt=i==2
      input.cancel()
      keys=profiles[i]
      input.stopHeld(keys)
      heldID=nil
      showBoard(false)
    end
  end
  local k=D.menuScale
  local width=floor((D.width-16*k)/3)
  for i,name in ipairs({'HUD', 'MFD', T.camera}) do
    if i>1 then ui.sameLine() end
    if ui.invisibleButton('##group'..i,vec2(width,28*k)) and D.bindGroup~=i then
      input.cancel()
      D.bindGroup=i
    end
    local a,b=ui.itemRectMin(),ui.itemRectMax()
    local on=D.bindGroup==i
    if ui.itemHovered() then ui.drawRectFilled(a,b,D.hover,2*k) end
    D.write(name,a.x+4*k,a.y,width-8*k,26*k,14*k,on and D.white or D.muted,ui.Alignment.Center)
    ui.drawRectFilled(vec2(a.x,b.y-(on and 2 or 1)*k),b,on and D.accent or D.selected)
  end
  input.status()
end
-- Settings follow the active HUD theme.
D.sliderColors={'FrameBg','FrameBgHovered','FrameBgActive','SliderGrab','SliderGrabActive'}
D.clear=color(0,0,0,0)
D.field=color(29,30,32)
D.edge=color(104,106,110)
D.track=color(132,135,140)
D.rail=color(28,29,31)
D.icons={'Apps','Keyboard','AppWindow','ListAlt','Fuel','Map','Play','Settings','Speedometer','SteeringWheel','Target','Cards'}
function D.palette()
  G.applyAccent()
  local hc=cfg.highContrast
  D.accent=cfg.accStyle and (hc and color(255,87,94) or color(244,42,55)) or (hc and G.accent==blue and color(90,180,255) or G.accent)
  if D.lastContrast==hc and D.lastStyle==cfg.accStyle and G.controls then return end
  D.lastContrast,D.lastStyle=hc,cfg.accStyle
  D.tile,D.hover,D.selected=color(66,68,72),color(81,83,87),color(64,65,68)
  D.muted=hc and white or color(210,211,214)
  D.tabFill=hc and color(89,89,89) or color(73,74,78)
  D.shadeA=hc and color(8,8,8) or color(39,40,42)
  D.shadeB=hc and color(24,24,24) or color(46,47,50)
  D.rail=hc and color(4,4,4) or color(28,29,31)
  D.edge=hc and color(176,176,176) or color(107,109,113)
  G.controls={
    {'WindowBg',D.rail},{'ChildBg',D.shadeA},{'PopupBg',D.rail},{'TitleBg',D.rail},
    {'TitleBgActive',D.field},{'Border',D.tile},{'Button',D.tile},{'ButtonHovered',D.hover},
    {'ButtonActive',D.accent},{'CheckMark',D.accent},{'FrameBg',D.field},{'FrameBgHovered',D.tile},
    {'FrameBgActive',D.selected},{'SliderGrab',D.accent},{'SliderGrabActive',white},
    {'Separator',D.tile},{'Header',D.selected},{'HeaderHovered',D.hover},{'HeaderActive',D.accent},
    {'ScrollbarBg',D.rail},{'ScrollbarGrab',D.edge},{'ScrollbarGrabActive',D.accent},
    {'ScrollbarGrabHovered',D.track},{'TextSelectedBg',cfg.accStyle and color(140,32,40) or color(23,87,146)}
  }
end
function D.top()
  local k,w=D.menuScale,D.width
  local master=math.min(88*k,w*.30)
  ui.dummy(vec2(w-master-57*k,26*k))
  local a=ui.itemRectMin()
  -- Keep the ASCII title off CSP DirectWrite and avoid nested font switches in settings.
  for i=0,1 do
    local x=a.x+(4+i*7)*k
    ui.drawLine(vec2(x,a.y+20*k),vec2(x+7*k,a.y+6*k),D.accent,4*k)
  end
  ui.drawTextClipped("MyHud  v"..D.releaseVersion,vec2(a.x+27*k,a.y),ui.itemRectMax(),D.white,vec2(0,0.5),true)
  ui.sameLine()
  if D.btn('topLargeMenu','A+',39*k,32,cfg.largeMenu) then cfg.largeMenu=not cfg.largeMenu end
  if ui.itemHovered() then ui.setTooltip(T.scale..' · '..T.menu) end
  ui.sameLine()
  check('enabled','HUD',master)
  local labels={T.widgets,T.binds,T.layout,[5]=T.fuel,[8]=T.preferences,[12]=T.presets}
  D.pageNames=labels
  local order={1,3,12,2,5,8}
  local function switch(i)
    if tab~=i then input.cancel() P.confirm=nil P.message=nil tab=i end
  end
  ui.separator()
  if w<490*k then
    ui.setNextItemWidth(w)
    if ui.beginCombo('##menuPage','',ui.ComboFlags and ui.ComboFlags.HeightLarge or 0) then
      for _,i in ipairs(order) do
        if ui.selectable('##tab'..i,tab==i,0,vec2(0,30*k)) then switch(i) end
        D.caption(labels[i],9,5,ui.Alignment.Start)
        if i==tab then ui.setItemDefaultFocus() end
      end
      ui.endCombo()
    end
    D.caption(T.menu..'   /   '..labels[tab],9,30,ui.Alignment.Start)
    return
  end
  local rail=floor(math.min(194*k,w*.275))
  local railStyle=ui.StyleColor and ui.StyleColor.ChildBg and ui.pushStyleColor and ui.popStyleColor
  if railStyle then ui.pushStyleColor(ui.StyleColor.ChildBg,D.rail) end
  if ui.beginChild('MyHudNavigation',vec2(rail,0),false) then
    local bw=math.min(rail,ui.availableSpaceX())-2*k
    for j,i in ipairs(order) do
      if j==4 then ui.dummy(vec2(1,6*k)) ui.separator() end
      if ui.invisibleButton('##tab'..i,vec2(bw,34*k)) then switch(i) end
      local p,q=ui.itemRectMin(),ui.itemRectMax()
      local active,hover=tab==i,ui.itemHovered()
      if active or hover then ui.drawRectFilled(p,q,active and D.tabFill or D.hover) end
      if active then ui.drawRectFilled(p,vec2(p.x+4*k,q.y),D.accent) end
      local ico=ui.Icons and ui.Icons[D.icons[i]]
      local x=p.x+12*k
      local tint=active and D.white or D.muted
      if i==10 then
        local c=vec2(x+9*k,p.y+17*k)
        ui.drawCircle(c,8*k,tint,24,1.5*k)
        ui.drawCircle(c,4.5*k,tint,20,1.5*k)
      elseif ico then ui.drawIcon(ico,vec2(x,p.y+8*k),vec2(x+18*k,p.y+26*k),tint) end
      D.write(labels[i],x+26*k,p.y,bw-43*k,34*k,15*k,tint)
      if hover then ui.setTooltip(labels[i]) end
    end
  end
  ui.endChild()
  if railStyle then ui.popStyleColor(1) end
  ui.sameLine()
  D.width=math.min(w-rail-8*k,ui.availableSpaceX())-3*k
end
function D.section(title)
  D.rowIndex=0
  local k=D.menuScale
  if tab==2 then
    ui.dummy(vec2(D.width,32*k))
    local a,b=ui.itemRectMin(),ui.itemRectMax()
    ui.drawRectFilled(a,b,D.selected,4*k)
    D.write(title,a.x+8*k,a.y,D.width-16*k,32*k,17*k,D.white)
    return
  end
  title=title:gsub('^%d%d  ','')
  ui.dummy(vec2(D.width,29*k))
  local a,b=ui.itemRectMin(),ui.itemRectMax()
  local x=a.x+ui.measureDWriteText(title,15*k).x+22*k
  if x<b.x-8*k then ui.drawLine(vec2(x,a.y+16*k),vec2(b.x-6*k,a.y+16*k),D.tile,1) end
  D.write(title,a.x+10*k,a.y+2*k,D.width-20*k,26*k,15*k,D.muted)
end
function D.fieldStyle()
  local styled=ui.StyleColor and ui.pushStyleColor and ui.popStyleColor
  if styled then
    ui.pushStyleColor(ui.StyleColor.FrameBg,D.tile)
    ui.pushStyleColor(ui.StyleColor.FrameBgHovered,D.hover)
    ui.pushStyleColor(ui.StyleColor.FrameBgActive,D.hover)
    ui.pushStyleColor(ui.StyleColor.Button,D.edge)
    ui.pushStyleColor(ui.StyleColor.ButtonHovered,D.accent)
  end
  return styled
end
function D.fieldBorder(opened)
  local k=D.menuScale
  local l,r=ui.itemRectMin(),ui.itemRectMax()
  local active=opened or (ui.itemHovered and ui.itemHovered())
  local border=active and D.accent or D.edge
  ui.drawLine(l,vec2(r.x,l.y),border,1)
  ui.drawLine(l,vec2(l.x,r.y),border,1)
  ui.drawLine(vec2(r.x-1,l.y),vec2(r.x-1,r.y),border,1)
  ui.drawRectFilled(vec2(l.x,r.y-(active and 3 or 2)*k),r,D.accent)
end
function D.grid(list,chosen,prefix)
  local k=D.menuScale
  ui.pushStyleVar(ui.StyleVar.FramePadding,vec2(8*k,math.ceil(8*k)))
  local cap=math.floor(D.width*.28)
  ui.dummy(vec2(cap,32*k))
  local a=ui.itemRectMin()
  D.write(T.widgets,a.x+9*k,a.y,cap-10*k,32*k,15*k,D.white)
  ui.sameLine()
  ui.setNextItemWidth(D.width-cap-9*k)
  local styled=D.fieldStyle()
  local opened=ui.beginCombo('##pick_'..prefix,'',ui.ComboFlags and ui.ComboFlags.HeightLarge or 0)
  if styled then ui.popStyleColor(5) end
  if opened then
    if ui.selectable('##'..prefix..'All',chosen==0,0,vec2(0,30*k)) then chosen=0 end
    D.caption(T.allWidgets,9,5,ui.Alignment.Start)
    if chosen==0 then ui.setItemDefaultFocus() end
    ui.separator()
    for i,p in ipairs(list) do
      if ui.selectable('##'..prefix..p[1],chosen==i,0,vec2(0,30*k)) then chosen=i end
      D.caption(D.panel(p[1]),9,5,ui.Alignment.Start)
      if i==chosen then ui.setItemDefaultFocus() end
    end
    ui.endCombo()
  end
  ui.popStyleVar(1)
  D.fieldBorder(opened)
  D.caption(chosen==0 and T.allWidgets or D.panel(list[chosen][1]),9,39,ui.Alignment.Start)
  return chosen
end
function D.sources(prefix)
  local step=(D.width+8*D.menuScale)/3
  for i,id in ipairs({'AUTO','OFFICIAL','AI'}) do
    if i>1 then ui.sameLine() end
    if D.btn(prefix..id,({AUTO=T.auto,OFFICIAL=T.official,AI='AI'})[id],floor(step-8*D.menuScale),27,cfg.replayTurnSource==id) then cfg.replayTurnSource=id end
  end
end
function D.languages()
  local w=D.width
  ui.setNextItemWidth(w)
  if ui.beginCombo('##language','',ui.ComboFlags and ui.ComboFlags.HeightLarge or 0) then
    for _,lang in ipairs(L.list) do
      local active=T.code==lang[1]
      local picked=ui.selectable('##locale_'..lang[1],active,0,vec2(0,22*D.menuScale))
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
    if i==2 then ui.sameLine() end
    if D.btn('scope'..i,(cfg.translateMFD==(i==2) and '•  ' or '')..str,(D.width-9*D.menuScale)*(i==1 and .39 or .61),24) then
      cfg.translateMFD=i==2
      useLanguage()
    end
  end
end
function D.mapSettings()
  D.section("01  "..T.track.." / "..T.map)
  check('fixedMap',T.fullMap)
  if not cfg.fixedMap then slider('radius',T.range,80,400,'%.0f m') end
  check('headingUp',T.heading)
  if not cfg.headingUp then
    slider('rotation',T.rotate,0,360,'%.0f°')
    if D.btn('flipMap',T.rotate..'  +180°',(D.width-12*D.menuScale)/2,23) then cfg.rotation=(cfg.rotation+180)%360 end
    ui.sameLine()
    if D.btn('zeroMap',T.reset..'  0°',(D.width-12*D.menuScale)/2,23) then cfg.rotation=0 end
  end
  D.section("02  "..T.classes.." / "..T.colors)
  check('multiColors',T.classes..'  /  '..T.colors)
  D.text(T.multiclassNote,nil,rgbm(.7,.7,.7,1))
  G.mapStyle.settings(D,T,ac.getSim())
end
function D.scope()
  if D.rep==nil then D.rep=replaying(ac.getSim()) and cfg.replayAutoV14 end
  local k=D.menuScale
  local w=floor((D.width-8*k)/2)
  for i,name in ipairs({'HUD',T.replay}) do
    if i==2 then ui.sameLine() end
    if ui.invisibleButton('##layoutScope'..i,vec2(w,32*k)) then
      D.rep=i==2
      if editing and G.editReplay~=D.rep then setEditing(false) end
    end
    local a,b=ui.itemRectMin(),ui.itemRectMax()
    local on=D.rep==(i==2)
    if ui.itemHovered() then ui.drawRectFilled(a,b,D.hover,2*k) end
    D.write(name,a.x+5*k,a.y,w-10*k,29*k,15*k,on and D.white or D.muted,center)
    ui.drawRectFilled(vec2(a.x,b.y-(on and 2 or 1)*k),b,on and D.accent or D.selected)
  end
  ui.dummy(vec2(1,4*k))
end
function D.widgetRow(id,title,details)
  local k=D.menuScale
  check(id,title,D.width-40*k)
  ui.sameLine()
  local opened=D.expanded==id
  if details then
    if D.btn('options_'..id,opened and '−' or '+',32*k,30,opened) then
      if opened then D.expanded=nil else D.expanded=id end
    end
    if ui.itemHovered() then ui.setTooltip(title..' · '..T.settings) end
  else ui.dummy(vec2(32*k,30*k)) end
  return details and D.expanded==id
end
function D.widgets()
  local width,k=D.width,D.menuScale
  local inset=math.floor(20*k+.5)
  local function row(id,title,details)
    if not D.widgetRow(id,title,details) then return false end
    -- Reserve the +/- column so child checkboxes line up with the parent.
    D.width=width-40*k-inset
    ui.indent(inset)
    ui.beginGroup(D.width)
    return true
  end
  local function finishDetails()
    ui.endGroup()
    ui.unindent(inset)
    D.width=width
    ui.separator()
  end
  local function telemetryOptions(id)
    if row(id,T.traces,true) then
      check('telPedals',T.pedals..' / '..T.vertical)
      check('telFFBBar',T.ffbBar)
      check('telSpeed',T.speed)
      check('telGear',T.gear..' / RPM')
      check('telWheel',T.wheel)
      check('telGas',T.throttle)
      check('telBrake',T.brake)
      check('telClutch',T.clutch)
      check('telHandbrake',T.handbrake)
      check('telFFB',T.ffbGraph)
      if cfg.telFFB then check('telFFBBottom',T.ffbBottom) end
      check('flipClutch',T.invert)
      D.telemetryOrder()
      finishDetails()
    end
  end
  if D.rep then
    check('replayAutoV14',T.auto..' HUD / '..T.replay)
    ui.separator()
    row('replayRelative',T.overall..' (≤20, '..T.scroll..')')
    row('replayDash',T.dash)
    if row('replayTyres',D.panel('replayTyresLayout'),true) then
      check('replayPressure',T.pressure..' (psi)')
      if cfg.replayPressure then check('replayPsiDelta',T.target..'  (+/− psi)') end
      check('replayTemps',T.temp..' (°C)')
      finishDetails()
    end
    telemetryOptions('replayTraces')
    row('replayPedals',T.pedals..' / '..T.vertical)
    row('replayDashPedals',T.pedals..' / '..T.dash)
    if cfg.replayDashPedals then check('dashFFB',T.ffbBar..' / '..T.dash) end
    if row('replayMap',T.map,true) then
      check('replayMapFixed',T.fullMap)
      check('replayMapHeading',T.heading)
      if not cfg.replayMapFixed then slider('replayMapRadius',T.range,80,400,'%.0f m') end
      if not cfg.replayMapHeading then slider('replayMapRotation',T.rotate,0,360,'%.0f°') end
      finishDetails()
    end
    if row('replaySession',T.session,true) then check('replayClock',T.track..'  hh:mm') finishDetails() end
    row('replayLaps',T.laps)
    if row('replayTurns',T.turn..' / '..T.number,true) then
      D.text(T.turn..' / '..T.source)
      D.sources('turnSource')
      D.text('AI: '..T.turn..' ~')
      finishDetails()
    end
    if D.expanded~='replayTurns' then ui.separator() end
    check('record',T.record..' · '..T.timing..' + '..T.pedals)
    if cfg.record then check('recordTyres',T.record..' · '..T.tyres) end
    return
  end
  if row('timing',T.timing,true) then
    check('position',T.position..' / '..T.laps)
    check('timer',T.timer)
    if cfg.timer then check('sectorStrip','S1  /  S2  /  S3') end
    check('times',T.best..' / '..T.last..' / '..T.pred)
    check('delta',T.delta)
    if cfg.position then check('pcClock',T.pc) end
    finishDetails()
  end
  if row('session',T.session,true) then check('clock',T.track..'  hh:mm') finishDetails() end
  if row('dash',T.dash,true) then
    check('fuel',T.fuel..' / '..T.burn)
    check('aids','TC / ABS / '..T.bias)
    check('pedals',T.pedals..' (3)')
    if cfg.pedals then
      check('dashFFB',T.ffbBar..' / '..T.pedals)
      check('flipClutch',T.invert)
    end
    finishDetails()
  end
  telemetryOptions('traces')
  row('leds',D.panel('leds'))
  if row('tyres',D.panel('tyres'),true) then
    check('pressure',T.pressure..' (psi)')
    if cfg.pressure then check('psiDelta',T.target..'  (+/− psi)') end
    check('temps',T.temp..' (°C)')
    finishDetails()
  end
  if row('radar',T.radar,true) then
    check('radarFront',T.radarFront)
    check('radarRear',T.radarRear)
    slider('radarCarSize',T.radarCarSize,50,150,'%.0f%%')
    slider('radarGridOpacity',T.gridOpacity,0,100,'%.0f%%')
    slider('radarRed',T.alert,.3,2,'%.1f m')
    finishDetails()
  end
  if row('map',T.map,true) then D.mapSettings() finishDetails() end
  if row('turn',T.turn..' / '..T.number,true) then
    D.text(T.turn..' / '..T.source)
    D.sources('hudTurnSource')
    finishDetails()
  end
  if row('mfd','MFD',true) then
    check('rel',T.relative)
    check('overall',T.overall)
    check('electronics',T.electronics)
    check('pit',T.pit)
    check('cockpit',T.camera..' / FOV')
    if D.btn('goBindings',T.binds..' / MFD →',D.width,30) then input.cancel() D.bindGroup=2 tab=2 end
    D.text(T.cameraBlocked,nil,dim)
    finishDetails()
  end
  row('board',T.board)
  row('fuelPlan',D.panel('fuelPlan'))
end
function D.binds()
  if D.bindGroup==1 then
  input.row(T.board,keys.board)
  input.row(T.board..' / '..T.page,keys.page)
  input.row('HUD',keys.hud)
  if D.toggle('hold',T.hold,cfg.hold) then cfg.hold=not cfg.hold showBoard(false) end
  check('tabExclusive',T.tabExclusive)
  if not cfg.board then D.text(T.board..' — '..T.off,nil,D.muted) end
  if not cfg.enabled then D.text('HUD — '..T.off,nil,D.muted) end
  return end
  if D.bindGroup==2 then
  for _,id in ipairs({'cycle','previous','close','up','down','less','more','apply'}) do
    input.row(D.action(id),keys[id])
  end
  return end
  for _,id in ipairs({'lookLeft','lookRight','lookBack'}) do input.row(D.action(id),keys[id]) end
  ui.dummy(vec2(1,5*D.menuScale))
  D.text(T.cameraPurpose)
  D.text(T.cameraBlocked,nil,D.muted)
  ui.dummy(vec2(1,4*D.menuScale))
  if D.btn('sharedOptions',(D.sharedOpen and '−  ' or '+  ')..T.camera..' / MFD',D.width,30) then D.sharedOpen=not D.sharedOpen end
  if not D.sharedOpen then return end
  D.text(T.cameraPriority,nil,D.muted)
  D.text(T.rear)
  for i,name in ipairs({T.off,T.up,T.down}) do
    if i>1 then ui.sameLine() end
    if D.btn('back'..i,(sharedChoice()==i-1 and '• ' or '')..name,(D.width-22*D.menuScale)/3) then
      endLook()
      cfg[cfg.gt and 'backGT' or 'backRound']=i-1
    end
  end
  D.text(T.sides)
  for i,name in ipairs({T.off,T.normal,T.reverse}) do
    if i>1 then ui.sameLine() end
    if D.btn('sides'..i,(sideChoice()==i-1 and '• ' or '')..name,(D.width-22*D.menuScale)/3) then
      endLook()
      cfg[cfg.gt and 'sidesGT' or 'sidesRound']=i-1
    end
  end
  if sideChoice()~=0 then
    D.text(sideChoice()==2 and ('← '..T.more..'     /     '..T.less..' →') or ('← '..T.less..'     /     '..T.more..' →'),nil,dim)
  end
  ui.separator()
  local pl=cfg.language=='pl'
  if D.btn('cameraHelp',(D.helpOpen and '−  ' or '+  ')..T.sharedCamera,D.width,30) then D.helpOpen=not D.helpOpen end
  if not D.helpOpen then return end
  D.text('1. Content Manager → '..T.clear..' ('..T.rear..' / '..T.sides..')',nil,dim)
  D.text('2. MyHud: '..T.rear..' / '..T.sides..' → '..T.off,nil,dim)
  D.text('3. MyHud → '..T.binds..' / '..T.camera..' → '..T.lookLeft..' / '..T.lookRight..' / '..T.rear,nil,dim)
  D.text('CSP > Neck FX: '..T.clear..' ('..T.rear..' / '..T.sides..')',nil,dim)
end
D.appearance={
 az='Alternativ görünüş',bs='Alternativni izgled',ca='Aspecte alternatiu',cs='Alternativní vzhled',
 cnr='Alternativni izgled',da='Alternativt udseende',de='Alternatives Design',et='Alternatiivne välimus',
 en='Alternative appearance',es='Aspecto alternativo',fr='Apparence alternative',ga='Cuma mhalartach',
 hr='Alternativni izgled',is='Annað útlit',it='Aspetto alternativo',la='Alia species',
 lv='Alternatīvs izskats',lb='Alternativt Ausgesinn',lt='Alternatyvi išvaizda',hu='Alternatív megjelenés',
 mt='Dehra alternattiva',nl='Alternatieve weergave',no='Alternativt utseende',pl='Alternatywny wygląd',
 pt='Aspeto alternativo',ro='Aspect alternativ',sq='Pamje alternative',sk='Alternatívny vzhľad',
 sl='Alternativni videz',fi='Vaihtoehtoinen ulkoasu',sv='Alternativt utseende',tr='Alternatif görünüm',
 el='Εναλλακτική εμφάνιση',be='Альтэрнатыўны выгляд',bg='Алтернативен изглед',kk='Баламалы көрініс',
 mk='Алтернативен изглед',ru='Альтернативный вид',sr='Алтернативни изглед',uk='Альтернативний вигляд',
 ka='ალტერნატიული იერი',hy='Այլընտրանքային տեսք'
}
function D.presets()
  local w,k=D.width,D.menuScale
  local half=floor((w-8*k)/2)
  local names=P.list()
  local function choose(i)
    P.choice,P.confirm,P.message=i,nil,nil
  end
  D.text(T.saveLayout)
  ui.setNextItemWidth(w-half-8*k)
  ui.pushStyleVar(ui.StyleVar.FramePadding,vec2(8*k,math.ceil(6*k)))
  local styled=D.fieldStyle()
  local text=ui.inputText('##presetName',P.name)
  if styled then ui.popStyleColor(5) end
  ui.popStyleVar(1)
  D.fieldBorder(ui.itemActive and ui.itemActive())
  if text~=P.name then P.name=text P.confirm=nil P.message=nil end
  ui.sameLine()
  if D.btn('presetNew',T.saveNew,half,28) then
    local name=P.name:match('^%s*(.-)%s*$')
    if name=='' or #name>96 then
      P.message='shortName'
    else
      local exists=false
      for i,n in ipairs(names) do if name==n then choose(i) exists=true break end end
      if exists then P.message='duplicateName'
      elseif P.act('save',name) then
        P.name=''
        names=P.list()
        for i,n in ipairs(names) do if name==n then choose(i) break end end
        P.message='saved'
      end
    end
  end
  ui.dummy(vec2(1,7*k))
  local name=names[P.choice]
  if name then
    ui.setNextItemWidth(w)
    ui.pushStyleVar(ui.StyleVar.FramePadding,vec2(8*k,8*k))
    local styledPick=D.fieldStyle()
    local opened=ui.beginCombo('##presetPick','',ui.ComboFlags and ui.ComboFlags.HeightLarge or 0)
    if styledPick then ui.popStyleColor(5) end
    if opened then
      for i,n in ipairs(names) do
        if ui.selectable('##presetChoice'..i,i==P.choice,0,vec2(0,30*k)) then choose(i) name=n end
        D.caption(n,9,5,ui.Alignment.Start)
      end
      ui.endCombo()
    end
    ui.popStyleVar(1)
    D.fieldBorder(opened)
    D.caption(name,9,39,ui.Alignment.Start)
    if P.confirm then
      local verb=P.confirm=='delete' and T.erase or T.replace
      D.text(verb..' · '..name..'?')
      if D.btn('presetYes',verb,half,28,true) then
        if P.act(P.confirm,name) then
          choose(P.confirm=='delete' and 1 or P.choice)
          P.message='done'
        end
      end
      ui.sameLine()
      if D.btn('presetNo',T.cancel,half,28) then P.confirm=nil end
    else
      if D.btn('presetApply',T.applyCar,w,28,true) then
        if P.act('apply',name) then P.message='applied' end
      end
      local current=P.default()==name
      if D.btn('presetDefault',current and (T.restoreHUD)
          or (T.defaultHUD),w,28) then
        P.act('default',name) P.message=nil
      end
      if D.btn('presetReplace',T.replace,half,28) then P.confirm='save' P.message=nil end
      ui.sameLine()
      if D.btn('presetDelete',T.erase,half,28) then P.confirm='delete' P.message=nil end
    end
  end
  D.text((T.newCars..' · ')..(P.default() or 'MyHud'),nil,D.muted)
  if P.message then D.text(T[P.message],nil,D.accent) end
end

function D.layout()
  local k,w,rep=D.menuScale,D.width,D.rep
  local list=rep and replayPanels or panels
  if rep then G.replaySelected=D.grid(list,G.replaySelected or 1,'select')
  else selected=D.grid(list,selected,'panel') end
  local index=rep and G.replaySelected or selected
  local p=list[index]
  local id=p and p[1]
  local liveReplay=replaying(ac.getSim()) and cfg.replayAutoV14
  if rep==liveReplay then
    if D.btn('edit',editing and T.done or T.move,w,30,editing) then setEditing(not editing,rep) end
  else D.text(T.move..' · '..(rep and T.replay or 'HUD'),nil,D.muted) end
  ui.dummy(vec2(1,5*k))
  if id=='timing' then
    local current=G.timingStyle()
    local cell=floor((w-18*k)/3)
    for i,name in ipairs({'MyHud',D.appearance[T.code] or D.appearance.en,'ACC'}) do
      if i>1 then ui.sameLine() end
      if D.btn('clockStyle'..i,name,cell,32,current==i) then
        if cfg.accStyle then cfg.accTimingStyle=i
        else
          cfg.classicAccClock=i==3
          if i~=3 then cfg.sprintTiming=i==2 end
        end
      end
    end
  end
  D.section(T.position..' / '..T.scale)
  if index==0 then
    local prefix=rep and 'repShift' or 'hudShift'
    local zoom=rep and 'replayZoom' or 'zoom'
    slider(prefix..'X',T.position..' X',-50,50,'%+.1f%%')
    slider(prefix..'Y',T.position..' Y',-50,50,'%+.1f%%')
    slider(zoom,T.scale,60,160)
    slider(rep and 'replayOpacity' or 'opacity',T.dim,0,100,'%.0f%%')
    if D.btn('resetLayout',T.reset..' · '..T.allWidgets,w,27) then
      for _,panelDef in ipairs(list) do resetPanel(panelDef) end
      cfg[prefix..'X'],cfg[prefix..'Y'],cfg[zoom]=0,0,100
      if not rep then cfg.radarShiftX,cfg.radarShiftY,cfg.radarZoom=0,0,100 end
      if rep then cfg.replayOpacity=65
      else
        if cfg.replayOpacity<0 then cfg.replayOpacity=cfg.opacity end
        cfg.opacity=65
      end
    end
  else
    slider(id..'X',T.position..' X',0,100)
    slider(id..'Y',T.position..' Y',0,100)
    slider(id..'Scale',T.scale,55,180)
    slider(id..'Dim',T.dim,0,100,'%.0f%%',id)
    if id=='radar' then
      D.text(T.radar..' / '..T.opacity..'  '..fmt('%.0f%%',cfg.radarTransparency),nil,dim)
    elseif cfg[id..'Dim']<0 then
      D.text(T.dim..' = '..T.allWidgets,nil,dim)
    elseif D.btn('sharedDim',T.reset..' → '..T.dim..' · '..T.allWidgets,w,23) then
      cfg[id..'Dim']=-1
    end
    if D.btn('resetPanel',T.reset..' · '..D.panel(id),w,27) then resetPanel(p) end
  end
  ui.separator()
  check('accStyle',D.appearance[T.code]..' · ACC')
  D.hudPalette()
  if ui.forceSimplifiedComposition then check('noFrost',T.blur..' CSP → '..T.off) end
end
function script.settings()
  P.select()
  D.palette()
  if ui.windowSize then ui.drawRectFilled(vec2(0,0),ui.windowSize(),D.rail) end
  local styled=ui.StyleColor and ui.pushStyleColor and ui.popStyleColor
  local pushed=0
  if styled then
    for _,pair in ipairs(G.controls) do
      local key=ui.StyleColor[pair[1]]
      if key~=nil then ui.pushStyleColor(key,pair[2]); pushed=pushed+1 end
    end
  end
  ui.pushDWriteFont(D.font)
  D.width=max(1,ui.availableSpaceX()-4)
  local k=limit(D.width/565,.9,1.04)*(cfg.largeMenu and 1.18 or 1)
  D.menuScale=k
  ui.pushStyleVar(ui.StyleVar.FramePadding,vec2(4*k,2*k))
  ui.pushStyleVar(ui.StyleVar.ItemSpacing,vec2(8*k,3*k))
  ui.pushStyleVar(ui.StyleVar.ItemInnerSpacing,vec2(4*k,4*k))
  ui.pushStyleVar(ui.StyleVar.GrabMinSize,14*k)
  D.rowIndex=0
  D.inSettings=true
  D.top()
  ui.beginGroup(D.width)
  if tab==1 or tab==2 or tab==3 or tab==12 then
    ui.dummy(vec2(D.width,36*k))
    local a=ui.itemRectMin()
    D.write(D.pageNames[tab],a.x+10*k,a.y,D.width-16*k,36*k,22*k,D.white)
  end
  if tab==1 or tab==3 then D.scope() end
  if tab==2 then profileSelector() input.columns() end
  local child=ui.beginChild('MyHudContent'..tab..(tab==2 and '_'..D.bindGroup or (tab==1 or tab==3) and D.rep and '_rep' or ''),vec2(0,0),false)
  if child then
    D.width=tab==2 and input.bindingWidth or max(1,ui.availableSpaceX()-5*k)
    D.content(k)
  end
  ui.endChild()
  ui.endGroup()
  D.inSettings=false
  ui.popDWriteFont()
  ui.popStyleVar(4)
  D.menuScale=1
  if pushed>0 then ui.popStyleColor(pushed) end
end
function D.content(k)
  if tab==1 then D.widgets()
  elseif tab==2 then D.binds()
  elseif tab==3 then D.layout()
  elseif tab==12 then D.presets()
  elseif tab==5 then D.section(T.fuel.." / "..T.calculator) D.text(T.fuelVisibility,nil,D.muted) planner.draw()
  elseif tab==8 then
    D.section('01  '..T.languageName)
    D.languages()
    D.section('02  '..T.menu)
    check('highContrast',T.highContrast)
    check('largeMenu',T.scale..' · '..T.menu..'   +18%')
    D.section('03  MyHud   v'..D.releaseVersion)
    local updateWidth=D.width
    if D.btn('checkUpdates',D.updateState=='checking' and T.checkingUpdates or T.checkUpdates,updateWidth,24) then D.checkUpdate() end
    if D.updateState=='available' then
        if D.btn('downloadUpdate',T.updateAvailable..': v'..D.availableVersion,updateWidth,24) then
        if os.openURL then pcall(os.openURL,'https://github.com/xMyKell/MyHud/releases') end
      end
    elseif D.updateState=='current' or D.updateState=='error' then
      local msg=D.updateState=='current' and T.upToDate or T.updateFailed
      ui.dwriteTextAligned(msg,D.fit(msg,13*k,D.width),ui.Alignment.Center,ui.Alignment.Center,vec2(D.width,19*k),false,rgbm(.7,.7,.7,1))
      if D.updateState=='error' and D.updateError and ui.itemHovered() then ui.setTooltip(tostring(D.updateError)) end
    end
    if D.btn('openReleases',T.openReleases,updateWidth,24) then
      if os.openURL then pcall(os.openURL,'https://github.com/xMyKell/MyHud/releases') end
    end
    if D.btn('openOverTake',T.openOverTake,updateWidth,24) then
      if os.openURL then pcall(os.openURL,'https://www.overtake.gg/downloads/myhud.89809/updates') end
    end
  end
end

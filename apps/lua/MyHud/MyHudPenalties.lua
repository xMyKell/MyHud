-- MyHud 1.0
-- Read-only experimental Real Penalty client log integration.
local P={rows={},elapsed=0,offset=0,carry=''}
local function kind(s)
  s=s:lower()
  if s:find('stop%s*[&%-]?%s*go') or s:find('stop%s+and%s+go') or s:match('^sg[%s%d]*$') then return 'SG' end
  if s:find('drive[%s_%-]*through') or s:match('^dt%s*$') then return 'DT' end
  if s:find('dsq',1,true) or s:find('disqualif',1,true) then return 'DSQ' end
end
function P.line(line)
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
function P.poll(sim,dt,rep)
  if rep or not sim.isOnlineRace then P.rows={}; P.path=nil; P.offset=0; P.carry=''; return end
  P.elapsed=P.elapsed+dt
  if P.elapsed<1 then return end
  P.elapsed=0
  local ok=pcall(function()
    local dir=ac.getFolder(ac.FolderID.Root)..'/apps/python/RealPenalty/logs'
    local path=latest(dir)
    if not path then P.rows={}; P.path=nil; return end
    if path~=P.path then P.path=path; P.offset=0; P.carry=''; P.rows={} end
    local f=io.open(path,'rb')
    if not f then P.rows={}; P.offset=0; P.carry=''; return end
    local size=f:seek('end')
    if not size then f:close(); return end
    if size<P.offset then P.offset=0; P.carry=''; P.rows={} end
    f:seek('set',P.offset)
    local chunk=f:read('*a') or ''; f:close(); P.offset=size
    local data=P.carry..chunk
    local last=0
    for line,pos in data:gmatch('([^\n]*)\n()') do P.line((line:gsub('\r$',''))); last=pos-1 end
    P.carry=data:sub(last+1)
  end)
  if not ok then P.rows={}; P.path=nil; P.offset=0; P.carry='' end
end
function P.get(id,name)
  local r=P.rows[id]
  if not r or r.name~=name then return nil end
  return r.DSQ and 'DSQ' or r.SG and 'SG' or r.DT and 'DT' or r.P and 'P' or nil
end
return P

-- Orchard canopies use the same 48px square and trunk anchor as harvestable map trees.
-- Each species defines branch tips, foliage radii, fruiting spurs and its own palette.
local species = {
 Cherry={{0x485f47,0x668059,0x94a674,0x68493a,0xa73049,0xf898a4},{{10,20,9,7},{30,9,9,7},{38,21,8,7},{21,17,10,8}},{{11,26},{33,16},{37,28}}},
 Apricot={{0x516039,0x849349,0xabb36b,0x805c40,0xf3a046,0xffd685},{{9,24,8,7},{18,16,9,8},{29,13,9,7},{38,22,8,7}},{{10,28},{30,16},{36,27}}},
 Peach={{0x425f4d,0x648968,0x8caf80,0x76503d,0xef927a,0xffc69c},{{8,24,7,5},{13,15,8,5},{32,11,8,5},{38,22,8,6}},{{11,27},{32,16},{38,27}}},
 Orange={{0x264e43,0x437652,0x759765,0x66523a,0xfc9430,0xffca63},{{11,24,9,9},{18,14,9,9},{29,12,10,10},{36,23,10,10},{23,24,10,9}},{{11,28},{29,16},{36,29}}},
 Fig={{0x435b46,0x688359,0x93a877,0x8c7962,0x855480,0xc493af},{{7,23,6,6},{16,12,8,7},{32,17,8,7},{40,25,6,5}},{{8,28},{16,18},{36,28}}},
 Apple={{0x455937,0x718648,0xa0aa66,0x74513b,0xc5423d,0xff9380},{{10,22,8,8},{20,13,10,8},{32,14,9,8},{37,24,8,8},{22,25,10,7}},{{11,28},{30,18},{35,30}}},
 Pomegranate={{0x465b40,0x658054,0x98a669,0x775942,0xb5414e,0xeb827a},{{8,25,6,6},{15,16,7,6},{26,13,7,8},{34,19,7,7},{39,26,6,5}},{{10,30},{25,18},{36,30}}},
 Plum={{0x354f4e,0x526f65,0x829780,0x655049,0x63457f,0xb69bcf},{{13,25,7,8},{18,14,7,9},{27,10,8,8},{33,20,8,9}},{{14,29},{27,15},{33,27}}},
}

local function draw(name, count)
 local spec=species[name]
 local colors,limbs,spurs=spec[1],spec[2],spec[3]
 local dark,leaf,light,bark,skin,shine=table.unpack(colors)
 local grid=table.create(48*48,0)
 local function dot(x,y,c)
  if x>=0 and x<48 and y>=0 and y<48 then grid[y*48+x+1]=c end
 end
 local function line(x,y,u,v,c,width)
  local n=math.max(1,math.abs(u-x),math.abs(v-y))
  for i=0,n do
   local a,b=math.round(x+(u-x)*i/n),math.round(y+(v-y)*i/n)
   for k=0,(width or 1)-1 do dot(a+k,b,c) end
  end
 end
 local function oval(x,y,w,h,c)
  for j=-h,h do for i=-w,w do if (i/w)^2+(j/h)^2<=1 then dot(x+i,y+j,c) end end end
 end
 line(22,47,24,29,0x4f4438,5)
 line(23,46,25,29,bark,3)
 for i,p in limbs do
  local x,y,w,h=table.unpack(p)
  line(24,36,x,y+2,bark,3)
  oval(x,y,w,h,dark)
  oval(x,y-1,w-1,h-1,leaf)
  oval(x-1,y-2,math.max(2,w-3),math.max(2,h-3),light)
  for k=1,5 do
   local a=x-3+(k*3+i)%7 local b=y-3+(k+i)%5
   if name=="Fig" then
    line(a-1,b+1,a+1,b-1,leaf);dot(a-1,b-1,leaf)
   elseif name=="Peach" or name=="Pomegranate" then line(a-2,b+1,a+1,b-1,leaf)
   else line(a,b,a+2,b-1,leaf) end
  end
 end
 for i=1,count do
  local x,y=table.unpack(spurs[i])
  local rim=0x513c42
  if name=="Cherry" then
   for _,off in {-3,3} do
    line(x,y-6,x+off,y-1,bark)
    oval(x+off,y,3,3,rim);oval(x+off,y-1,2,2,skin);dot(x+off-1,y-2,shine)
   end
  else
   local w=if name=="Plum" or name=="Fig" then 3 else 4
   local h=if name=="Fig" or name=="Plum" then 5 else 4
   oval(x,y,w+1,h+1,rim);oval(x,y,w,h,skin)
   line(x-2,y-2,x-1,y-3,shine)
   if name=="Fig" then line(x,y-6,x,y-3,skin,2);dot(x,y+3,0x624260)
   elseif name=="Pomegranate" then
    for _,k in {-2,0,2} do line(x+k,y+3,x+k,y+6,rim) end
   elseif name=="Apple" then
    dot(x,y-4,rim);line(x,y-5,x+1,y-7,bark);line(x+1,y-6,x+4,y-7,light)
   elseif name=="Orange" then dot(x+2,y+1,0xd57730);dot(x,y+3,0xd57730);line(x,y-4,x+3,y-6,light)
   elseif name=="Peach" then line(x+1,y-3,x,y+2,0xc77064);dot(x,y+4,0xe89176)
   elseif name=="Apricot" then line(x+2,y-2,x+2,y+2,0xd58942)
   elseif name=="Plum" then line(x+2,y-2,x+1,y+3,0x503c6d) end
  end
 end
 local runs={}
 for y=0,47 do
  for x=0,47 do
   local i=y*48+x+1 local c=grid[i]
   if c~=0 then
    local w,h=1,1
    while x+w<48 and grid[i+w]==c do w+=1 end
    while y+h<48 do
     local valid=true
     for k=0,w-1 do if grid[i+h*48+k]~=c then valid=false break end end
     if not valid then break end
     h+=1
    end
    for j=0,h-1 do for k=0,w-1 do grid[i+j*48+k]=0 end end
    table.insert(runs,{x,y,w,h,c})
   end
  end
 end
 return {w=48,h=48,runs=runs}
end

return function(drawings)
 for name in species do for n=0,3 do
  drawings["FruitTop_"..name..(if n==0 then "" else "_"..n)]=draw(name,n)
 end end
end

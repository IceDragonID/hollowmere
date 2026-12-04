"""Pixel finishing for the five Hollowmere atlases. Keep source silhouettes and animation anchors."""
import math
from functools import lru_cache


@lru_cache(maxsize=None)
def pigments(rgb, sheet):
    r, g, b = rgb
    value = (r*3 + g*6 + b)/10
    # Deep ink stays coloured; cream highlights are warmer than the local midtones.
    shadow = max(0, (130-value)/130)
    light = max(0, (value-105)/150)
    if sheet == "Characters":
        # Character components are multiplied by the player's chosen colours.
        return tuple(min(255,max(0,round((v-120)*1.08+120))) for v in rgb)
    if g > r*1.09 and g > b*1.12:
        r, g, b = r*.96+6*light, g*.91+5*light, b*1.06+10
    elif b > r*1.14 and b >= g:
        r, g, b = r*.91, g*1.035+4, b*.95
    elif r > b*1.18 and r >= g:
        r, g, b = r*1.035, g*.98+3, b*.94+4
    return r+8*light-5*shadow, g+4*light-2*shadow, b+9*shadow-5*light


def finish(image, name, sheet):
    original = list(image.px)
    w,h = image.w,image.h
    # Edge overlays sit on top of ground tiles, so they must be finished
    # exactly like the ground or every path and shore shows a seam.
    terrain = name in ("Grass","GrassDark","Sand","Path","Dirt","Water","DeepWater") or name.startswith("Edge_")
    leaf = any(k in name for k in ("Top","Fruit","Tree","Bush","Crop","Plant"))
    for y,row in enumerate(original):
        out=[]
        for x,p in enumerate(row):
            if p is None:
                out.append(None)
                continue
            r,g,b,a=p
            base=pigments((r,g,b),sheet)
            relief=0
            if a>=180:
                above=original[y-1][x] if y else None
                left=row[x-1] if x else None
                if not terrain and (above is None or left is None):
                    relief=6 if r+g+b>210 else 1
                elif above and left:
                    # A restrained bevel brings out plane changes at one pixel.
                    relief=max(-6,min(6,(sum(p[:3])*2-sum(above[:3])-sum(left[:3]))/42))
                if leaf and g>r and g>b:
                    relief+=5*math.sin(x*.47+y*.22)+3*math.cos(y*.73)
                elif terrain and name in ("Water","DeepWater"):
                    relief+=3*math.sin((x+2*y)*math.pi/8)
                elif terrain:
                    relief+=2.7*math.cos(x*math.pi/8)*math.sin(y*math.pi/8)
                elif sheet=="Buildings" and h>=48 and y<h*.48 and r+g+b>190:
                    # Overlapping staggered shingle tips; keep signs and doors below untouched.
                    if (x+(y//5)*4)%9 in (0,1) and y%5==3:
                        relief+=8
                elif sheet=="Interiors" and r>g>b and (x+3*(y//4))%15<3 and y%4==2:
                    relief+=6
            out.append(tuple(max(0,min(255,round(v+relief))) for v in base)+(a,))
        image.px[y]=out
